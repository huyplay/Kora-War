import { Battle } from './Battle';
import type { Difficulty } from './types';
import type { ContentConfig } from '../data/content';
import { validateCardDeck } from '../data/card-decks';
import { isSpell } from '../data/spells';
import { gameplayOf } from '../data/gameplay';

export function arenaBattle(
  cards: string[],
  content: ContentConfig,
  seed: number,
  enemyCards = gameplayOf(content).deck.aiCards,
  difficulty: Difficulty = 'normal',
) {
  const gameplay = gameplayOf(content);
  validateCardDeck(cards, gameplay, true);
  validateCardDeck(enemyCards, gameplay, true);
  const allowed = new Set(content.heroes.map((h) => h.id));
  for (const id of [...cards, ...enemyCards]) {
    if (!isSpell(id) && !allowed.has(id)) throw new Error('Tướng không có trong catalog hiện hành.');
  }
  return new Battle(
    [...new Set(cards.filter((id) => !isSpell(id)))],
    difficulty,
    seed,
    [...new Set(enemyCards.filter((id) => !isSpell(id)))],
    content,
    {},
    {
      spells: [cards.filter(isSpell), enemyCards.filter(isSpell)],
      cardDecks: [cards, enemyCards],
      arena: true,
    },
  );
}
