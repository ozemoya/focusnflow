const {test} = require('node:test');
const assert = require('node:assert/strict');
const {createService, remaining} = require('../service.cjs');
function fixture() {
  const data = new Map(); let tail = Promise.resolve(), now = 100000000;
  const store = {transaction: fn => {
    const result = tail.then(async () => {
      const writes = new Map();
      const value = await fn({get: async key => structuredClone(data.get(key) ?? null), set: (key, value) => writes.set(key, structuredClone(value))});
      for (const [key, value] of writes) data.set(key, value);
      return value;
    });
    tail = result.catch(() => {}); return result;
  }};
  return {data, run: createService(store, () => now), tick: ms => now += ms, time: () => now};
}
async function group(f, capacity = 3) {
  await f.run('alice', {action: 'createGroup', groupId: 'g', name: 'Study', course: 'CS', capacity});
  for (const uid of ['alice','bob']) await f.run(uid, {action:'setAvailability',windows:[{start:f.time(),end:f.time()+86400000}]});
}
async function proposal(f, sessionId, start = f.time() + 60000, end = start + 60000) {
  await f.run('alice', {action: 'proposeSession', groupId: 'g', sessionId, title: 'Practice', start, end, participants: ['alice', 'bob']});
}
const code = name => e => e.code === name;
test('authentication and input validation reject before writes', async () => {
  const f = fixture(); await assert.rejects(f.run(null, {}), code('unauthenticated'));
  await assert.rejects(f.run('a', {action: 'createGroup', groupId: '../bad', name: '', capacity: 1}), code('invalid-argument'));
  assert.equal(f.data.size, 0);
});
test('concurrent last-place joins admit one; retry does not duplicate', async () => {
  const f = fixture(); await group(f, 2);
  const result = await Promise.allSettled(['bob', 'charlie'].map(uid => f.run(uid, {action: 'joinGroup', groupId: 'g'})));
  assert.equal(result.filter(r => r.status === 'fulfilled').length, 1);
  await f.run('bob', {action: 'joinGroup', groupId: 'g'});
  assert.deepEqual(f.data.get('groups/g').memberIds, ['alice', 'bob']);
});
test('owner removal revokes commands and owner cannot leave', async () => {
  const f = fixture(); await group(f); await f.run('bob', {action: 'joinGroup', groupId: 'g'});
  await assert.rejects(f.run('bob', {action: 'removeMember', groupId: 'g', memberId: 'alice'}), code('permission-denied'));
  await f.run('alice', {action: 'removeMember', groupId: 'g', memberId: 'bob'});
  await assert.rejects(f.run('bob', {action: 'sendMessage', groupId: 'g', messageId: 'm', body: 'hi'}), code('permission-denied'));
  await assert.rejects(f.run('alice', {action: 'leaveGroup', groupId: 'g'}), code('failed-precondition'));
});
test('message retries are idempotent; conflicting payload denied; tombstone retained', async () => {
  const f = fixture(); await group(f);
  const message = {action: 'sendMessage', groupId: 'g', messageId: 'm', body: 'hello'};
  await f.run('alice', message); await f.run('alice', message);
  await assert.rejects(f.run('alice', {...message, body: 'changed'}), code('already-exists'));
  await f.run('alice', {action: 'deleteMessage', groupId: 'g', messageId: 'm'});
  assert.equal(f.data.get('groups/g/messages/m').deleted, true);
});
test('concurrent overlapping accept conflicts; adjacent is permitted; cancel frees slot', async () => {
  const f = fixture(); await group(f); await f.run('bob', {action: 'joinGroup', groupId: 'g'});
  await proposal(f, 'one'); await proposal(f, 'two');
  const accept = sessionId => f.run('alice', {action: 'acceptSession', groupId: 'g', sessionId, revision: 0});
  const results = await Promise.allSettled(['one', 'two'].map(accept));
  assert.equal(results.filter(r => r.status === 'fulfilled').length, 1);
  await proposal(f, 'adjacent', f.time() + 120000, f.time() + 180000); await accept('adjacent');
  await f.run('alice', {action: 'cancelSession', groupId: 'g', sessionId: 'one', revision: 1});
  await accept('two');
});
test('invalid intervals, stale revisions and departed participants are rejected', async () => {
  const f = fixture(); await group(f); await f.run('bob', {action: 'joinGroup', groupId: 'g'});
  await assert.rejects(proposal(f, 'invalid', f.time() + 60000, f.time()), code('invalid-argument'));
  await proposal(f, 'one');
  await assert.rejects(f.run('alice', {action: 'acceptSession', groupId: 'g', sessionId: 'one', revision: 9}), code('aborted'));
  await f.run('bob', {action: 'leaveGroup', groupId: 'g'});
  await assert.rejects(f.run('alice', {action: 'acceptSession', groupId: 'g', sessionId: 'one', revision: 0}), code('failed-precondition'));
});
test('acceptance requires every participant free-time window', async () => {
  const f=fixture(); await group(f); await f.run('bob',{action:'joinGroup',groupId:'g'}); await proposal(f,'one');
  await f.run('bob',{action:'setAvailability',windows:[]});
  await assert.rejects(f.run('alice',{action:'acceptSession',groupId:'g',sessionId:'one',revision:0}),code('failed-precondition'));
  await assert.rejects(f.run('bob',{action:'setAvailability',windows:[{start:10,end:1}]}),code('invalid-argument'));
});
test('timer uses server anchor, idempotent operations and revision conflicts', async () => {
  const f = fixture(); await group(f); await f.run('bob', {action: 'joinGroup', groupId: 'g'}); await proposal(f, 's');
  await f.run('alice', {action: 'acceptSession', groupId: 'g', sessionId: 's', revision: 0});
  const start = {action: 'timer', groupId: 'g', sessionId: 's', transition: 'start', minutes: 25, revision: 0, operationId: 'start'};
  await f.run('alice', start); f.tick(10000);
  const replay=await f.run('alice', start);
  assert.equal(replay.serverNow,f.time());
  assert.equal(remaining(f.data.get('groups/g/timers/s'), f.time()), 1490000);
  await assert.rejects(f.run('bob', {...start, transition: 'pause', operationId: 'p'}), code('aborted'));
  await f.run('bob', {...start, transition: 'pause', revision: 1, operationId: 'p'}); f.tick(90000);
  assert.equal(remaining(f.data.get('groups/g/timers/s'), f.time()), 1490000);
  await f.run('bob', {...start, transition: 'resume', revision: 2, operationId: 'r'}); f.tick(1500000);
  assert.equal(remaining(f.data.get('groups/g/timers/s'), f.time()), 0);
});
