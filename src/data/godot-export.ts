import {
  DEFAULT_ARENA_DECK,
  DEFAULT_CARD_DECK,
  ENEMY_ARENA_DECK,
  ENEMY_CARD_DECK,
} from './card-decks';
import { communicationOf } from './communication';
import type { ContentConfig } from './content';
import { COMPAT_GAMEPLAY, LEGACY_GAMEPLAY } from './gameplay/defaults';
import { LANES } from './map';
import { defaultAudio, upgradeAudio } from './media';
import { metaOf, ORIGIN_IDS, ROLE_IDS, type OriginId, type RoleId } from './meta';
import { presentationOf } from './presentation';
import { STEP } from './rules';
import { ORIGINS, ROLES } from './traits';

export interface GodotExportedTrait {
  id: string;
  icon: string;
  name: string;
  title: string;
  summary: string;
  effect: string;
  color: number;
  colorHex: string;
}

function parseHexToInt(hex: string, fallback = 0x38bdf8): { color: number; colorHex: string } {
  const clean = typeof hex === 'string' && /^#[a-f\d]{6}$/i.test(hex) ? hex.toUpperCase() : `#${fallback.toString(16).padStart(6, '0').toUpperCase()}`;
  return {
    color: Number.parseInt(clean.slice(1), 16),
    colorHex: clean,
  };
}

/** Builds the canonical Godot content.json payload from a ContentConfig (pure & browser-safe). */
export function buildGodotContentPayload(content: ContentConfig) {
  const meta = metaOf(content);
  const defaultArenaDeck = [...(meta.arenaDecks?.defaultPlayerDeck ?? DEFAULT_ARENA_DECK)];
  const enemyArenaDeck = [...(meta.arenaDecks?.defaultEnemyDeck ?? ENEMY_ARENA_DECK)];

  const origins = {} as Record<OriginId, GodotExportedTrait>;
  for (const id of ORIGIN_IDS) {
    const base = ORIGINS[id];
    const display = meta.traits.origins[id];
    const { color, colorHex } = parseHexToInt(display.color);
    origins[id] = {
      id,
      icon: base.icon,
      name: display.name,
      title: display.title,
      summary: display.summary,
      effect: display.summary,
      color,
      colorHex,
    };
  }

  const roles = {} as Record<RoleId, GodotExportedTrait>;
  for (const id of ROLE_IDS) {
    const base = ROLES[id];
    const display = meta.traits.roles[id];
    const { color, colorHex } = parseHexToInt(display.color);
    roles[id] = {
      id,
      icon: base.icon,
      name: display.name,
      title: display.title,
      summary: display.summary,
      effect: display.summary,
      color,
      colorHex,
    };
  }

  return {
    schema: content.schema,
    step: STEP,
    lanes: [...LANES],
    rules: content.rules,
    heroes: content.heroes,
    abilities: content.abilities,
    models: content.models ?? {},
    traits: {
      origins,
      roles,
    },
    decks: {
      defaultArena: defaultArenaDeck,
      enemyArena: enemyArenaDeck,
      defaultArenaDeck,
      enemyArenaDeck,
      defaultCard: DEFAULT_CARD_DECK,
      enemyCard: ENEMY_CARD_DECK,
    },
    gameplay: content.gameplay ?? COMPAT_GAMEPLAY,
    legacyGameplay: LEGACY_GAMEPLAY,
    meta,
    communication: communicationOf(content),
    presentation: presentationOf(content),
    items: content.items,
    audio: content.audio ? upgradeAudio(content.audio) : defaultAudio(),
    vfx: content.vfx,
    map: content.map,
    economy: content.economy,
  };
}
