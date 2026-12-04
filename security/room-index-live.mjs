import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {randomUUID} from 'node:crypto';
import {initializeApp, deleteApp} from 'firebase/app';
import {getAuth, createUserWithEmailAndPassword, deleteUser} from 'firebase/auth';
import {getFirestore, collection, query, where, orderBy, limit, getDocsFromServer, terminate} from 'firebase/firestore';
assert.equal(process.env.LIVE_ROOM_INDEX_TEST, 'yes', 'Explicit live opt-in required.');
assert.ok(!process.env.FIRESTORE_EMULATOR_HOST, 'This is the live index check, not an emulator result.');
const config = JSON.parse(readFileSync(new URL('../android/app/google-services.json', import.meta.url)));
assert.equal(config.project_info.project_id, 'focusnflow-myles-eziz');
const app = initializeApp({apiKey: config.client[0].api_key[0].current_key,
  appId: config.client[0].client_info.mobilesdk_app_id, projectId: config.project_info.project_id}, 'room-index-probe');
const auth = getAuth(app), db = getFirestore(app);
let probe;
try {
  probe = (await createUserWithEmailAndPassword(auth, `room-index-${randomUUID()}@example.invalid`, `${randomUUID()}Aa1!`)).user;
  const rooms = collection(db, 'rooms');
  const results = await getDocsFromServer(query(rooms, where('capacity', '>=', 4), orderBy('capacity'), orderBy('name'), limit(50)));
  assert.ok(results.size > 0, 'Existing synthetic catalog must be available.');
  assert.ok(results.docs.every(d => d.data().capacity >= 4 && d.data().synthetic === true));
  const empty = await getDocsFromServer(query(rooms, where('capacity', '>=', 1000), orderBy('capacity'), orderBy('name'), limit(50)));
  assert.equal(empty.size, 0);
  console.log('LIVE_ROOM_INDEX_VERIFIED authenticated capacity/name query and empty boundary passed.');
} finally {
  if (probe) { await deleteUser(probe); console.log('LIVE_ROOM_INDEX_PROBE_ACCOUNT_REMOVED'); }
  await terminate(db);
  await deleteApp(app);
}
