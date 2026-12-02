const {initializeApp} = require('firebase-admin/app');
const {getFirestore, FieldValue} = require('firebase-admin/firestore');
const {getMessaging} = require('firebase-admin/messaging');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {onDocumentWritten} = require('firebase-functions/v2/firestore');
const {setGlobalOptions} = require('firebase-functions/v2');
const {createHash} = require('node:crypto');
const {createService, CommandError} = require('./service.cjs');
initializeApp();
setGlobalOptions({region: 'us-east1', maxInstances: 2, memory: '256MiB'});
const db = getFirestore();
const store = {transaction: fn => db.runTransaction(tx => fn({
  get: async path => (await tx.get(db.doc(path))).data() ?? null,
  set: (path, value) => tx.set(db.doc(path), value),
}))};
exports.studyCommand = onCall({timeoutSeconds: 30}, async request => {
  try { return await createService(store)(request.auth?.uid, request.data); }
  catch (error) {
    if (error instanceof CommandError) throw new HttpsError(error.code, error.message);
    console.error('Study command failed', {code: error.code ?? 'unknown'});
    throw new HttpsError('internal', 'The action could not finish. Retry after refreshing.');
  }
});
exports.serverClock = onCall(request => {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Sign in first.');
  return {serverNow: Date.now()};
});

async function notify(event, groupId, recipients, title, body, sessionId = '') {
  const eventId = createHash('sha256').update(event.id).digest('hex');
  for (const uid of [...new Set(recipients)]) {
    const ref = db.doc(`inboxes/${uid}/items/${eventId}`);
    const claimed = await db.runTransaction(async tx => {
      if ((await tx.get(ref)).exists) return false;
      tx.create(ref, {title, body, groupId, sessionId, createdAt: Date.now(), pushAttempted: true});
      return true;
    });
    if (!claimed) continue;
    const tokens = await db.collection(`devices/${uid}/tokens`).orderBy('updatedAt', 'desc').limit(5).get();
    if (process.env.FUNCTIONS_EMULATOR === 'true') continue;
    for (const token of tokens.docs) {
      try {
        await getMessaging().send({token: token.data().token, notification: {title, body}, data: {eventId, groupId, sessionId}, android: {notification: {tag: eventId}}});
      } catch (error) {
        if (['messaging/registration-token-not-registered', 'messaging/invalid-registration-token'].includes(error.code)) await token.ref.delete();
        else console.error('Notification push unavailable', {code: error.code ?? 'unknown'});
      }
    }
  }
}
exports.sessionChanged = onDocumentWritten('groups/{groupId}/sessions/{sessionId}', async event => {
  const after = event.data?.after.data(), before = event.data?.before.data();
  if (!after || after.status === before?.status || !['accepted', 'cancelled'].includes(after.status)) return;
  const group = (await db.doc(`groups/${event.params.groupId}`).get()).data();
  if (!group) return;
  const recipients = after.participants.filter(uid => group.memberIds.includes(uid));
  await notify(event, event.params.groupId, recipients, 'Study session updated', `A session was ${after.status}. Open FocusNFlow for details.`, event.params.sessionId);
});
exports.membershipChanged = onDocumentWritten('groups/{groupId}', async event => {
  const after = event.data?.after.data(), before = event.data?.before.data();
  if (!after || !before || JSON.stringify(after.memberIds) === JSON.stringify(before.memberIds)) return;
  await notify(event, event.params.groupId, after.memberIds, 'Study group updated', 'Membership changed. Your current group access is available in FocusNFlow.');
});
