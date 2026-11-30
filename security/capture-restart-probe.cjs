const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const log = fs.readFileSync(process.argv[2], 'utf8');
const match = log.match(/FOCUS_RESTART_PROBE=(\{[^\r\n]+\})/);
assert.ok(match, 'No completed seed identity record found.');
const record = JSON.parse(match[1]);
assert.equal(record.project, 'focusnflow-myles-eziz');
assert.equal(typeof record.AUTH_EXPECTED_UID, 'string');
assert.equal(typeof record.AUTH_EXPECTED_EMAIL, 'string');
assert.ok(/^[A-Za-z0-9_-]{1,128}$/.test(record.AUTH_EXPECTED_UID));
assert.ok(/^restart-[0-9a-f]{16}@example\.invalid$/.test(record.AUTH_EXPECTED_EMAIL));
const privateRoot = path.resolve(__dirname, '../preview-qa');
const output = path.resolve(process.argv[3]);
assert.ok(output.startsWith(privateRoot + path.sep) && output.endsWith('.json'), 'Expectations must stay in ignored preview-qa.');
fs.writeFileSync(output, JSON.stringify({
  AUTH_EXPECTED_UID: record.AUTH_EXPECTED_UID,
  AUTH_EXPECTED_EMAIL: record.AUTH_EXPECTED_EMAIL,
}, null, 2));
console.log('Saved private expected identity; no passwords or tokens copied.');
