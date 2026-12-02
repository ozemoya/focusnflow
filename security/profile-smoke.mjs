import assert from 'node:assert/strict';
import {randomBytes, randomUUID} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, createUserWithEmailAndPassword, deleteUser} from 'firebase/auth';
import {getFirestore, doc, collection, setDoc, updateDoc, getDocFromServer, getDocs, serverTimestamp, terminate} from 'firebase/firestore';

assert.equal(process.env.FOCUSNFLOW_LIVE_PROFILE_TEST, 'yes', 'Explicit live-profile opt-in required.');
assert.ok(!process.env.FIRESTORE_EMULATOR_HOST, 'Live check must not use an emulator.');
const config = JSON.parse(readFileSync(new URL('../android/app/google-services.json', import.meta.url)));
const project = config.project_info.project_id;
assert.equal(project, 'focusnflow-myles-eziz');
const require = createRequire(import.meta.url);
const account = require('firebase-tools/lib/auth').getGlobalDefaultAccount();
assert.ok(account);
await require('firebase-tools/lib/requireAuth').requireAuth({project, ...account});
const {Client} = require('firebase-tools/lib/apiv2');
const admin = new Client({urlPrefix: 'https://firestore.googleapis.com', auth: true});
const apps = [], stores = [], users = [];
const checks = [];
const options = {projectId: project, appId: config.client[0].client_info.mobilesdk_app_id, apiKey: config.client[0].api_key[0].current_key};
async function denied(action) {
  await assert.rejects(action, error => error.code === 'permission-denied');
}
async function context(signedIn) {
  const app = initializeApp(options, randomUUID()); apps.push(app);
  if (signedIn) {
    const credential = await createUserWithEmailAndPassword(getAuth(app), `profile-${randomUUID()}@example.invalid`, randomBytes(24).toString('base64url'));
    users.push(credential.user);
    const token = await credential.user.getIdTokenResult(true);
    assert.equal(token.claims.aud, project);
    assert.equal(token.claims.sub, credential.user.uid);
  }
  const store = getFirestore(app); stores.push(store);
  return store;
}

let cleaned = 0;
try {
  const a = await context(true);
  const uid = users[0].uid;
  const ref = doc(a, 'profiles', uid);
  await setDoc(ref, {displayName: 'Profile test', reminders: false, createdAt: serverTimestamp(), updatedAt: serverTimestamp()});
  assert.equal((await getDocFromServer(ref)).data().displayName, 'Profile test');
  checks.push('owner create/read');
  const created = (await getDocFromServer(ref)).data().createdAt;
  await updateDoc(ref, {displayName: 'Updated profile', reminders: true, updatedAt: serverTimestamp()});
  const updated = (await getDocFromServer(ref)).data();
  assert.equal(updated.reminders, true);
  assert.ok(updated.createdAt.isEqual(created));
  checks.push('owner update preserves creation time');
  await updateDoc(ref, {displayName: 'a'.repeat(80), updatedAt: serverTimestamp()});
  await denied(updateDoc(ref, {displayName: 'a'.repeat(81), updatedAt: serverTimestamp()}));
  checks.push('80/81-character boundary');
  await denied(updateDoc(ref, {role: 'admin', updatedAt: serverTimestamp()}));
  checks.push('role injection denied');
  await denied(getDocs(collection(a, 'profiles')));
  checks.push('profile enumeration denied');
  const b = await context(true);
  await denied(getDocFromServer(doc(b, 'profiles', uid)));
  await denied(updateDoc(doc(b, 'profiles', uid), {reminders: false, updatedAt: serverTimestamp()}));
  checks.push('other account read/write denied');
  const anonymous = await context(false);
  await denied(getDocFromServer(doc(anonymous, 'profiles', uid)));
  checks.push('anonymous read denied');
} finally {
  try {
    for (const user of users) {
      const target = `/v1/projects/${project}/databases/(default)/documents/profiles/${user.uid}`;
      await admin.delete(target, {skipLog: {resBody: true}});
      await assert.rejects(admin.get(target, {skipLog: {resBody: true}}), error => error.status === 404);
      await deleteUser(user);
      cleaned++;
    }
  } finally {
    await Promise.all(stores.map(store => terminate(store)));
    await Promise.all(apps.map(app => deleteApp(app)));
  }
}
console.log(JSON.stringify({project, transport: 'live Firebase client SDK and deployed rules', checks, cleanedAccounts: cleaned, profileDocumentsRemoved: true}, null, 2));
