import { SOUND_CUES, upgradeAudio } from '../data/media';
import { esc, input, rangeInput, resetButton } from './html';
import type { State } from './types';

export function audioEditor(state: State) {
  const audio = upgradeAudio(state.draft.audio);
  const labels = {
    click: 'Chạm UI',
    play: 'Triệu hồi',
    hit: 'Va chạm',
    skill: 'Thi triển phép',
    tower: 'Trụ',
    core: 'Lõi',
    death: 'Tử trận',
    footstep: 'Bước chân',
    win: 'Chiến thắng',
    lose: 'Thất bại',
    attack: 'Tấn công',
    cast: 'Kỹ năng',
  };
  const row = (path: string, cue: keyof typeof labels, binding?: import('../data/media').SoundBinding) =>
    `<div class="sound-row"><b>${labels[cue]}</b><label>Âm thanh<select data-sound="${path}"><option value="">Mặc định</option>${state.assets
      .filter((a) => a.kind === 'audio' && !a.archived)
      .map(
        (a) =>
          `<option value="${a.id}" ${a.id === binding?.assetId ? 'selected' : ''}>${esc(a.name)}</option>`,
      )
      .join(
        '',
      )}</select></label>${binding ? `${input(`${path}.volume`, 'Âm lượng 0–1', binding.volume)}${input(`${path}.rate`, 'Tốc độ 0.5–2', binding.rate)}${input(`${path}.cooldownMs`, 'Giãn cách (ms)', binding.cooldownMs)}<button type="button" data-listen="${binding.assetId}" data-listen-path="${path}">▶ Nghe</button>` : ''}</div>`;
  return `<article class="panel"><div class="section-title"><div><span class="eyebrow">AUDIO MIXER</span><h2>Âm thanh Elyndra</h2></div>${resetButton('audio')}</div><div class="form-grid">${rangeInput('audio.master', 'Tổng (master)', audio.master, 0, 1, 0.01)}${rangeInput('audio.effects', 'Chiến đấu (effects)', audio.effects, 0, 1, 0.01)}${rangeInput('audio.ui', 'Giao diện (ui)', audio.ui, 0, 1, 0.01)}${rangeInput('audio.maxVoices', 'Số tiếng đồng thời', audio.maxVoices, 1, 24, 1)}</div><p class="muted">WAV PCM / Ogg Vorbis hoặc Opus · tối đa 15 giây. Bước chân và va chạm có giãn cách để giữ tiếng rõ trên mobile.</p></article>
  <article class="panel"><h3>Nhạc nền BGM, X2 Mana & Ducking</h3><div class="form-grid">${rangeInput('audio.bgmVolume', 'Âm lượng nhạc nền BGM', audio.bgmVolume ?? 0.7, 0, 1, 0.01)}${rangeInput('audio.adaptiveBgmIntensity', 'Cường độ nhạc nền thích ứng', audio.adaptiveBgmIntensity ?? 1.0, 0, 2.0, 0.05)}${rangeInput('audio.x2TempoMult', 'Tốc độ nhạc pha X2 Mana', audio.x2TempoMult ?? 1.25, 1.0, 1.75, 0.01, '×')}${rangeInput('audio.duckDipDb', 'Giảm BGM khi có giọng/hiệu ứng lớn', audio.duckDipDb ?? -6.5, -24, 0, 0.5, 'dB')}${rangeInput('audio.duckHoldSec', 'Thời gian giữ Ducking', audio.duckHoldSec ?? 0.32, 0.05, 2, 0.01, 's')}</div></article>
  <article class="panel"><h3>Giọng Thuyết Minh (Announcer & TTS)</h3><div class="form-grid">${rangeInput('audio.voiceVolume', 'Âm lượng giọng đọc', audio.voiceVolume ?? 0.85, 0, 1, 0.01)}${rangeInput('audio.announcerCooldownMs', 'Giãn cách giữa 2 câu đọc', audio.announcerCooldownMs ?? 800, 100, 5000, 50, 'ms')}${rangeInput('audio.ttsPitch', 'Cao độ TTS (pitch)', audio.ttsPitch ?? 1.0, 0.5, 2.0, 0.05, '×')}${rangeInput('audio.ttsRate', 'Tốc độ đọc TTS (rate)', audio.ttsRate ?? 1.05, 0.5, 2.0, 0.05, '×')}</div></article>
  <article class="panel"><h3>Âm thanh hệ thống & công trình</h3>${SOUND_CUES.map((cue) => row(`audio.cues.${cue}`, cue, audio.cues[cue])).join('')}</article><article class="panel"><h3>Âm thanh từng nhân vật</h3>${state.draft.heroes.map((h) => `<details><summary>${h.name} · ${h.origin}</summary>${(['attack', 'cast', 'death', 'footstep'] as const).map((cue) => row(`audio.heroes.${h.id}.${cue}`, cue, audio.heroes[h.id]?.[cue])).join('')}</details>`).join('')}</article><audio id="sound-preview" controls hidden></audio>`;
}
