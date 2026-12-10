import { copyFileSync, existsSync, mkdirSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { GameDatabase } from '../server/database';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '..');
const dataDir = resolve(root, '.data');
const heroesOutDir = resolve(root, 'godot/assets/riot/heroes');
const structuresOutDir = resolve(root, 'godot/assets/riot/structures');
const bindingsOutPath = resolve(root, 'godot/data/model_bindings.json');

mkdirSync(heroesOutDir, { recursive: true });
mkdirSync(structuresOutDir, { recursive: true });
mkdirSync(dirname(bindingsOutPath), { recursive: true });

const db = new GameDatabase(dataDir);
const published = db.config().published;
const assetRows = db.assets(false);
const assetById = new Map(assetRows.map((row) => [row.id, row]));

interface HeroBindingEntry {
  path: string;
  height: number;
  yaw: number;
  clips: Record<string, string>;
  source: string;
  triangles: number;
}

const heroesOut: Record<string, HeroBindingEntry> = {};
for (const [heroId, binding] of Object.entries(published.models || {})) {
  if (!binding?.assetId) {
    console.warn(`WARN: hero ${heroId} has no assetId`);
    continue;
  }
  const asset = assetById.get(binding.assetId);
  if (!asset) {
    console.warn(`WARN: asset ${binding.assetId} for hero ${heroId} not found in DB`);
    continue;
  }
  const srcPath = resolve(dataDir, asset.path);
  if (!existsSync(srcPath)) {
    console.warn(`WARN: missing source GLB for ${heroId}: ${srcPath}`);
    continue;
  }
  const dstPath = resolve(heroesOutDir, `${heroId}.glb`);
  copyFileSync(srcPath, dstPath);

  const meta = (asset.metadata ?? {}) as { triangles?: number };
  heroesOut[heroId] = {
    path: `res://assets/riot/heroes/${heroId}.glb`,
    height: binding.height,
    yaw: binding.yaw ?? 0,
    clips: (binding.clips ?? {}) as Record<string, string>,
    source: asset.name,
    triangles: Number(meta.triangles ?? 0),
  };
}

interface StructureBindingEntry {
  path: string;
  height: number;
  source?: string;
  triangles?: number;
}

const structuresOut: Record<string, StructureBindingEntry> = {};

function exportStructure(key: string, assetId: string | undefined, defaultHeight: number) {
  if (!assetId) {
    console.warn(`WARN: structure ${key} assetId not configured`);
    return;
  }
  const asset = assetById.get(assetId);
  if (!asset) {
    console.warn(`WARN: structure ${key} asset ${assetId} missing in DB`);
    return;
  }
  const srcPath = resolve(dataDir, asset.path);
  if (!existsSync(srcPath)) {
    console.warn(`WARN: missing structure GLB for ${key}: ${srcPath}`);
    return;
  }
  const dstPath = resolve(structuresOutDir, `${key}.glb`);
  copyFileSync(srcPath, dstPath);
  const meta = (asset.metadata ?? {}) as { triangles?: number };
  structuresOut[key] = {
    path: `res://assets/riot/structures/${key}.glb`,
    height: defaultHeight,
    source: asset.name,
    triangles: Number(meta.triangles ?? 0),
  };
}

exportStructure('tower', published.map?.towerAssetId, 4.2);
exportStructure('core', published.map?.coreAssetId, 5.0);

const inhibitorAsset = assetRows.find((row) => row.name.toLowerCase().includes('inhibitor'));
if (inhibitorAsset) {
  exportStructure('inhibitor', inhibitorAsset.id, 3.4);
} else {
  console.warn('WARN: no inhibitor asset found in DB');
}

const output = {
  generatedAt: new Date().toISOString(),
  heroes: heroesOut,
  structures: structuresOut,
};

writeFileSync(bindingsOutPath, `${JSON.stringify(output, null, 2)}\n`, 'utf8');
console.log(
  `Exported ${Object.keys(heroesOut).length} hero GLBs & ${Object.keys(structuresOut).length} structures -> ${bindingsOutPath}`,
);

