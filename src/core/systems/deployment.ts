import type { Battle } from '../Battle';
import { canDeployAt, isLane } from '../physics/lane-space';
import type { Side, Unit } from '../types';
import { currentPhase } from './pacing';
import { updateFieldSynergies } from './synergies';
export function validateDeployment(
  battle: Battle,
  side: Side,
  heroId: string,
  lane: number,
  x = side === 0 ? -12 : 12,
  uid?: number,
): string | null {
  if (side !== 0 && side !== 1) return 'Phe không hợp lệ.';
  if (battle.phase !== 'playing') return 'Trận đấu chưa sẵn sàng.';
  if (!isLane(lane) || !Number.isFinite(x)) return 'Vị trí không hợp lệ.';
  if (!canDeployAt(side, x, battle.gameplay.board)) return 'Triển khai trong vùng sáng bên mình.';
  const h = battle.heroes[heroId];
  if (!h || !battle.decks[side].includes(heroId)) return 'Tướng không nằm trong đội hình.';
  if (!battle.held(side, heroId, uid)) return 'Thẻ không còn trên tay.';
  if (battle.mana[side] + 1e-8 < h.cost) return `Cần ${h.cost} mana để gọi ${h.name}.`;
  if ((battle.cooldowns[side][heroId] || 0) > battle.time) return 'Thẻ đang hồi. Hãy chọn tướng khác.';
  if (battle.units.length >= battle.maxUnits) return 'Chiến trường đang đầy quân.';
  return null;
}
export function deployUnit(
  battle: Battle,
  side: Side,
  heroId: string,
  lane: number,
  x = side === 0 ? -12 : 12,
  uid?: number,
): string | null {
  const error = battle.canPlay(side, heroId, lane, x, uid);
  if (error) return error;
  const base = battle.heroes[heroId];
  const multiplier =
    side === 0 ? 1 + ((battle.levels[heroId] || 1) - 1) * battle.gameplay.combat.levelGrowth : 1;
  const h = { ...base, hp: base.hp * multiplier, attack: base.attack * multiplier };
  battle.mana[side] -= h.cost;
  const phase = battle.arena ? currentPhase(battle.gameplay, battle.time) : {};
  const cardCooldown =
    'cardCooldown' in phase ? phase.cardCooldown : battle.content.rules.cardCooldown;
  battle.cooldowns[side][heroId] = battle.time + cardCooldown;
  const newId = battle.nextId++;
  let star: number | undefined;
  let baseMaxHp: number | undefined;
  let baseAttack: number | undefined;
  if (battle.arena) {
    star = 1;
    if (battle.arena.stars.enabled) {
      const need = battle.arena.stars.mergeCount - 1;
      while (star < battle.arena.stars.maxStar) {
        const matches = battle.units
          .filter((unit) => unit.hp > 0 && unit.side === side && unit.heroId === heroId && (unit.star ?? 1) === star)
          .sort((a, b) => a.id - b.id);
        if (matches.length < need) break;
        const consumed = matches.slice(0, need);
        const consumedIds = new Set(consumed.map((unit) => unit.id));
        battle.units = battle.units.filter((unit) => !consumedIds.has(unit.id));
        star++;
        for (const old of consumed)
          battle.emit({
            type: 'merge',
            side,
            lane: old.lane,
            x: old.x,
            toX: x,
            heroId,
            value: star,
            targetId: newId,
          });
      }
    }
    baseMaxHp = h.hp * (battle.arena.stars.health[star - 1] ?? 1);
    baseAttack = h.attack * (battle.arena.stars.attack[star - 1] ?? 1);
  }
  const maxHp = battle.buff(side, heroId, 'health', baseMaxHp ?? h.hp);
  const u: Unit = {
    id: newId,
    heroId,
    side,
    lane,
    x,
    previousX: x,
    hp: maxHp,
    maxHp,
    shield: battle.buff(side, heroId, 'shield', 0),
    attack: battle.buff(side, heroId, 'attack', baseAttack ?? h.attack),
    range: h.range,
    speed: h.speed,
    attackCd: battle.gameplay.combat.initialAttackDelay,
    skillCd: Math.min(battle.gameplay.combat.initialSkillDelay, h.skillCooldown),
    slowUntil: 0,
    slowFactor: 1,
    stunUntil: 0,
    born: battle.time,
    attackAt: -10,
    skillAt: -10,
    state: 'move',
    ...(battle.arena ? { star, baseMaxHp, baseAttack } : {}),
  };
  battle.units.push(u);
  if (battle.arena) {
    updateFieldSynergies(battle);
    u.shield = battle.buff(side, heroId, 'shield', 0);
  }
  battle.stats[side].deployed++;
  battle.stats[side].spent += h.cost;
  battle.emit({ type: 'spawn', side, lane, x, heroId });
  battle.consumeCard(side, heroId, uid);
  return null;
}
