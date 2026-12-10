class_name TestPacing
extends RefCounted
## Verifies Arena v2 pacing phases, global cooldowns, spell overrides, structure damage, and legacy fallback.


static func _make_arena(content: Dictionary) -> BattleSim:
	var decks: Dictionary = content.get("decks", {}) as Dictionary
	var sim: BattleSim = BattleFactory.arena_battle(
		decks.get("defaultArena", []) as Array,
		content,
		101,
		decks.get("enemyArena", []) as Array,
		"normal"
	)
	sim.ai_enabled = false
	sim.mulligan(0, [])
	sim.mulligan(1, [])
	sim.start()
	return sim


static func run(t: TestContext) -> bool:
	var content: Dictionary = TestContext.load_content()
	var sim: BattleSim = _make_arena(content)

	# 1. Mana regen per phase (30s -> 0.7/s, 90s -> 1.05/s, 150s -> 2.1/s)
	t.assert_eq(str(PacingSystem.current_phase(sim.gameplay, 30.0).get("id", "")), "opening", "pacing: 30s is opening")
	t.assert_eq(str(PacingSystem.current_phase(sim.gameplay, 90.0).get("id", "")), "clash", "pacing: 90s is clash")
	t.assert_eq(str(PacingSystem.current_phase(sim.gameplay, 150.0).get("id", "")), "double", "pacing: 150s is double")

	sim.tick = 600
	sim.time = 600.0 * sim.step_dt
	sim.mana[0] = 0.0
	for _i: int in range(20):
		sim.step()
	t.assert_near(sim.mana[0], 0.7, 0.0001, "pacing: 30s mana regen = 0.7/s")

	sim.tick = 1800
	sim.time = 1800.0 * sim.step_dt
	sim.mana[0] = 0.0
	for _i: int in range(20):
		sim.step()
	t.assert_near(sim.mana[0], 1.05, 0.0001, "pacing: 90s mana regen = 1.05/s")

	sim.tick = 3000
	sim.time = 3000.0 * sim.step_dt
	sim.mana[0] = 0.0
	for _i: int in range(20):
		sim.step()
	t.assert_near(sim.mana[0], 2.1, 0.0001, "pacing: 150s mana regen = 2.1/s")

	# 2. Hero global cooldown per phase (2.6s / 2.0s / 1.4s)
	var sim_cd: BattleSim = _make_arena(content)
	sim_cd.cycling = false

	sim_cd.tick = 600
	sim_cd.time = 30.0
	sim_cd.mana[0] = 10.0
	t.assert_eq(sim_cd.play(0, "solan", 1, -10.0), "", "pacing: deploy solan at 30s")
	t.assert_near(float(sim_cd.cooldowns[0]["solan"]), 32.6, 0.0001, "pacing: 30s cardCooldown = 2.6s")

	sim_cd.tick = 1800
	sim_cd.time = 90.0
	sim_cd.mana[0] = 10.0
	t.assert_eq(sim_cd.play(0, "lyra", 1, -10.0), "", "pacing: deploy lyra at 90s")
	t.assert_near(float(sim_cd.cooldowns[0]["lyra"]), 92.0, 0.0001, "pacing: 90s cardCooldown = 2.0s")

	sim_cd.tick = 3000
	sim_cd.time = 150.0
	sim_cd.mana[0] = 10.0
	t.assert_eq(sim_cd.play(0, "ezran", 1, -10.0), "", "pacing: deploy ezran at 150s")
	t.assert_near(float(sim_cd.cooldowns[0]["ezran"]), 151.4, 0.0001, "pacing: 150s cardCooldown = 1.4s")

	# 3. Arena spells have rebalanced overrides while cycle-v1 retains original spells
	var decks: Dictionary = content.get("decks", {}) as Dictionary
	var cycle_sim: BattleSim = BattleFactory.cycle_battle(
		decks.get("defaultCard", []) as Array,
		content,
		1,
		decks.get("enemyCard", []) as Array,
		"normal"
	)
	var arena_wind: Dictionary = (sim.gameplay["spells"] as Dictionary)["wind"] as Dictionary
	var cycle_wind: Dictionary = (cycle_sim.gameplay["spells"] as Dictionary)["wind"] as Dictionary
	t.assert_near(float(((arena_wind["effects"] as Array)[0] as Dictionary)["amount"]), 60.0, 0.001, "pacing: arena wind dmg = 60")
	t.assert_near(float(((cycle_wind["effects"] as Array)[0] as Dictionary)["amount"]), 20.0, 0.001, "pacing: cycle wind dmg = 20")

	var gd_script: GDScript = load("res://scripts/autoload/game_data.gd") as GDScript
	var gd_inst: Node = gd_script.new() as Node
	gd_inst.set("content", content)
	var ui_wind: Dictionary = gd_inst.call("arena_spell", "wind") as Dictionary
	t.assert_near(float(((ui_wind["effects"] as Array)[0] as Dictionary)["amount"]), 60.0, 0.001, "pacing: GameData.arena_spell('wind') dmg = 60")
	gd_inst.free()

	# 4. Lightning on enemy tower deals 330 * 0.35 = 115.5
	var sim_str: BattleSim = _make_arena(content)
	sim_str.cycling = false
	sim_str.spell_decks[0] = ["lightning", "heal"]
	var enemy_tower: Dictionary = {}
	for tw: Dictionary in sim_str.towers:
		if int(tw.get("side", -1)) == 1 and int(tw.get("lane", -1)) == 1:
			enemy_tower = tw
			break
	var start_tower_hp: float = float(enemy_tower["hp"])
	sim_str.mana[0] = 10.0
	t.assert_eq(sim_str.cast(0, "lightning", 1, float(enemy_tower["x"])), "", "pacing: cast lightning on tower")
	for _i: int in range(13):
		sim_str.step()
	t.assert_near(start_tower_hp - float(enemy_tower["hp"]), 115.5, 0.001, "pacing: lightning tower dmg = 115.5")

	# Non-damage spell (heal) does not hit structures
	sim_str.mana[0] = 10.0
	t.assert_eq(sim_str.cast(0, "heal", 1, float(enemy_tower["x"])), "", "pacing: cast heal on tower")
	for _i: int in range(10):
		sim_str.step()
	t.assert_near(start_tower_hp - float(enemy_tower["hp"]), 115.5, 0.001, "pacing: heal does not damage tower")

	# 5 & 6. Heal (60 + 0.30 * maxHp) and Shield (60 + 0.25 * maxHp, cap min(cap, 0.5 * maxHp)) on 3* unit
	var sim_hs: BattleSim = _make_arena(content)
	sim_hs.cycling = false
	for _i: int in range(9):
		sim_hs.mana[0] = 10.0
		sim_hs.cooldowns[0].clear()
		t.assert_eq(sim_hs.play(0, "solan", 1, -10.0), "", "pacing: deploy solan copy for 3*")
	var solan3: Dictionary = sim_hs.units[0]
	t.assert_eq(int(solan3.get("star", 1)), 3, "pacing: solan reached 3*")
	solan3["speed"] = 0.0
	solan3["shield"] = 0.0
	solan3["hp"] = 100.0
	var max_hp: float = float(solan3["maxHp"])

	sim_hs.mana[0] = 10.0
	t.assert_eq(sim_hs.cast(0, "heal", 1, float(solan3["x"])), "", "pacing: cast heal on 3* solan")
	for _i: int in range(6):
		sim_hs.step()
	t.assert_near(float(solan3["hp"]), 100.0 + 60.0 + 0.30 * max_hp, 0.01, "pacing: 3* heal = 60 + 30% maxHp")

	sim_hs.mana[0] = 10.0
	t.assert_eq(sim_hs.cast(0, "shield", 1, float(solan3["x"])), "", "pacing: cast shield #1 on 3* solan")
	for _i: int in range(5):
		sim_hs.step()
	t.assert_near(float(solan3["shield"]), 60.0 + 0.25 * max_hp, 0.01, "pacing: 3* shield = 60 + 25% maxHp")

	sim_hs.mana[0] = 10.0
	sim_hs.cooldowns[0].clear()
	t.assert_eq(sim_hs.cast(0, "shield", 1, float(solan3["x"])), "", "pacing: cast shield #2 hits 50% cap")
	for _i: int in range(5):
		sim_hs.step()
	t.assert_near(float(solan3["shield"]), 0.5 * max_hp, 0.01, "pacing: 3* shield caps at 50% maxHp")

	# 7. Old content config without arena.pacing / spells / spellStructureMultiplier matches legacy behavior
	var legacy_content: Dictionary = content.duplicate(true)
	var leg_arena: Dictionary = (legacy_content["gameplay"] as Dictionary)["arena"] as Dictionary
	leg_arena.erase("pacing")
	leg_arena.erase("spells")
	leg_arena.erase("spellStructureMultiplier")
	var sim_leg: BattleSim = _make_arena(legacy_content)
	sim_leg.cycling = false
	sim_leg.spell_decks[0] = ["lightning"]
	t.assert_eq(PacingSystem.current_phase(sim_leg.gameplay, 30.0).is_empty(), true, "pacing: legacy config returns empty phase")

	sim_leg.mana[0] = 0.0
	for _i: int in range(20):
		sim_leg.step()
	t.assert_near(sim_leg.mana[0], float(sim_leg.rules["manaPerSecond"]), 0.0001, "pacing: legacy mana regen = 1.05/s")

	sim_leg.mana[0] = 10.0
	t.assert_eq(sim_leg.play(0, "solan", 1, -10.0), "", "pacing: legacy deploy solan")
	t.assert_near(float(sim_leg.cooldowns[0]["solan"]), sim_leg.time + float(sim_leg.rules["cardCooldown"]), 0.0001, "pacing: legacy cooldown = 1.8s")

	var leg_wind: Dictionary = (sim_leg.gameplay["spells"] as Dictionary)["wind"] as Dictionary
	t.assert_near(float(((leg_wind["effects"] as Array)[0] as Dictionary)["amount"]), 20.0, 0.001, "pacing: legacy wind dmg = 20")

	var leg_tower: Dictionary = {}
	for tw: Dictionary in sim_leg.towers:
		if int(tw.get("side", -1)) == 1 and int(tw.get("lane", -1)) == 1:
			leg_tower = tw
			break
	var leg_tower_hp: float = float(leg_tower["hp"])
	sim_leg.mana[0] = 10.0
	t.assert_eq(sim_leg.cast(0, "lightning", 1, float(leg_tower["x"])), "", "pacing: legacy lightning cast")
	for _i: int in range(15):
		sim_leg.step()
	t.assert_near(float(leg_tower["hp"]), leg_tower_hp, 0.001, "pacing: legacy lightning does not damage tower")

	return true
