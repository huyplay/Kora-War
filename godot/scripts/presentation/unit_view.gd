class_name UnitView
extends Node3D
## Visual representation of one live simulation Unit with interpolation, animations,
## Castle Crush circular medallion HP bar, melee 3D blade slash trigger, and live Shield Dome.

var unit_id: int = 0
var hero_id: String = ""
var side: int = 0
var star: int = 1
var unit_range: float = 1.5
var model: HeroModel
var hp_bar: HpBar3D
var vfx: VfxPool = null

var _shield_dome: MeshInstance3D = null
var _last_attack_at: float = -10.0
var _last_skill_at: float = -10.0
var _last_hp: float = -1.0
var _dying: bool = false


func bind(unit: Dictionary, p_vfx: VfxPool = null) -> void:
	unit_id = int(unit.get("id", 0))
	hero_id = str(unit.get("heroId", ""))
	side = int(unit.get("side", 0))
	star = int(unit.get("star", 1))
	unit_range = float(unit.get("range", 1.5))
	vfx = p_vfx
	_last_attack_at = float(unit.get("attackAt", -10.0))
	_last_skill_at = float(unit.get("skillAt", -10.0))
	_last_hp = float(unit.get("hp", 100.0))

	model = HeroModel.new()
	model.name = "Model"
	add_child(model)
	model.setup(hero_id, side, star)

	hp_bar = HpBar3D.new()
	hp_bar.name = "HpBar"
	hp_bar.position = Vector3(0.0, model.resolved_height + 0.35, 0.0)
	add_child(hp_bar)
	hp_bar.setup(1.05, 0.13, side, star)
	hp_bar.set_values(
		float(unit.get("hp", 100.0)),
		float(unit.get("maxHp", 100.0)),
		float(unit.get("shield", 0.0)),
	)

	if vfx != null:
		_shield_dome = vfx.make_unit_shield_dome(0.75, Color("#38BDF8") if side == 0 else Color("#FDE047"))
		_shield_dome.position = Vector3(0.0, model.resolved_height * 0.5, 0.0)
		_shield_dome.visible = float(unit.get("shield", 0.0)) > 1.0
		add_child(_shield_dome)

	var ux: float = float(unit.get("x", 0.0))
	var ulane: int = int(unit.get("lane", 1))
	position = Vector3(ux, 0.0, LaneSpace.LANES[ulane] + z_jitter(unit_id))

	scale = Vector3.ONE * 0.2
	var tw: Tween = create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	model.play_state("spawn")


static func z_jitter(id_val: int) -> float:
	return float(((id_val * 37) % 7) - 3) * 0.18


func sync(unit: Dictionary, alpha: float, lanes: Array[float]) -> void:
	if _dying:
		return
	var prev_x: float = float(unit.get("previousX", unit.get("x", 0.0)))
	var cur_x: float = float(unit.get("x", 0.0))
	var lane_idx: int = clampi(int(unit.get("lane", 1)), 0, lanes.size() - 1)
	position = Vector3(lerpf(prev_x, cur_x, clampf(alpha, 0.0, 1.0)), 0.0, lanes[lane_idx] + z_jitter(unit_id))

	var new_star: int = int(unit.get("star", 1))
	if new_star != star:
		star = new_star
		model.setup(hero_id, side, star)
		hp_bar.position.y = model.resolved_height + 0.35
		hp_bar.set_stars(star)

	var cur_hp: float = float(unit.get("hp", 0.0))
	var cur_sh: float = float(unit.get("shield", 0.0))
	hp_bar.set_values(cur_hp, float(unit.get("maxHp", 100.0)), cur_sh)
	if _shield_dome != null:
		_shield_dome.visible = cur_sh > 1.0

	if _last_hp > 0.0 and cur_hp < _last_hp - 0.5:
		# Subtle scale recoil on hit
		scale = Vector3(1.08, 0.92, 1.08)
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.10)
	_last_hp = cur_hp

	var atk_at: float = float(unit.get("attackAt", -10.0))
	var sk_at: float = float(unit.get("skillAt", -10.0))
	if sk_at > _last_skill_at:
		_last_skill_at = sk_at
		model.play_state("cast")
	elif atk_at > _last_attack_at:
		_last_attack_at = atk_at
		model.play_state("attack")
		# Trigger 3D crescent blade slash for melee heroes!
		if vfx != null and unit_range <= 2.05:
			var dir_s: float = 1.0 if side == 0 else -1.0
			var o_col: Color = VfxPool.origin_color_for_hero(hero_id)
			vfx.melee_slash(position, dir_s, o_col, 0.95 + float(star - 1) * 0.18)
	else:
		var st: String = str(unit.get("state", "move"))
		if st == "move":
			model.play_state("move")
		elif st == "stunned":
			model.play_state("stunned")
		else:
			model.play_state("idle")


func die() -> void:
	if _dying:
		return
	_dying = true
	if hp_bar != null:
		hp_bar.visible = false
	if _shield_dome != null:
		_shield_dome.visible = false
	if model != null:
		model.play_state("death")
	var tw: Tween = create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(self, "position:y", -0.6, 0.35).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(self, "scale", Vector3(0.4, 0.4, 0.4), 0.35)
	tw.tween_callback(queue_free)
