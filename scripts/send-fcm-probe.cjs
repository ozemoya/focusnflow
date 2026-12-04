'use strict';
// Sends only fixed, generic messages to this developer probe's private target.
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {getGlobalDefaultAccount} = require('../security/node_modules/firebase-tools/lib/auth');
const {requireAuth} = require('../security/node_modules/firebase-tools/lib/requireAuth');
const {Client} = require('../security/node_modules/firebase-tools/lib/apiv2');
async function main() {
  const root = fs.realpathSync(path.join(__dirname, '../preview-qa'));
  const file = fs.realpathSync(process.argv[2]);
  assert.ok(file.startsWith(`${root}${path.sep}`), 'Probe target must remain in ignored preview-qa.');
  const target = JSON.parse(fs.readFileSync(file, 'utf8'));
  const project = 'focusnflow-myles-eziz';
  assert.equal(target.project, project);
  assert.match(target.fid, /^[a-zA-Z0-9_-]{20,200}$/);
  assert.match(target.topic, /^focusnflow_probe_\d+$/);
  await requireAuth({project, ...getGlobalDefaultAccount()});
  const client = new Client({urlPrefix: 'https://fcm.googleapis.com', auth: true});
  for (const stage of ['direct', 'topic']) {
    await client.post(`/v1/projects/${project}/messages:send`, {message: {
      ...(stage === 'direct' ? {fid: target.fid} : {topic: target.topic}),
      notification: {title: 'FocusNFlow verification', body: 'Development test notification.'},
      data: {verification: 'FocusNFlowDevelopmentProbe', stage, eventId: `${target.topic}-${stage}`},
      android: {priority: 'high'},
    }}, {skipLog: {reqBody: true, resBody: true}});
    console.log(`FCM ${stage} request accepted. Device receipt must be verified separately.`);
  }
}
main().catch(error => {
  console.error(`FCM probe send failed (${error.status ?? error.code ?? error.name}).`);
  process.exitCode = 1;
});
