export const SOUND_CUES = [
  'click',
  'play',
  'hit',
  'skill',
  'tower',
  'core',
  'death',
  'footstep',
  'win',
  'lose',
] as const;
export type SoundCue = (typeof SOUND_CUES)[number];
export interface SoundBinding {
  assetId: string;
  volume: number;
  rate: number;
  cooldownMs: number;
}
export interface AudioProfile {
  master: number;
  effects: number;
  ui: number;
  maxVoices: number;
  bgmVolume?: number;
  voiceVolume?: number;
  duckDipDb?: number;
  duckHoldSec?: number;
  x2TempoMult?: number;
  announcerCooldownMs?: number;
  ttsPitch?: number;
  ttsRate?: number;
  adaptiveBgmIntensity?: number;
  cues: Partial<Record<SoundCue, SoundBinding>>;
  heroes: Record<string, Partial<Record<'attack' | 'cast' | 'death' | 'footstep', SoundBinding>>>;
}
export interface TextureBinding {
  assetId: string;
  normalAssetId?: string;
  roughnessAssetId?: string;
  repeat: number;
  tint: string;
}

export const VFX_EVENTS = ['spawn', 'skill', 'heal', 'death', 'pulse', 'hit', 'projectile'] as const;
export type VfxEvent = (typeof VFX_EVENTS)[number];
export interface SpriteBinding {
  assetId: string;
  columns: number;
  rows: number;
  fps: number;
}
export function defaultAudio(): AudioProfile {
  return {
    master: 0.7,
    effects: 0.8,
    ui: 0.6,
    maxVoices: 12,
    bgmVolume: 0.7,
    voiceVolume: 0.85,
    duckDipDb: -6.5,
    duckHoldSec: 0.32,
    x2TempoMult: 1.25,
    announcerCooldownMs: 800,
    ttsPitch: 1.0,
    ttsRate: 1.05,
    adaptiveBgmIntensity: 1.0,
    cues: {},
    heroes: {},
  };
}
export function upgradeAudio(raw: unknown): AudioProfile {
  const def = defaultAudio();
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return def;
  const r = Object.fromEntries(
    Object.entries(structuredClone(raw) as Record<string, unknown>).filter(([, v]) => v !== undefined),
  ) as Partial<AudioProfile>;
  return { ...def, ...r, cues: r.cues ?? {}, heroes: r.heroes ?? {} };
}
