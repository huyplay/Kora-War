class_name StructureView
extends Node3D
## 3D Tower/Core visual with wide HpBar3D and collapse sequence on destruction.

var model: HeroModel
var hp_bar: HpBar3D
var vfx: VfxPool = null
var _collapsed: bool = false
var _side: int = 0
var _height: float = 4.2


func setup(struct_key: String, p_side: int, target_height: float, p_vfx: VfxPool) -> void:
	_side = p_side
	_height = target_height
	vfx = p_vfx

	model = HeroModel.new()
	model.name = "Model"
	add_child(model)
	model.setup_structure(struct_key, p_side, target_height)

	hp_bar = HpBar3D.new()
	hp_bar.name = "HpBar"
	var bar_y: float = (target_height - 0.35) if struct_key == "core" else (target_height + 0.45)
	hp_bar.position = Vector3(0.0, bar_y, 0.0)
	add_child(hp_bar)
	hp_bar.setup(2.2, 0.22, p_side, 0)


func update_hp(hp: float, max_hp: float) -> void:
	if hp_bar != null:
		hp_bar.set_values(hp, max_hp, 0.0)
	if hp <= 0.0 and not _collapsed:
		_collapsed = true
		if hp_bar != null:
			hp_bar.visible = false
		if vfx != null:
			vfx.big_burst(global_position)
		if model != null:
			var tw: Tween = create_tween().set_parallel(true)
			tw.tween_property(model, "position:y", -1.2, 0.6).set_ease(Tween.EASE_IN)
			tw.tween_property(model, "scale:y", 0.35, 0.6).set_ease(Tween.EASE_OUT)

