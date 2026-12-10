import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { calculateElo, rankTier } from '../src/data/ranked';
import { defaultContent } from '../src/data/content';
import { GameDatabase } from '../server/database';
import { PvpRooms } from '../server/pvp';
import { MatchmakingQueue } from '../server/matchmaking';

test('rank tiers and Elo K-factor follow specification', () => {
  assert.equal(rankTier(950), 'Đồng');
  assert.equal(rankTier(1100), 'Bạc');
  assert.equal(rankTier(1200), 'Vàng');
  assert.equal(rankTier(1350), 'Bạch Kim');
  assert.equal(rankTier(1500), 'Kim Cương');
  assert.equal(rankTier(1650), 'Tinh Anh');
  assert.equal(rankTier(1800), 'Cao Thủ');

  const first = calculateElo(1000, 1000, 0, 0, 0);
  assert.equal(first.delta0, 20);
  assert.equal(first.delta1, -20);

  const vet = calculateElo(1000, 1000, 10, 10, 0);
  assert.equal(vet.delta0, 16);
  assert.equal(vet.delta1, -16);
});

test('matchmaking queue expands MMR window over injected clock and pairs ranked rooms', () => {
  let now = 0;
  const content = defaultContent();
  const rooms = new PvpRooms(() => now);
  const mmr: Record<string, number> = { p1: 1000, p2: 1200 };
  const queue = new MatchmakingQueue(
    rooms,
    () => content,
    (p) => mmr[p],
    () => now,
  );

  // 200 MMR gap exceeds initial 100 window
  assert.equal(queue.enqueue('p1').state, 'searching');
  assert.equal(queue.enqueue('p2').state, 'searching');

  // After 20s, window is 100 + 50*2 = 200 -> matches!
  now = 20000;
  const s1 = queue.status('p1');
  const s2 = queue.status('p2');
  assert.equal(s1.state, 'matched');
  assert.equal(s2.state, 'matched');
  assert.equal(s1.code, s2.code);
});

test('ranked results are recorded idempotently and forfeit on leave updates leaderboard', (t) => {
  const dir = mkdtempSync(join(tmpdir(), 'kora-ranked-'));
  const db = new GameDatabase(dir, 'test-password');
  t.after(() => {
    db.close();
    rmSync(dir, { recursive: true, force: true });
  });

  const a = db.registerAccount('Alpha', 'password123');
  const b = db.registerAccount('Beta', 'password123');

  let now = 1000;
  const rooms = new PvpRooms(
    () => now,
    (info) => {
      if (info.mode === 'ranked') db.recordRanked(info.code, info.players[0], info.players[1], info.winner);
    },
  );
  const { code } = rooms.createRanked(a.player, b.player, defaultContent());
  // Player A leaves during draft -> forfeit loss for A, win for B
  rooms.leave(a.player, code);

  // Recording again is idempotent
  const first = db.recordRanked(code, a.player, b.player, 1);
  assert.equal(first.delta0, -20);
  assert.equal(first.delta1, 20);
  assert.equal(db.ratingOf(a.player).losses, 1);
  assert.equal(db.ratingOf(b.player).wins, 1);
  assert.equal(db.ratingOf(b.player).mmr, 1020);

  const board = db.leaderboard(50);
  assert.equal(board.length, 2);
  assert.equal(board[0].username, 'Beta');
  assert.equal(board[1].username, 'Alpha');
});
