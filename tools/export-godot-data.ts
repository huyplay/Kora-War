import { mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defaultContent, type ContentConfig } from '../src/data/content';
import { buildGodotContentPayload } from '../src/data/godot-export';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const outPath = resolve(root, 'godot/data/content.json');

async function loadSourceContent(): Promise<ContentConfig> {
  if (!process.argv.includes('--from-db')) return defaultContent();
  const dirFlagIdx = process.argv.indexOf('--data-dir');
  const dataDir =
    dirFlagIdx >= 0 && process.argv[dirFlagIdx + 1]
      ? resolve(process.argv[dirFlagIdx + 1])
      : resolve(root, process.env.KORA_DATA_DIR || '.data');
  const { GameDatabase } = await import('../server/database');
  const db = new GameDatabase(dataDir, process.env.KORA_ADMIN_PASSWORD);
  try {
    return db.config().published;
  } finally {
    db.close();
  }
}

const content = await loadSourceContent();
const payload = buildGodotContentPayload(content);

mkdirSync(dirname(outPath), { recursive: true });
writeFileSync(outPath, `${JSON.stringify(payload, null, 2)}\n`, 'utf8');
console.log(
  `Exported Godot content.json (${payload.heroes.length} heroes, ${Object.keys(payload.abilities).length} abilities) -> ${outPath}`,
);
