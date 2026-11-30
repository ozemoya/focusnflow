const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const {getGlobalDefaultAccount} = require('firebase-tools/lib/auth');
const {requireAuth} = require('firebase-tools/lib/requireAuth');
const {findUser} = require('firebase-tools/lib/gcp/auth');
const {Client} = require('firebase-tools/lib/apiv2');

async function cleanup() {
  assert.equal(process.env.FOCUSNFLOW_PROBE_CLEANUP, 'yes', 'Explicit cleanup opt-in required.');
  const project = 'focusnflow-myles-eziz';
  const config = JSON.parse(fs.readFileSync(path.join(__dirname, '../android/app/google-services.json'), 'utf8'));
  assert.equal(config.project_info.project_id, project);
  const record = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
  const uid = record.AUTH_EXPECTED_UID;
  const email = record.AUTH_EXPECTED_EMAIL;
  assert.equal(typeof uid, 'string');
  assert.ok(uid.length > 0);
  assert.ok(/^restart-[0-9a-f]{16}@example\.invalid$/.test(email));
  const account = getGlobalDefaultAccount();
  assert.ok(account, 'Firebase CLI login required.');
  await requireAuth({project, ...account});
  let user;
  try { user = await findUser(project, email); }
  catch (error) { if (error.message !== 'No users found') throw error; }
  if (user) {
    assert.equal(user.uid, uid);
    assert.equal(user.email, email);
    const api = new Client({urlPrefix: 'https://identitytoolkit.googleapis.com', auth: true});
    await api.post(`/v1/projects/${project}/accounts:delete`, {localId: uid}, {skipLog: {reqBody: true, resBody: true}});
  }
  let absent = false;
  try { await findUser(project, email); }
  catch (error) { if (error.message === 'No users found') absent = true; else throw error; }
  assert.equal(absent, true);
  console.log(JSON.stringify({project, cleanup: 'confirmed absent'}));
}

cleanup().catch(() => {
  console.error('Targeted restart-probe cleanup failed. Inspect privately; no broad deletion was attempted.');
  process.exitCode = 1;
});
