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
import { metaOf } from './meta';
import { presentationOf } from './presentation';
import { STEP } from './rules';
import { ORIGINS, ROLES } from './traits';

/** Builds the canonical Godot content.json payload from a ContentConfig (pure & browser-safe). */
export function buildGodotContentPayload(content: ContentConfig) {
  return {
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
    meta: metaOf(content),
    communication: communicationOf(content),
    presentation: presentationOf(content),
    items: content.items,
    audio: content.audio ? upgradeAudio(content.audio) : defaultAudio(),
    vfx: content.vfx,
    map: content.map,
    economy: content.economy,
  };
}
