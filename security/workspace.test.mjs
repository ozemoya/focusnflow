import {readFileSync} from 'node:fs';
import {before, after, beforeEach, test} from 'node:test';
import assert from 'node:assert/strict';
import {initializeTestEnvironment, assertSucceeds, assertFails} from '@firebase/rules-unit-testing';
import {doc, getDoc, setDoc, updateDoc, deleteDoc, serverTimestamp} from 'firebase/firestore';
let env;
before(async () => {
  assert.equal(process.env.GCLOUD_PROJECT, 'demo-focusnflow');
  env = await initializeTestEnvironment({projectId:'demo-focusnflow', firestore:{host:'127.0.0.1',port:8185,rules:readFileSync('../firestore.rules','utf8')}});
});
after(async () => env?.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async c => {
    const db = c.firestore();
    await setDoc(doc(db,'rooms/nook'), {name:'Nook',capacity:4,amenities:['Quiet']});
    await setDoc(doc(db,'groups/g'), {owner:'alice',memberIds:['alice','bob']});
    await setDoc(doc(db,'groupCatalog/g'), {name:'Study',course:'CS',capacity:4,memberCount:2});
    await setDoc(doc(db,'groups/g/messages/m'), {body:'private',author:'alice',sentAt:1});
    await setDoc(doc(db,'groups/g/sessions/s'), {status:'accepted'});
    await setDoc(doc(db,'inboxes/alice/items/i'), {title:'Update'});
  });
});
const db = uid => uid ? env.authenticatedContext(uid).firestore() : env.unauthenticatedContext().firestore();
test('authenticated room/catalog discovery; client reports cannot be forged', async () => {
  await assertSucceeds(getDoc(doc(db('alice'),'rooms/nook')));
  await assertSucceeds(getDoc(doc(db('charlie'),'groupCatalog/g')));
  await assertFails(getDoc(doc(db(),'rooms/nook')));
  await assertFails(updateDoc(doc(db('alice'),'rooms/nook'),{occupied:0}));
});
test('only current members read chat/session; direct protected mutation denied', async () => {
  await assertSucceeds(getDoc(doc(db('bob'),'groups/g/messages/m')));
  await assertFails(getDoc(doc(db('charlie'),'groups/g/messages/m')));
  await assertFails(updateDoc(doc(db('alice'),'groups/g'),{memberIds:['alice','bob','charlie']}));
  await assertFails(setDoc(doc(db('alice'),'groups/g/timers/s'),{phase:'running'}));
  await env.withSecurityRulesDisabled(c => updateDoc(doc(c.firestore(),'groups/g'),{memberIds:['alice']}));
  await assertFails(getDoc(doc(db('bob'),'groups/g/sessions/s')));
});
test('owned task CRUD boundaries and private availability', async () => {
  const ref = doc(db('alice'),'studyData/alice/tasks/t');
  const task = {title:'Read',minutes:1,priority:1,deadline:1800000000000};
  await assertSucceeds(setDoc(ref,task));
  await assertSucceeds(updateDoc(ref,{minutes:480,priority:3}));
  await assertFails(updateDoc(ref,{minutes:481}));
  await assertFails(updateDoc(ref,{minutes:1.5}));
  await assertFails(updateDoc(ref,{owner:'bob'}));
  await assertFails(getDoc(doc(db('bob'),'studyData/alice/tasks/t')));
  await assertSucceeds(deleteDoc(ref));
  await assertSucceeds(getDoc(doc(db('alice'),'studyWindows/alice')));
  await assertFails(setDoc(doc(db('alice'),'studyWindows/alice'),{windows:[{start:1000,end:2000}]}));
  await assertFails(getDoc(doc(db('bob'),'studyWindows/alice')));
});
test('device tokens and inbox are private; server inbox cannot be forged', async () => {
  await assertSucceeds(setDoc(doc(db('alice'),'devices/alice/tokens/t'),{token:'fictional',updatedAt:serverTimestamp()}));
  await assertFails(getDoc(doc(db('bob'),'devices/alice/tokens/t')));
  await assertSucceeds(getDoc(doc(db('alice'),'inboxes/alice/items/i')));
  await assertFails(getDoc(doc(db('bob'),'inboxes/alice/items/i')));
  await assertFails(setDoc(doc(db('alice'),'inboxes/alice/items/fake'),{title:'Forged'}));
});
test('course CRUD is private and rejects malformed records', async () => {
  const ref=doc(db('alice'),'studyData/alice/courses/c');
  await assertSucceeds(setDoc(ref,{code:'CS 1302',title:'Programming'}));
  await assertSucceeds(updateDoc(ref,{title:'Programming principles'}));
  await assertFails(getDoc(doc(db('bob'),'studyData/alice/courses/c')));
  await assertFails(updateDoc(ref,{code:''}));
  await assertFails(updateDoc(ref,{role:'admin'}));
  await assertSucceeds(deleteDoc(ref));
});
