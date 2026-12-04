import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { GameDatabase } from '../server/database';
import { createGameServer } from '../server/http';

test('2-player HTTP ranked flow: register, queue, match, mirrored Ban/Pick draft, battle, and MMR update', async (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'kora-arena-server-'));
  const db = new GameDatabase(dir, 'test-password');
  const server = createGameServer(db);
  await new Promise<void>((r) => server.listen(0, '127.0.0.1', r));
  t.after(async () => {
    await new Promise<void>((r) => server.close(() => r()));
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;
  const req = async (path: string, cookie: string, body?: unknown) => {
    const res = await fetch(base + path, {
      method: body === undefined ? 'GET' : 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Kora-Request': '1',
        Cookie: cookie,
      },
      ...(body === undefined ? {} : { body: JSON.stringify(body) }),
    });
    return { status: res.status, data: await res.json(), setCookie: res.headers.get('set-cookie') };
  };

  const r1 = await fetch(base + '/api/account/register', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Kora-Request': '1' },
    body: JSON.stringify({ username: 'PlayerOne', password: 'password123' }),
  });
  const c1 = r1.headers.get('set-cookie')!.split(';')[0];
  const r2 = await fetch(base + '/api/account/register', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', 'X-Kora-Request': '1' },
    body: JSON.stringify({ username: 'PlayerTwo', password: 'password123' }),
  });
  const c2 = r2.headers.get('set-cookie')!.split(';')[0];

  await req('/api/ranked/queue', c1, { spells: ['wind', 'fire', 'heal', 'shield'] });
  const q2 = await req('/api/ranked/queue', c2, { spells: ['ice', 'lightning', 'heal', 'haste'] });
  assert.equal(q2.data.state, 'matched');
  const st1 = await req('/api/ranked/status', c1);
  assert.equal(st1.data.state, 'matched');
  const code = q2.data.code as string;
  assert.equal(st1.data.code, code);

  // Side 1 submits ban first; side 0 must not see side 1's ban yet
  const d2Ban = await req('/api/pvp/draft', c2, { code, action: 'ban', heroes: ['zhar', 'vesper'] });
  assert.equal(d2Ban.status, 200);
  assert.deepEqual(d2Ban.data.draft.bans, [['zhar', 'vesper'], []]);
  const s1State = await req(`/api/pvp/state?code=${code}&metadata=1`, c1);
  assert.deepEqual(s1State.data.draft.bans, [[], []]);

  // Side 0 submits bans -> transitions to pick phase with both sides' bans revealed in own perspective
  const d1Ban = await req('/api/pvp/draft', c1, { code, action: 'ban', heroes: ['orin', 'kael'] });
  assert.equal(d1Ban.data.draft.phase, 'pick');
  assert.deepEqual(d1Ban.data.draft.bans, [
    ['orin', 'kael'],
    ['zhar', 'vesper'],
  ]);
  const d2View = await req(`/api/pvp/state?code=${code}`, c2);
  assert.deepEqual(d2View.data.draft.bans, [
    ['zhar', 'vesper'],
    ['orin', 'kael'],
  ]);

  // Alternate 10 picks following order [0,1,1,0,0,1,1,0,0,1]
  const pool = [
    'solan',
    'seren',
    'aurelia',
    'ezran',
    'lyra',
    'brann',
    'nyx',
    'raiko',
    'mira',
    'kira',
  ];
  let idx = 0;
  let finalPacket: Record<string, unknown> = d2View.data;
  while (finalPacket.draft && (finalPacket.draft as { phase: string }).phase === 'pick') {
    const cur1 = await req(`/api/pvp/state?code=${code}`, c1);
    const activeCookie = cur1.data.draft.currentSide === 0 ? c1 : c2;
    const picked = await req('/api/pvp/draft', activeCookie, {
      code,
      action: 'pick',
      hero: pool[idx++],
    });
    assert.equal(picked.data.error, null);
    finalPacket = picked.data;
  }

  // Battle starts in arena-v2 mode with mirrored state
  const state1 = (await req(`/api/pvp/state?code=${code}`, c1)).data;
  const state2 = (await req(`/api/pvp/state?code=${code}`, c2)).data;
  assert.equal(state1.state.arena, true);
  assert.equal(state2.state.arena, true);
  assert.equal(state1.state.hands[0].length, 6);
  assert.equal(state2.state.hands[0].length, 6);
  assert.equal(state1.state.opponentHandCount, 6);

  // Side 0 (c1) leaves -> forfeit loss for PlayerOne, win for PlayerTwo
  await req('/api/pvp/leave', c1, { code });
  const rOne = (await req('/api/ranked/me', c1)).data;
  const rTwo = (await req('/api/ranked/me', c2)).data;
  assert.equal(rOne.losses, 1);
  assert.equal(rOne.mmr, 980);
  assert.equal(rTwo.wins, 1);
  assert.equal(rTwo.mmr, 1020);
  const lb = await (await fetch(base + '/api/ranked/leaderboard')).json();
  assert.equal(lb.entries[0].username, 'PlayerTwo');
});
