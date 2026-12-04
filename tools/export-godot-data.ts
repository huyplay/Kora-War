import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defaultContent } from '../src/data/content';
import {
  DEFAULT_ARENA_DECK,
  DEFAULT_CARD_DECK,
  ENEMY_ARENA_DECK,
  ENEMY_CARD_DECK,
} from '../src/data/card-decks';
import { LANES } from '../src/data/map';
import { STEP } from '../src/data/rules';
import { ORIGINS, ROLES } from '../src/data/traits';
import { COMPAT_GAMEPLAY, LEGACY_GAMEPLAY } from '../src/data/gameplay/defaults';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const outPath = resolve(root, 'godot/data/content.json');

const content = defaultContent();
const payload = {
  schema: content.schema,
  step: STEP,
  lanes: [...LANES],
  rules: content.rules,
  heroes: content.heroes,
  abilities: content.abilities,
  traits: {
    origins: ORIGINS,
    roles: ROLES,
  },
  decks: {
    defaultArena: DEFAULT_ARENA_DECK,
    enemyArena: ENEMY_ARENA_DECK,
    defaultCard: DEFAULT_CARD_DECK,
    enemyCard: ENEMY_CARD_DECK,
  },
  gameplay: content.gameplay ?? COMPAT_GAMEPLAY,
  legacyGameplay: LEGACY_GAMEPLAY,
  meta: content.meta,
  communication: content.communication,
  presentation: content.presentation,
  items: content.items,
  vfx: content.vfx,
  map: content.map,
  economy: content.economy,
};

mkdirSync(dirname(outPath), { recursive: true });
writeFileSync(outPath, `${JSON.stringify(payload, null, 2)}\n`, 'utf8');
console.log(
  `Exported Godot content.json (${payload.heroes.length} heroes, ${Object.keys(payload.abilities).length} abilities) -> ${outPath}`,
);

