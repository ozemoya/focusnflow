'use strict';
// Optional local transport: emulated triggers/inboxes -> real, no-cost FCM.
// Requires the owner's existing Firebase CLI session; stores no credentials.
const assert = require('node:assert/strict');
const load = require('node:module').createRequire(require.resolve('../functions/package.json'));
const {initializeApp} = load('firebase-admin/app');
const {getFirestore} = load('firebase-admin/firestore');
const {getGlobalDefaultAccount} = require('../security/node_modules/firebase-tools/lib/auth');
const {requireAuth} = require('../security/node_modules/firebase-tools/lib/requireAuth');
const {Client} = require('../security/node_modules/firebase-tools/lib/apiv2');
assert.equal(process.env.GCLOUD_PROJECT, 'demo-focusnflow');
assert.equal(process.env.FIRESTORE_EMULATOR_HOST, '127.0.0.1:8185');
assert.equal(process.env.CONNECT_FREE_FIREBASE_SERVICES, 'yes');
const project = 'focusnflow-myles-eziz';
const db = getFirestore(initializeApp({projectId: 'demo-focusnflow'}, 'local-push-bridge'));
const startedAt = Date.now();
async function main() {
  await requireAuth({project, ...getGlobalDefaultAccount()});
  const client = new Client({urlPrefix: 'https://fcm.googleapis.com', auth: true});
  const stop = db.collectionGroup('items').onSnapshot(snapshot => {
    for (const change of snapshot.docChanges()) {
      if (change.type !== 'added') continue;
      const item = change.doc, data = item.data(), pieces = item.ref.path.split('/');
      if (pieces.length !== 4 || pieces[0] !== 'inboxes' || data.createdAt < startedAt) continue;
      void forward(item, data, pieces[1], client).catch(error => {
        console.error(`Local push unavailable (${error.status ?? error.code ?? error.name}); inbox retained.`);
      });
    }
  }, error => console.error(`Local inbox listener failed (${error.code ?? error.name}).`));
  async function shutdown() { stop(); await db.terminate(); process.exit(); }
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
  console.log('Connected local push bridge ready. Local study events target only explicitly registered demo devices.');
}
async function forward(item, data, uid, client) {
  const devices = await db.collection(`devices/${uid}/tokens`).orderBy('updatedAt', 'desc').limit(5).get();
  for (const device of devices.docs) {
    const fid = device.data().token;
    if (typeof fid !== 'string' || !/^[a-zA-Z0-9_-]{20,200}$/.test(fid)) continue;
    const receipt = db.doc(`localPushReceipts/${item.id}_${uid}_${device.id}`);
    const claimed = await db.runTransaction(async tx => {
      if ((await tx.get(receipt)).exists) return false;
      tx.create(receipt, {attemptedAt: Date.now()});
      return true;
    });
    if (!claimed) continue;
    try {
      const result = await client.post(`/v1/projects/${project}/messages:send`, {message: {
        fid, notification: {title: data.title, body: data.body},
        data: {eventId: item.id, groupId: data.groupId, sessionId: data.sessionId ?? ''},
        android: {priority: 'high', notification: {tag: item.id}},
      }}, {skipLog: {reqBody: true, resBody: true}});
      await receipt.update({accepted: !!result.body.name});
      console.log('Local trigger notification accepted by FCM; device receipt remains a separate check.');
    } catch (error) {
      await receipt.update({accepted: false, errorCode: String(error.status ?? error.code ?? 'unknown')});
      throw error;
    }
  }
}
main().catch(error => { console.error(`Local push bridge could not start (${error.status ?? error.code ?? error.name}).`); process.exitCode = 1; });
