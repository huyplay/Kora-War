import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { GameDatabase } from '../server/database';
import { createGameServer } from '../server/http';

test('accounts register, bind guest player, log in/out, and rate-limit bad logins', async (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'kora-accounts-'));
  const db = new GameDatabase(dir, 'test-password');
  const server = createGameServer(db);
  await new Promise<void>((r) => server.listen(0, '127.0.0.1', r));
  t.after(async () => {
    await new Promise<void>((r) => server.close(() => r()));
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });
  const base = `http://127.0.0.1:${(server.address() as { port: number }).port}`;
  const hdrs = (cookie?: string) => ({
    'Content-Type': 'application/json',
    'X-Kora-Request': '1',
    ...(cookie ? { Cookie: cookie } : {}),
  });

  // Unauthenticated ranked access fails
  assert.equal((await fetch(base + '/api/ranked/me')).status, 401);

  // Guest profile binds on register
  const guest = await fetch(base + '/api/player', { method: 'POST', headers: hdrs() });
  const guestCookie = guest.headers.get('set-cookie')!.split(';')[0];
  const guestId = (await guest.json()).player;

  // Reject bad username / short password
  assert.equal(
    (
      await fetch(base + '/api/account/register', {
        method: 'POST',
        headers: hdrs(guestCookie),
        body: JSON.stringify({ username: 'a!', password: 'password123' }),
      })
    ).status,
    400,
  );
  assert.equal(
    (
      await fetch(base + '/api/account/register', {
        method: 'POST',
        headers: hdrs(guestCookie),
        body: JSON.stringify({ username: 'Alice_01', password: 'short' }),
      })
    ).status,
    400,
  );

  // Register binds guest player ID
  const reg = await fetch(base + '/api/account/register', {
    method: 'POST',
    headers: hdrs(guestCookie),
    body: JSON.stringify({ username: 'Alice_01', password: 'password123' }),
  });
  assert.equal(reg.status, 201);
  const regBody = await reg.json();
  assert.equal(regBody.player, guestId);
  assert.equal(regBody.rating.mmr, 1000);
  const aliceCookie = reg.headers.get('set-cookie')!.split(';')[0];

  // Duplicate username rejected (case-insensitive)
  assert.equal(
    (
      await fetch(base + '/api/account/register', {
        method: 'POST',
        headers: hdrs(),
        body: JSON.stringify({ username: 'alice_01', password: 'password123' }),
      })
    ).status,
    400,
  );

  // Logout clears session, login restores it
  await fetch(base + '/api/account/logout', { method: 'POST', headers: hdrs(aliceCookie) });
  const meOut = await (await fetch(base + '/api/account/me', { headers: { Cookie: aliceCookie } })).json();
  assert.equal(meOut.loggedIn, false);

  const login = await fetch(base + '/api/account/login', {
    method: 'POST',
    headers: hdrs(),
    body: JSON.stringify({ username: 'Alice_01', password: 'password123' }),
  });
  assert.equal(login.status, 200);
  const loginCookie = login.headers.get('set-cookie')!.split(';')[0];
  const meIn = await (await fetch(base + '/api/account/me', { headers: { Cookie: loginCookie } })).json();
  assert.equal(meIn.loggedIn, true);
  assert.equal(meIn.username, 'Alice_01');

  // Rate-limit after 5 failed login attempts
  for (let i = 0; i < 5; i++) {
    const res = await fetch(base + '/api/account/login', {
      method: 'POST',
      headers: hdrs(),
      body: JSON.stringify({ username: 'Alice_01', password: 'wrongpassword' }),
    });
    assert.equal(res.status, 401);
  }
  const throttled = await fetch(base + '/api/account/login', {
    method: 'POST',
    headers: hdrs(),
    body: JSON.stringify({ username: 'Alice_01', password: 'password123' }),
  });
  assert.equal(throttled.status, 429);
});
