const assert=require('node:assert/strict');
const load=require('node:module').createRequire(require.resolve('../functions/package.json'));
const {initializeApp}=load('firebase-admin/app');
const {getFirestore,Timestamp}=load('firebase-admin/firestore');
assert.equal(process.env.GCLOUD_PROJECT,'demo-focusnflow');
assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.startsWith('127.0.0.1:'));
initializeApp({projectId:'demo-focusnflow'});
const db=getFirestore();
(async()=>{
  for(const [id,name,capacity,amenities,occupied,age] of [
    ['demo-nook','The reading nook',4,['Quiet','Outlets'],1,0],
    ['demo-ideas','The idea room',8,['Whiteboard','Outlets'],8,600000],
    ['demo-window','The window table',6,['Quiet'],null,0],
  ]) {
    await db.doc(`rooms/${id}`).set({name,capacity,amenities,synthetic:true,...(occupied===null?{}:{occupied,reportedAt:Timestamp.fromMillis(Date.now()-age)})});
  }
  console.log('Seeded three fictional rooms in local Firestore emulator.');
  await db.terminate();
})().catch(e=>{console.error(e.message);process.exitCode=1});
