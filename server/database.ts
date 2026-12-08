import { DatabaseSync } from 'node:sqlite';
import { randomBytes, randomUUID, scryptSync, timingSafeEqual } from 'node:crypto';
import { mkdirSync, existsSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import {
  defaultContent,
  upgradeContent,
  validateContent,
  assetReferences,
  type ContentConfig,
} from '../src/data/content';
import { gameplayOf } from '../src/data/gameplay';
import { RANKED_SEASON, calculateElo, rankTier } from '../src/data/ranked';
import type { RuleModuleRecord } from '../src/data/rule-modules';
import { composeRuleModules } from '../src/data/rule-modules';
import { RuleModuleStore } from './rule-module-store';

export class GameDatabase {
  readonly db: DatabaseSync;
  readonly ruleModules: RuleModuleStore;
  constructor(
    readonly directory: string,
    password?: string,
  ) {
    mkdirSync(directory, { recursive: true });
    this.db = new DatabaseSync(join(directory, 'kora.sqlite'));
    this.db.exec(`PRAGMA journal_mode=WAL; PRAGMA foreign_keys=ON;
          CREATE TABLE IF NOT EXISTS config(id INTEGER PRIMARY KEY CHECK(id=1), version INTEGER NOT NULL, draft TEXT NOT NULL, published TEXT NOT NULL, revision INTEGER NOT NULL);
          CREATE TABLE IF NOT EXISTS revisions(id INTEGER PRIMARY KEY AUTOINCREMENT, content TEXT NOT NULL, created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
          CREATE TABLE IF NOT EXISTS assets(id TEXT PRIMARY KEY, name TEXT NOT NULL, kind TEXT NOT NULL, path TEXT NOT NULL, bytes INTEGER NOT NULL, sha256 TEXT NOT NULL, metadata TEXT NOT NULL, created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
          CREATE TABLE IF NOT EXISTS admins(id INTEGER PRIMARY KEY CHECK(id=1), salt TEXT NOT NULL, hash TEXT NOT NULL);
          CREATE TABLE IF NOT EXISTS sessions(token TEXT PRIMARY KEY, kind TEXT NOT NULL, subject TEXT NOT NULL, expires INTEGER NOT NULL);
          CREATE TABLE IF NOT EXISTS players(id TEXT PRIMARY KEY, gold INTEGER NOT NULL CHECK(gold>=0), created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
          CREATE TABLE IF NOT EXISTS cards(player TEXT NOT NULL REFERENCES players(id), hero TEXT NOT NULL, level INTEGER NOT NULL DEFAULT 1, copies INTEGER NOT NULL DEFAULT 0 CHECK(copies>=0), PRIMARY KEY(player,hero));
          CREATE TABLE IF NOT EXISTS ledger(id INTEGER PRIMARY KEY AUTOINCREMENT, player TEXT NOT NULL REFERENCES players(id), request TEXT NOT NULL, delta INTEGER NOT NULL, reason TEXT NOT NULL, result TEXT NOT NULL, created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP, UNIQUE(player,request));
          CREATE TABLE IF NOT EXISTS matches(id TEXT PRIMARY KEY, player TEXT NOT NULL REFERENCES players(id), seed INTEGER NOT NULL, deck TEXT NOT NULL, difficulty TEXT NOT NULL, content TEXT NOT NULL, levels TEXT NOT NULL, revision INTEGER NOT NULL, created INTEGER NOT NULL, result TEXT);
          CREATE TABLE IF NOT EXISTS accounts(username TEXT PRIMARY KEY COLLATE NOCASE, player TEXT NOT NULL UNIQUE REFERENCES players(id), salt TEXT NOT NULL, hash TEXT NOT NULL, created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
          CREATE TABLE IF NOT EXISTS ratings(player TEXT PRIMARY KEY REFERENCES players(id), season INTEGER NOT NULL, mmr INTEGER NOT NULL DEFAULT 1000, wins INTEGER NOT NULL DEFAULT 0, losses INTEGER NOT NULL DEFAULT 0, updated TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
          CREATE TABLE IF NOT EXISTS ranked_results(room TEXT PRIMARY KEY, season INTEGER NOT NULL, p0 TEXT NOT NULL, p1 TEXT NOT NULL, winner INTEGER, delta0 INTEGER NOT NULL, delta1 INTEGER NOT NULL, created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
          CREATE TABLE IF NOT EXISTS audit(id INTEGER PRIMARY KEY AUTOINCREMENT, action TEXT NOT NULL, detail TEXT NOT NULL, created TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);`);
    this.db.exec(
      'CREATE TABLE IF NOT EXISTS asset_sync_pending(asset TEXT PRIMARY KEY REFERENCES assets(id), attempts INTEGER NOT NULL DEFAULT 1)',
    );
    if (
      !this.db
        .prepare('PRAGMA table_info(assets)')
        .all()
        .some((column) => column.name === 'archived')
    )
      this.db.exec('ALTER TABLE assets ADD COLUMN archived INTEGER NOT NULL DEFAULT 0');
    const initial = JSON.stringify(defaultContent());
    this.db.prepare('INSERT OR IGNORE INTO config VALUES(1,1,?,?,1)').run(initial, initial);
    this.db.prepare('INSERT OR IGNORE INTO revisions(id,content) VALUES(1,?)').run(initial);
    const existing = this.config();
    if (
      !existing.draft.gameplay ||
      !existing.published.gameplay ||
      existing.draft.gameplay.board.quickSpawnX === undefined ||
      existing.published.gameplay.board.quickSpawnX === undefined ||
      !existing.draft.meta ||
      !existing.published.meta ||
      existing.draft.meta.starterProfile === undefined ||
      existing.published.meta.starterProfile === undefined ||
      existing.draft.meta.chests?.victoryCrowns === undefined ||
      existing.published.meta.chests?.victoryCrowns === undefined ||
      existing.draft.meta.vault === undefined ||
      existing.published.meta.vault === undefined ||
      existing.draft.meta.clan === undefined ||
      existing.published.meta.clan === undefined ||
      existing.draft.meta.news === undefined ||
      existing.published.meta.news === undefined ||
      existing.draft.meta.events?.seasonId === undefined ||
      existing.published.meta.events?.seasonId === undefined ||
      existing.draft.meta.chests?.tierRewards === undefined ||
      existing.published.meta.chests?.tierRewards === undefined ||
      existing.draft.meta.aiOpponentName === undefined ||
      existing.published.meta.aiOpponentName === undefined ||
      existing.draft.meta.leaderboardBots === undefined ||
      existing.published.meta.leaderboardBots === undefined ||
      existing.draft.meta.tutorial === undefined ||
      existing.published.meta.tutorial === undefined ||
      existing.draft.meta.arenaDecks === undefined ||
      existing.published.meta.arenaDecks === undefined ||
      existing.draft.meta.traits === undefined ||
      existing.published.meta.traits === undefined ||
      existing.draft.meta.copy === undefined ||
      existing.published.meta.copy === undefined ||
      existing.draft.meta.campaign?.chapterTitles === undefined ||
      existing.published.meta.campaign?.chapterTitles === undefined ||
      (existing.draft.presentation &&
        (!existing.draft.presentation.environment ||
          !existing.draft.presentation.camera ||
          !existing.draft.presentation.juice ||
          !existing.draft.presentation.campaign ||
          !existing.draft.presentation.spellVfx ||
          !existing.draft.presentation.combatUi ||
          existing.draft.presentation.environment.cliffBasaltColor === undefined ||
          existing.draft.presentation.environment.sanctumGodRayIntensity === undefined ||
          existing.draft.presentation.environment.bastionPortalGlow === undefined ||
          existing.draft.presentation.juice.towerHaloSpeed === undefined ||
          existing.draft.presentation.juice.unitAuraIntensity === undefined ||
          existing.draft.presentation.juice.coreAstrolabeSpeed === undefined ||
          existing.draft.presentation.juice.cardFlipSpeed === undefined ||
          existing.draft.presentation.juice.cardFlipPerspective === undefined ||
          existing.draft.presentation.juice.cardFlipFoilIntensity === undefined ||
          existing.draft.presentation.combatUi.manaBarGlow === undefined ||
          existing.draft.presentation.combatUi.deckGridColumns === undefined ||
          existing.draft.presentation.combatUi.mobileTouchScale === undefined)) ||
      (existing.published.presentation &&
        (!existing.published.presentation.environment ||
          !existing.published.presentation.camera ||
          !existing.published.presentation.juice ||
          !existing.published.presentation.campaign ||
          !existing.published.presentation.spellVfx ||
          !existing.published.presentation.combatUi ||
          existing.published.presentation.environment.cliffBasaltColor === undefined ||
          existing.published.presentation.environment.sanctumGodRayIntensity === undefined ||
          existing.published.presentation.environment.bastionPortalGlow === undefined ||
          existing.published.presentation.juice.towerHaloSpeed === undefined ||
          existing.published.presentation.juice.unitAuraIntensity === undefined ||
          existing.published.presentation.juice.coreAstrolabeSpeed === undefined ||
          existing.published.presentation.juice.cardFlipSpeed === undefined ||
          existing.published.presentation.juice.cardFlipPerspective === undefined ||
          existing.published.presentation.juice.cardFlipFoilIntensity === undefined ||
          existing.published.presentation.combatUi.manaBarGlow === undefined ||
          existing.published.presentation.combatUi.deckGridColumns === undefined ||
          existing.published.presentation.combatUi.mobileTouchScale === undefined)) ||
      (existing.draft.audio && existing.draft.audio.bgmVolume === undefined) ||
      (existing.published.audio && existing.published.audio.bgmVolume === undefined)
    ) {
      this.transaction(() => {
        const draft = upgradeContent(existing.draft),
          published = upgradeContent(existing.published);
        validateContent(draft);
        validateContent(published);
        const revision = Number(
          this.db.prepare('INSERT INTO revisions(content) VALUES(?)').run(JSON.stringify(published))
            .lastInsertRowid,
        );
        this.db
          .prepare('UPDATE config SET draft=?,published=?,version=version+1,revision=? WHERE id=1')
          .run(JSON.stringify(draft), JSON.stringify(published), revision);
        this.audit('gameplay.migrate', { revision, from: existing.revision });
      });
    }
    if (!this.db.prepare('SELECT id FROM admins').get()) {
      const secret = password || randomBytes(18).toString('base64url'),
        salt = randomBytes(16).toString('hex');
      this.db
        .prepare('INSERT INTO admins VALUES(1,?,?)')
        .run(salt, scryptSync(secret, salt, 64).toString('hex'));
      if (!password)
        writeFileSync(
          join(directory, 'admin-setup.txt'),
          `Kora War local administrator\nUsername: admin\nPassword: ${secret}\n`,
          { mode: 0o600 },
        );
    }
    const moduleSeed = this.config();
    this.ruleModules = new RuleModuleStore(this.db);
    try {
      this.ruleModules.initialize(moduleSeed);
    } catch (e) {
      this.db.close();
      throw e;
    }
    for (const h of defaultContent().heroes)
      this.db.prepare('INSERT OR IGNORE INTO cards(player,hero) SELECT id, ? FROM players').run(h.id);
  }
  transaction<T>(fn: () => T): T {
    this.db.exec('BEGIN IMMEDIATE');
    try {
      const value = fn();
      this.db.exec('COMMIT');
      return value;
    } catch (e) {
      this.db.exec('ROLLBACK');
      throw e;
    }
  }
  audit(action: string, detail: unknown) {
    this.db.prepare('INSERT INTO audit(action,detail) VALUES(?,?)').run(action, JSON.stringify(detail));
  }
  login(password: string): boolean {
    const row = this.db.prepare('SELECT salt,hash FROM admins WHERE id=1').get() as {
      salt: string;
      hash: string;
    };
    return timingSafeEqual(scryptSync(password, row.salt, 64), Buffer.from(row.hash, 'hex'));
  }
  session(kind: 'admin' | 'player', subject: string) {
    this.db.prepare('DELETE FROM sessions WHERE expires<?').run(Date.now());
    const token = randomBytes(32).toString('hex');
    this.db
      .prepare('INSERT INTO sessions VALUES(?,?,?,?)')
      .run(token, kind, subject, Date.now() + (kind === 'admin' ? 8 * 3600000 : 90 * 86400000));
    return token;
  }
  subject(token: string, kind: string): string | undefined {
    return (
      this.db
        .prepare('SELECT subject FROM sessions WHERE token=? AND kind=? AND expires>?')
        .get(token, kind, Date.now()) as { subject: string } | undefined
    )?.subject;
  }
  config() {
    const row = this.db.prepare('SELECT * FROM config WHERE id=1').get() as {
      version: number;
      draft: string;
      published: string;
      revision: number;
    };
    return {
      version: row.version,
      revision: row.revision,
      draft: this.ruleModules
        ? this.ruleModules.compose('draft', JSON.parse(row.draft))
        : (JSON.parse(row.draft) as ContentConfig),
      published: this.ruleModules
        ? this.ruleModules.compose('published', JSON.parse(row.published))
        : (JSON.parse(row.published) as ContentConfig),
      ruleModules: this.ruleModules?.status() ?? [],
    };
  }
  saveDraft(content: unknown, version: number) {
    validateContent(content);
    const normalized = upgradeContent(content);
    validateContent(normalized);
    return this.transaction(() => {
      const result = this.db
        .prepare('UPDATE config SET draft=?,version=version+1 WHERE id=1 AND version=?')
        .run(JSON.stringify(normalized), version);
      if (!result.changes) throw new Error('CONFLICT: Bản nháp đã thay đổi. Hãy tải lại trước khi lưu.');
      const modules = this.ruleModules.write('draft', normalized);
      this.audit('draft.save', { version: version + 1, modules });
      return this.config();
    });
  }
  saveRuleModule(record: RuleModuleRecord, version: number) {
    return this.saveDraft(this.ruleModules.replace(this.config().draft, record), version);
  }
  restoreRevision(revision: number, version: number) {
    const row = this.db.prepare('SELECT content FROM revisions WHERE id=?').get(revision);
    if (!row) throw new Error('Không tìm thấy phiên bản.');
    const modules = this.ruleModules.revision(revision);
    const content = JSON.parse(row.content as string) as ContentConfig;
    return this.saveDraft(
      modules.length
        ? composeRuleModules(content, this.ruleModules.historicalModules(content, modules))
        : content,
      version,
    );
  }
  publish(version: number) {
    return this.transaction(() => {
      const current = this.config();
      if (current.version !== version) throw new Error('CONFLICT: Bản nháp đã thay đổi.');
      validateContent(current.draft);
      for (const id of assetReferences(current.draft))
        if (
          !this.asset(id) ||
          this.asset(id)!.archived ||
          !existsSync(join(this.directory, this.asset(id)!.path as string))
        )
          throw new Error(`Asset chưa tồn tại hoặc đã ẩn: ${id}`);
      for (const binding of Object.values(current.draft.models)) {
        const model = this.asset(binding.assetId)!;
        if (model.kind !== 'model') throw new Error('Nhân vật phải gán GLB.');
        const clips = new Set(
          JSON.parse(this.asset(binding.animationAssetId || binding.assetId)!.metadata as string).clips || [],
        );
        for (const name of Object.values(binding.clips))
          if (!clips.has(name)) throw new Error(`Animation không tồn tại: ${name}`);
      }
      for (const reaction of current.draft.communication?.reactions ?? [])
        if (reaction.imageAssetId && this.asset(reaction.imageAssetId)?.kind !== 'image')
          throw new Error('Emoji phải gán image asset.');
      for (const p of current.draft.map.props)
        if (this.asset(p.assetId)?.kind !== 'model') throw new Error('Map prop phải là GLB.');
      for (const id of [current.draft.map.towerAssetId, current.draft.map.coreAssetId])
        if (id && this.asset(id)?.kind !== 'model') throw new Error('Trụ/lõi phải là model GLB.');
      if (current.draft.vfx.spriteAssetId && this.asset(current.draft.vfx.spriteAssetId)?.kind !== 'image')
        throw new Error('Sprite VFX phải là ảnh.');
      for (const binding of Object.values({
        ...current.draft.vfx.eventSprites,
        ...current.draft.vfx.spellSprites,
      })) {
        const sprite = this.asset(binding.assetId);
        if (sprite?.kind !== 'image') throw new Error('Sprite VFX event phải là ảnh.');
        const dimensions = JSON.parse(sprite.metadata as string);
        if (
          !dimensions.width ||
          !dimensions.height ||
          dimensions.width % binding.columns ||
          dimensions.height % binding.rows
        )
          throw new Error('Sprite sheet không chia hết cho số cột/hàng.');
      }
      for (const binding of Object.values(current.draft.map.textures || {}))
        for (const id of [binding.assetId, binding.normalAssetId, binding.roughnessAssetId].filter(
          (id): id is string => !!id,
        ))
          if (this.asset(id)?.kind !== 'image') throw new Error('Texture map phải là ảnh.');
      for (const binding of [
        ...Object.values(current.draft.audio?.cues || {}),
        ...Object.values(current.draft.audio?.heroes || {}).flatMap((b) => Object.values(b)),
      ])
        if (this.asset(binding.assetId)?.kind !== 'audio')
          throw new Error('Sound binding phải là file audio.');
      const json = JSON.stringify(current.draft),
        revision = Number(
          this.db.prepare('INSERT INTO revisions(content) VALUES(?)').run(json).lastInsertRowid,
        );
      this.db
        .prepare('UPDATE config SET published=?,revision=?,version=version+1 WHERE id=1')
        .run(json, revision);
      const modules = this.ruleModules.write('published', current.draft);
      this.ruleModules.snapshot(revision);
      this.audit('config.publish', { revision, modules });
      return this.config();
    });
  }
  asset(id: string) {
    return this.db.prepare('SELECT * FROM assets WHERE id=?').get(id);
  }
  assets(includeArchived = false) {
    return (
      this.db
        .prepare('SELECT * FROM assets WHERE archived=0 OR ?=1 ORDER BY created DESC')
        .all(includeArchived ? 1 : 0) as {
        id: string;
        name: string;
        kind: string;
        path: string;
        bytes: number;
        sha256: string;
        metadata: string;
        created: string;
        archived: number;
      }[]
    ).map((a) => ({ ...a, metadata: JSON.parse(a.metadata as string), url: `/api/assets/${a.id}` }));
  }
  archiveAsset(id: string, archived: boolean) {
    const c = this.config();
    if (!this.asset(id)) throw new Error('Asset không tồn tại.');
    if (archived && [...assetReferences(c.draft), ...assetReferences(c.published)].includes(id))
      throw new Error('Asset đang dùng trong bản nháp hoặc game; gỡ binding trước khi ẩn.');
    this.db.prepare('UPDATE assets SET archived=? WHERE id=?').run(archived ? 1 : 0, id);
    this.audit('asset.archive', { id, archived });
  }
  player() {
    return this.transaction(() => {
      const id = randomUUID();
      this.db
        .prepare('INSERT INTO players(id,gold) VALUES(?,?)')
        .run(id, gameplayOf(this.config().published).collection.initialGold);
      for (const h of defaultContent().heroes)
        this.db.prepare('INSERT INTO cards(player,hero) VALUES(?,?)').run(id, h.id);
      return id;
    });
  }
  wallet(player: string) {
    return {
      player,
      gold: (this.db.prepare('SELECT gold FROM players WHERE id=?').get(player) as { gold: number }).gold,
      cards: this.db.prepare('SELECT hero,level,copies FROM cards WHERE player=? ORDER BY hero').all(player),
      ledger: this.db
        .prepare('SELECT delta,reason,created FROM ledger WHERE player=? ORDER BY id DESC LIMIT 30')
        .all(player),
    };
  }
  trade(
    player: string,
    request: string,
    fn: () => { delta: number; reason: string; [key: string]: unknown },
  ) {
    return this.transaction(() => {
      const previous = this.db
        .prepare('SELECT result FROM ledger WHERE player=? AND request=?')
        .get(player, request) as { result: string } | undefined;
      if (previous) return JSON.parse(previous.result);
      const result = fn();
      const changed = this.db
        .prepare('UPDATE players SET gold=gold+? WHERE id=? AND gold+?>=0')
        .run(result.delta, player, result.delta);
      if (!changed.changes) throw new Error('Không đủ vàng.');
      this.db
        .prepare('INSERT INTO ledger(player,request,delta,reason,result) VALUES(?,?,?,?,?)')
        .run(player, request, result.delta, result.reason, JSON.stringify(result));
      return result;
    });
  }
  registerAccount(username: string, password: string, existingPlayer?: string) {
    if (typeof username !== 'string' || !/^[A-Za-z0-9_]{3,20}$/.test(username))
      throw new Error('Tên tài khoản cần 3–20 ký tự chữ, số hoặc _.');
    if (typeof password !== 'string' || password.length < 8 || password.length > 200)
      throw new Error('Mật khẩu cần tối thiểu 8 ký tự.');
    const created = this.transaction(() => {
      if (this.db.prepare('SELECT username FROM accounts WHERE username=?').get(username))
        throw new Error('Tên tài khoản đã tồn tại.');
      let playerId = existingPlayer;
      const validExisting =
        !!playerId &&
        !!this.db.prepare('SELECT id FROM players WHERE id=?').get(playerId) &&
        !this.db.prepare('SELECT username FROM accounts WHERE player=?').get(playerId);
      if (!validExisting) {
        playerId = randomUUID();
        this.db
          .prepare('INSERT INTO players(id,gold) VALUES(?,?)')
          .run(playerId, gameplayOf(this.config().published).collection.initialGold);
        for (const h of defaultContent().heroes)
          this.db.prepare('INSERT INTO cards(player,hero) VALUES(?,?)').run(playerId, h.id);
      }
      const salt = randomBytes(16).toString('hex');
      const hash = scryptSync(password, salt, 64).toString('hex');
      this.db
        .prepare('INSERT INTO accounts(username,player,salt,hash) VALUES(?,?,?,?)')
        .run(username, playerId!, salt, hash);
      this.db
        .prepare('INSERT OR IGNORE INTO ratings(player,season,mmr) VALUES(?,?,1000)')
        .run(playerId!, RANKED_SEASON);
      return { username, player: playerId! };
    });
    return { ...created, token: this.session('player', created.player) };
  }
  loginAccount(username: string, password: string) {
    if (typeof username !== 'string' || typeof password !== 'string' || password.length > 200)
      throw new Error('Sai tên đăng nhập hoặc mật khẩu.');
    const row = this.db
      .prepare('SELECT username,player,salt,hash FROM accounts WHERE username=?')
      .get(username) as { username: string; player: string; salt: string; hash: string } | undefined;
    if (!row || !timingSafeEqual(scryptSync(password, row.salt, 64), Buffer.from(row.hash, 'hex')))
      throw new Error('Sai tên đăng nhập hoặc mật khẩu.');
    this.db
      .prepare('INSERT OR IGNORE INTO ratings(player,season,mmr) VALUES(?,?,1000)')
      .run(row.player, RANKED_SEASON);
    return { username: row.username, player: row.player, token: this.session('player', row.player) };
  }
  accountOf(player: string) {
    return (
      (this.db.prepare('SELECT username FROM accounts WHERE player=?').get(player) as
        | { username: string }
        | undefined) ?? null
    );
  }
  ratingOf(player: string) {
    const row = this.db
      .prepare(
        'SELECT r.player, a.username, r.season, r.mmr, r.wins, r.losses FROM ratings r LEFT JOIN accounts a ON a.player=r.player WHERE r.player=?',
      )
      .get(player) as
      | { player: string; username: string | null; season: number; mmr: number; wins: number; losses: number }
      | undefined;
    if (row) return { ...row, tier: rankTier(row.mmr) };
    const acc = this.accountOf(player);
    return {
      player,
      username: acc?.username ?? null,
      season: RANKED_SEASON,
      mmr: 1000,
      wins: 0,
      losses: 0,
      tier: rankTier(1000),
    };
  }
  recordRanked(room: string, p0: string, p1: string, winner: 0 | 1 | null) {
    return this.transaction(() => {
      const existing = this.db
        .prepare('SELECT room,season,p0,p1,winner,delta0,delta1 FROM ranked_results WHERE room=?')
        .get(room) as
        | {
            room: string;
            season: number;
            p0: string;
            p1: string;
            winner: number | null;
            delta0: number;
            delta1: number;
          }
        | undefined;
      if (existing) return existing;
      for (const p of [p0, p1])
        this.db.prepare('INSERT OR IGNORE INTO ratings(player,season,mmr) VALUES(?,?,1000)').run(p, RANKED_SEASON);
      const r0 = this.db
        .prepare('SELECT mmr,wins,losses FROM ratings WHERE player=?')
        .get(p0) as { mmr: number; wins: number; losses: number };
      const r1 = this.db
        .prepare('SELECT mmr,wins,losses FROM ratings WHERE player=?')
        .get(p1) as { mmr: number; wins: number; losses: number };
      const elo = calculateElo(r0.mmr, r1.mmr, r0.wins + r0.losses, r1.wins + r1.losses, winner);
      this.db
        .prepare(
          'UPDATE ratings SET mmr=?,wins=wins+?,losses=losses+?,updated=CURRENT_TIMESTAMP WHERE player=?',
        )
        .run(elo.next0, winner === 0 ? 1 : 0, winner === 1 ? 1 : 0, p0);
      this.db
        .prepare(
          'UPDATE ratings SET mmr=?,wins=wins+?,losses=losses+?,updated=CURRENT_TIMESTAMP WHERE player=?',
        )
        .run(elo.next1, winner === 1 ? 1 : 0, winner === 0 ? 1 : 0, p1);
      this.db
        .prepare('INSERT INTO ranked_results(room,season,p0,p1,winner,delta0,delta1) VALUES(?,?,?,?,?,?,?)')
        .run(room, RANKED_SEASON, p0, p1, winner, elo.delta0, elo.delta1);
      return {
        room,
        season: RANKED_SEASON,
        p0,
        p1,
        winner,
        delta0: elo.delta0,
        delta1: elo.delta1,
        next0: elo.next0,
        next1: elo.next1,
      };
    });
  }
  leaderboard(limit = 50) {
    const rows = this.db
      .prepare(
        'SELECT a.username, r.mmr, r.wins, r.losses, r.season FROM ratings r JOIN accounts a ON a.player=r.player WHERE r.season=? ORDER BY r.mmr DESC, r.wins DESC, a.username ASC LIMIT ?',
      )
      .all(RANKED_SEASON, limit) as {
      username: string;
      mmr: number;
      wins: number;
      losses: number;
      season: number;
    }[];
    return rows.map((row, index) => ({ rank: index + 1, ...row, tier: rankTier(row.mmr) }));
  }
  close() {
    this.db.close();
  }
}
