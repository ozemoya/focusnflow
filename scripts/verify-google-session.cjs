'use strict';
const assert = require('node:assert/strict');
const {getGlobalDefaultAccount} = require('../security/node_modules/firebase-tools/lib/auth');
const {requireAuth} = require('../security/node_modules/firebase-tools/lib/requireAuth');
const {Client} = require('../security/node_modules/firebase-tools/lib/apiv2');
async function main() {
  const project = 'focusnflow-myles-eziz';
  const email = process.env.VERIFY_GOOGLE_EMAIL;
  assert.ok(email && /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email), 'Supply the account just used on the test device.');
  await requireAuth({project, ...getGlobalDefaultAccount()});
  const response = await new Client({urlPrefix: 'https://identitytoolkit.googleapis.com', auth: true})
    .post(`/v1/projects/${project}/accounts:lookup`, {email: [email]}, {skipLog: {reqBody: true, resBody: true}});
  const user = response.body.users?.[0];
  assert.ok(user?.providerUserInfo?.some(provider => provider.providerId === 'google.com'));
  const age = Date.now() - Number(user.lastLoginAt);
  assert.ok(age >= -60000 && age < 15 * 60 * 1000, 'Require a recent actual login, not only an old linked provider.');
  console.log(JSON.stringify({project, googleProvider: true, recentLogin: true, accountIdentifiersOmitted: true}));
}
main().catch(error => { console.error(`Google session verification failed (${error.status ?? error.code ?? error.name}).`); process.exitCode = 1; });
