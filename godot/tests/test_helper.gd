class_name TestContext
extends RefCounted
## Simple assertion counter for headless Godot SceneTree tests.

var passed: int = 0
var failed: int = 0


static func load_content() -> Dictionary:
	var raw: String = FileAccess.get_file_as_string("res://data/content.json")
	var parsed: Variant = JSON.parse_string(raw)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected true" % label)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, str(expected), str(actual)])


func assert_near(actual: float, expected: float, eps: float, label: String) -> void:
	if absf(actual - expected) <= eps:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %.6f +/- %.6f, got %.6f" % [label, expected, eps, actual])

