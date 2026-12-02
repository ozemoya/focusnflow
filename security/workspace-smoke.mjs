import assert from 'node:assert/strict';
import {randomUUID} from 'node:crypto';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, connectAuthEmulator, createUserWithEmailAndPassword, deleteUser} from 'firebase/auth';
import {getFirestore, connectFirestoreEmulator, doc, getDocFromServer, getDocs, collection, setDoc, disableNetwork, enableNetwork, terminate} from 'firebase/firestore';
import {getStorage, connectStorageEmulator, ref, uploadBytes, getBytes, deleteObject} from 'firebase/storage';
assert.equal(process.env.GCLOUD_PROJECT,'demo-focusnflow');
assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.startsWith('127.0.0.1:'));
const apps=[], users=[], stores=[], checks=[];
async function context() {
  const app=initializeApp({apiKey:'fake-demo-key',projectId:'demo-focusnflow',appId:'1:123:android:demo',storageBucket:'demo-focusnflow.appspot.com'},randomUUID()); apps.push(app);
  const auth=getAuth(app); connectAuthEmulator(auth,'http://127.0.0.1:9099',{disableWarnings:true});
  const user=(await createUserWithEmailAndPassword(auth,`${randomUUID()}@example.invalid`,`${randomUUID()}Aa1!`)).user; users.push(user);
  const db=getFirestore(app); connectFirestoreEmulator(db,'127.0.0.1',8185); stores.push(db);
  const storage=getStorage(app); connectStorageEmulator(storage,'127.0.0.1',9199);
  return {user,db,storage};
}
async function command(who,data) {
  const token=who ? await who.user.getIdToken() : null;
  const response=await fetch('http://127.0.0.1:5001/demo-focusnflow/us-east1/studyCommand',{method:'POST',headers:{'Content-Type':'application/json',...(token?{Authorization:`Bearer ${token}`}:{})},body:JSON.stringify({data})});
  const body=await response.json();
  if(body.error) throw Object.assign(new Error(body.error.message),{code:body.error.status});
  return body.result;
}
const deny=(who,data,code)=>assert.rejects(command(who,data),e=>e.code===code);
try {
  const [alice,bob,charlie]=await Promise.all([context(),context(),context()]);
  await deny(null,{action:'createGroup'},'UNAUTHENTICATED'); checks.push('callable rejects anonymous caller');
  const groupId=`smoke_${randomUUID().replaceAll('-','')}`;
  await command(alice,{action:'createGroup',groupId,name:'Synthetic integration circle',course:'Demo CS',capacity:2});
  const race=await Promise.allSettled([bob,charlie].map(c=>command(c,{action:'joinGroup',groupId})));
  assert.equal(race.filter(r=>r.status==='fulfilled').length,1);
  const second=race[0].status==='fulfilled'?bob:charlie, outsider=second===bob?charlie:bob;
  await command(second,{action:'joinGroup',groupId});
  assert.equal((await getDocFromServer(doc(alice.db,`groups/${groupId}`))).data().memberIds.length,2); checks.push('real Firestore transaction admits one last-place join and deduplicates retry');
  await assert.rejects(getDocFromServer(doc(outsider.db,`groups/${groupId}`)),e=>e.code==='permission-denied');
  await assert.rejects(setDoc(doc(alice.db,`groups/${groupId}/timers/forged`),{phase:'running'}),e=>e.code==='permission-denied'); checks.push('member data and protected timer writes enforce rules');
  const message={action:'sendMessage',groupId,messageId:'one',body:'Synthetic hello'};
  await command(alice,message); await command(alice,message);
  assert.equal((await getDocs(collection(second.db,`groups/${groupId}/messages`))).size,1);
  await command(alice,{action:'deleteMessage',groupId,messageId:'one'});
  assert.equal((await getDocFromServer(doc(second.db,`groups/${groupId}/messages/one`))).data().deleted,true); checks.push('member chat, retry identity and deleted tombstone');
  const start=Date.now()+3600000,end=start+3600000;
  for(const c of [alice,second]) await command(c,{action:'setAvailability',windows:[{start:start-60000,end:end+60000}]});
  for(const sessionId of ['s1','s2']) await command(alice,{action:'proposeSession',groupId,sessionId,title:'Synthetic session',start,end,participants:[alice.user.uid,second.user.uid]});
  const accept=await Promise.allSettled(['s1','s2'].map(sessionId=>command(alice,{action:'acceptSession',groupId,sessionId,revision:0})));
  assert.equal(accept.filter(r=>r.status==='fulfilled').length,1);
  const sessionId=accept[0].status==='fulfilled'?'s1':'s2'; checks.push('concurrent accepted-session conflict serialized across participant calendars');
  const timer={action:'timer',groupId,sessionId,transition:'start',minutes:1,revision:0,operationId:'start'};
  await command(alice,timer); await command(alice,timer);
  const path=`groups/${groupId}/timers/${sessionId}`;
  const a=(await getDocFromServer(doc(alice.db,path))).data(),b=(await getDocFromServer(doc(second.db,path))).data();
  assert.deepEqual(a,b); assert.equal(a.revision,1);
  await deny(second,{...timer,transition:'pause',operationId:'stale'},'ABORTED');
  await command(second,{...timer,transition:'pause',revision:1,operationId:'pause'});
  await disableNetwork(second.db);
  await command(alice,{...timer,transition:'resume',revision:2,operationId:'resume'});
  await enableNetwork(second.db);
  assert.equal((await getDocFromServer(doc(second.db,path))).data().revision,3); checks.push('two independent SDK clients share timer state; stale command denied; reconnect reconciles revision');
  const image=ref(alice.storage,`groupImages/${groupId}/${alice.user.uid}/pixel.png`);
  const png=Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j5c8AAAAASUVORK5CYII=','base64');
  await uploadBytes(image,png,{contentType:'image/png'});
  assert.equal((await getBytes(ref(second.storage,image.fullPath))).byteLength,png.length);
  await assert.rejects(getBytes(ref(outsider.storage,image.fullPath)),e=>e.code==='storage/unauthorized');
  await assert.rejects(uploadBytes(ref(alice.storage,`groupImages/${groupId}/${alice.user.uid}/bad.txt`),Buffer.from('bad'),{contentType:'text/plain'}),e=>e.code==='storage/unauthorized');
  await assert.rejects(uploadBytes(ref(alice.storage,`groupImages/${groupId}/${alice.user.uid}/big.png`),Buffer.alloc(2*1024*1024+1),{contentType:'image/png'}),e=>e.code==='storage/unauthorized');
  await deleteObject(image); checks.push('Storage member image upload/download; nonmember, MIME and 2MB boundary denied');
  for(let attempt=0;attempt<30;attempt++) {
    const inbox=await getDocs(collection(alice.db,`inboxes/${alice.user.uid}/items`));
    if(inbox.docs.some(d=>d.data().title==='Study session updated')&&inbox.docs.some(d=>d.data().title==='Study group updated')) { checks.push('both real Firestore trigger handlers produced private in-app updates; FCM transport deliberately skipped in emulator'); break; }
    await new Promise(r=>setTimeout(r,500));
  }
  assert.ok(checks.some(s=>s.startsWith('both real')),'Both triggers must run.');
  await command(alice,{action:'removeMember',groupId,memberId:second.user.uid});
  await deny(second,{...message,messageId:'removed'},'PERMISSION_DENIED');
  await assert.rejects(getDocFromServer(doc(second.db,path)),e=>e.code==='permission-denied'); checks.push('removal revokes callable and direct SDK reads');
  console.log(JSON.stringify({environment:'LOCAL Firebase Auth/Firestore/Functions/Storage emulators only',checks,pass:true},null,2));
} finally {
  for(const user of users) await deleteUser(user).catch(()=>{});
  for(const db of stores) await terminate(db);
  for(const app of apps) await deleteApp(app);
}
