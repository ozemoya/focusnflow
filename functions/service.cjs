class CommandError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
function fail(code, message) { throw new CommandError(code, message); }
function text(value, label, max = 80) {
  if (typeof value !== 'string' || !value.trim() || value.trim().length > max) fail('invalid-argument', `Check ${label}.`);
  return value.trim();
}
function integer(value, low, high, label) {
  if (!Number.isInteger(value) || value < low || value > high) fail('invalid-argument', `Check ${label}.`);
  return value;
}
function id(value) {
  if (typeof value !== 'string' || !/^[a-zA-Z0-9_-]{1,100}$/.test(value)) fail('invalid-argument', 'Invalid record ID.');
  return value;
}
function member(group, uid) {
  if (!group || group.archived || !group.memberIds.includes(uid)) fail('permission-denied', 'Group membership is required.');
}
function overlap(a, b) { return a.start < b.end && b.start < a.end; }
function remaining(timer, now) {
  return Math.max(0, timer.remainingMs - (timer.phase === 'running' ? Math.max(0, now - timer.anchorMs) : 0));
}

function createService(store, clock = Date.now) {
  return async function command(uid, data) {
    if (!uid) fail('unauthenticated', 'Sign in first.');
    if (!data || typeof data !== 'object') fail('invalid-argument', 'Missing command.');
    const action = data.action;
    if (action === 'setAvailability') {
      if (!Array.isArray(data.windows) || data.windows.length > 28) fail('invalid-argument', 'Use at most 28 free-time windows.');
      const windows = data.windows.map(w => {
        const start = integer(w.start, 0, clock() + 14 * 86400000, 'free-time start');
        const end = integer(w.end, start + 60000, start + 86400000, 'free-time end');
        return {start, end};
      }).sort((a,b) => a.start - b.start);
      return store.transaction(async tx => { tx.set(`studyWindows/${uid}`, {windows}); return {saved: true}; });
    }
    if (action === 'createGroup') {
      const groupId = id(data.groupId);
      const name = text(data.name, 'group name'), course = text(data.course, 'course');
      const capacity = integer(data.capacity, 2, 20, 'capacity');
      return store.transaction(async tx => {
        const path = `groups/${groupId}`, existing = await tx.get(path);
        if (existing) {
          if (existing.owner !== uid) fail('already-exists', 'Group ID already used.');
          return {groupId};
        }
        tx.set(path, {name, course, capacity, owner: uid, memberIds: [uid], archived: false, createdAt: clock(), updatedAt: clock()});
        tx.set(`groupCatalog/${groupId}`, {name, course, capacity, memberCount: 1});
        return {groupId};
      });
    }
    const groupId = id(data.groupId), groupPath = `groups/${groupId}`;
    return store.transaction(async tx => {
      const group = await tx.get(groupPath);
      if (!group || group.archived) fail('not-found', 'Group is unavailable.');
      if (['joinGroup', 'leaveGroup', 'removeMember'].includes(action)) {
        let members = [...group.memberIds];
        if (action === 'joinGroup') {
          if (members.includes(uid)) return {groupId};
          if (members.length >= group.capacity) fail('resource-exhausted', 'This group is full.');
          members.push(uid);
        } else {
          member(group, uid);
          const target = action === 'removeMember' ? id(data.memberId) : uid;
          if (action === 'removeMember' && group.owner !== uid) fail('permission-denied', 'Only the owner removes members.');
          if (target === group.owner) fail('failed-precondition', 'The owner must keep membership.');
          members = members.filter(m => m !== target);
        }
        tx.set(groupPath, {...group, memberIds: members, updatedAt: clock()});
        tx.set(`groupCatalog/${groupId}`, {name: group.name, course: group.course, capacity: group.capacity, memberCount: members.length});
        return {groupId};
      }
      member(group, uid);
      if (action === 'sendMessage') {
        const messageId = id(data.messageId), path = `${groupPath}/messages/${messageId}`;
        const body = text(data.body, 'message', 1000);
        const old = await tx.get(path);
        if (old) {
          if (old.author !== uid || old.body !== body) fail('already-exists', 'Message ID already used.');
          return {messageId};
        }
        tx.set(path, {author: uid, body, sentAt: clock(), deleted: false});
        return {messageId};
      }
      if (action === 'deleteMessage') {
        const path = `${groupPath}/messages/${id(data.messageId)}`, old = await tx.get(path);
        if (!old) fail('not-found', 'Message no longer exists.');
        if (old.author !== uid && group.owner !== uid) fail('permission-denied', 'Only author or owner can delete.');
        tx.set(path, {...old, body: '', deleted: true});
        return {deleted: true};
      }
      if (['proposeSession', 'reviseSession', 'acceptSession', 'cancelSession'].includes(action)) {
        const sessionId = id(data.sessionId), path = `${groupPath}/sessions/${sessionId}`;
        const old = await tx.get(path);
        if (action === 'proposeSession' || action === 'reviseSession') {
          if (old && action === 'proposeSession') {
            if (old.owner !== uid) fail('already-exists', 'Session ID already used.');
            return {sessionId};
          }
          if (action === 'reviseSession' && (!old || old.owner !== uid || old.status !== 'proposed')) fail('failed-precondition', 'Only your pending proposal can be revised.');
          const start = integer(data.start, clock(), clock() + 90 * 86400000, 'start time');
          const end = integer(data.end, start + 60000, start + 8 * 3600000, 'end time');
          const participants = [...new Set(data.participants ?? [])];
          if (!participants.length || participants.length > 20 || !participants.includes(uid) || participants.some(p => !group.memberIds.includes(p))) fail('invalid-argument', 'Choose current group members, including yourself.');
          tx.set(path, {owner: uid, title: text(data.title, 'session title'), participants, start, end, status: 'proposed', revision: (old?.revision ?? -1) + 1, updatedAt: clock()});
          return {sessionId};
        }
        if (!old) fail('not-found', 'Session not found.');
        if (group.owner !== uid && old.owner !== uid) fail('permission-denied', 'Only the organizer or group owner confirms sessions.');
        if (data.revision !== old.revision) fail('aborted', 'Session changed. Reload before retrying.');
        if (action === 'acceptSession' && old.status === 'accepted') return {sessionId};
        if (action === 'acceptSession' && (old.status !== 'proposed' || old.start <= clock())) fail('failed-precondition', 'Proposal can no longer be accepted.');
        if (action === 'acceptSession' && old.participants.some(p => !group.memberIds.includes(p))) fail('failed-precondition', 'A participant left the group. Revise the proposal.');
        const calendars = await Promise.all(old.participants.map(p => tx.get(`calendars/${p}`)));
        const availability = action === 'acceptSession' ? await Promise.all(old.participants.map(p => tx.get(`studyWindows/${p}`))) : [];
        if (action === 'acceptSession' && availability.some(a => !(a?.windows ?? []).some(w => w.start <= old.start && w.end >= old.end))) fail('failed-precondition', 'Every participant must publish a free-time window covering this session.');
        for (let i = 0; i < old.participants.length; i++) {
          let entries = (calendars[i]?.entries ?? []).filter(e => e.end > clock() && !(e.groupId === groupId && e.sessionId === sessionId));
          if (action === 'acceptSession') {
            if (entries.some(e => overlap(e, old))) fail('already-exists', 'A participant already has an overlapping session.');
            if (entries.length >= 100) fail('resource-exhausted', 'Too many upcoming sessions.');
            entries.push({groupId, sessionId, start: old.start, end: old.end});
          }
          tx.set(`calendars/${old.participants[i]}`, {entries});
        }
        tx.set(path, {...old, status: action === 'acceptSession' ? 'accepted' : 'cancelled', revision: old.revision + 1, updatedAt: clock()});
        return {sessionId};
      }
      if (action === 'timer') {
        const sessionId = id(data.sessionId), session = await tx.get(`${groupPath}/sessions/${sessionId}`);
        if (!session || session.status !== 'accepted' || !session.participants.includes(uid)) fail('permission-denied', 'An accepted session and participant access are required.');
        const path = `${groupPath}/timers/${sessionId}`, old = await tx.get(path);
        const op = id(data.operationId), opPath = `${groupPath}/timerOperations/${uid}_${op}`, previous = await tx.get(opPath);
        if (previous) {
          if (previous.sessionId !== sessionId || previous.transition !== data.transition) fail('already-exists', 'Operation ID already used.');
          return {...previous.result, serverNow: clock()};
        }
        if ((old?.revision ?? 0) !== data.revision) fail('aborted', 'Timer changed. Reload before retrying.');
        const now = clock();
        let timer;
        if (data.transition === 'start') {
          if (old && remaining(old, now) > 0 && old.phase !== 'idle') fail('failed-precondition', 'Timer already active.');
          timer = {phase: 'running', remainingMs: integer(data.minutes, 1, 120, 'duration') * 60000};
        } else if (data.transition === 'pause' && old?.phase === 'running') {
          timer = {phase: 'paused', remainingMs: remaining(old, now)};
        } else if (data.transition === 'resume' && old?.phase === 'paused' && old.remainingMs > 0) {
          timer = {phase: 'running', remainingMs: old.remainingMs};
        } else if (data.transition === 'reset') {
          timer = {phase: 'idle', remainingMs: 0};
        } else fail('failed-precondition', 'This timer action is not available.');
        timer = {...timer, anchorMs: now, revision: (old?.revision ?? 0) + 1};
        tx.set(path, timer);
        const result = {revision: timer.revision, serverNow: now};
        tx.set(opPath, {sessionId, transition: data.transition, result, createdAt: now});
        return result;
      }
      fail('invalid-argument', 'Unknown command.');
    });
  };
}
module.exports = {createService, CommandError, overlap, remaining};
