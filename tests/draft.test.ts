import test from 'node:test';
import assert from 'node:assert/strict';
import { Draft, aiDraftBans, aiDraftChoice } from '../src/core/draft';
import { arenaBattle } from '../src/core/arena-battle';
import { defaultContent } from '../src/data/content';
import { arenaDeckError } from '../src/data/gameplay';

function rng(seed: number) {
  let state = seed >>> 0 || 1;
  return () => {
    state ^= state << 13;
    state ^= state >>> 17;
    state ^= state << 5;
    return (state >>> 0) / 4294967296;
  };
}

test('draft hides opponent bans until both sides submit, then reveals and enforces turn order', () => {
  const c = defaultContent();
  const draft = new Draft(c, rng(10));
  assert.equal(draft.phase, 'ban');
  assert.equal(draft.submitBans(0, ['vesper', 'zhar']), null);
  assert.equal(draft.phase, 'ban');
  assert.deepEqual(draft.view(0).bans, [['vesper', 'zhar'], []]);
  assert.deepEqual(draft.view(1).bans, [[], []]);

  // Duplicate ban across sides is allowed; submitting twice is rejected
  assert.match(draft.submitBans(0, ['solan'])!, /đã khóa/);
  assert.equal(draft.submitBans(1, ['vesper', 'orin']), null);
  assert.equal(draft.phase, 'pick');
  assert.deepEqual(draft.view(1).bans, [
    ['vesper', 'zhar'],
    ['vesper', 'orin'],
  ]);
  assert.equal(draft.currentSide(), 0);

  // Banned heroes and out-of-turn picks are rejected
  assert.match(draft.pick(0, 'vesper')!, /cấm/);
  assert.match(draft.pick(1, 'solan')!, /lượt/);
  assert.equal(draft.pick(0, 'solan'), null);
  assert.equal(draft.currentSide(), 1);
  assert.match(draft.pick(1, 'solan')!, /được chọn/);
});

test('draft timeouts resolve bans cleanly, auto-pick in turn order, and build valid 14-card arena decks', () => {
  const c = defaultContent();
  const d1 = new Draft(c, rng(77));
  const d2 = new Draft(c, rng(77));

  for (const d of [d1, d2]) {
    assert.equal(d.submitBans(0, ['zhar']), null);
    d.timeout(); // side 1 did not submit -> submits [] and advances to pick
    assert.equal(d.phase, 'pick');
    assert.deepEqual(d.bans, [['zhar'], []]);
    while (d.phase === 'pick') d.timeout();
  }

  assert.equal(d1.phase, 'done');
  assert.deepEqual(d1.picks, d2.picks);
  assert.equal(d1.picks[0].length, 5);
  assert.equal(d1.picks[1].length, 5);

  const deck0 = d1.deck(0, ['lightning', 'ice']);
  const deck1 = d1.deck(1);
  assert.equal(arenaDeckError(deck0, c.gameplay!), null);
  assert.equal(arenaDeckError(deck1, c.gameplay!), null);
  assert.ok(deck0.includes('lightning') && deck0.includes('ice'));
  assert.doesNotThrow(() => arenaBattle(deck0, c, 5, deck1));
});

test('AI draft bans high-cost heroes and prefers origin/role synergy picks', () => {
  const c = defaultContent();
  const bans = aiDraftBans(c, 2, rng(1));
  assert.equal(bans.length, 2);
  const bannedCosts = bans.map((id) => c.heroes.find((h) => h.id === id)!.cost);
  assert.ok(bannedCosts.every((cost) => cost >= 4));

  const d = new Draft(c, rng(2));
  d.submitBans(0, []);
  d.submitBans(1, []);
  d.pick(0, 'solan'); // dawn + vanguard
  d.pick(1, 'kael');
  d.pick(1, 'bjorn');
  const next = aiDraftChoice(d, 0, c, () => 0);
  // Seren (dawn/guardian) and Kira (grove/vanguard) score 2 (same origin/role) + 1 (new role) = 3;
  // Aurelia (dawn/support) and Ezran (dawn/ranger) also score 3. Must pick a dawn or vanguard hero!
  const hero = c.heroes.find((h) => h.id === next)!;
  assert.ok(hero.origin === 'dawn' || hero.role === 'vanguard');
});

