class_name Prng
extends RefCounted
## Deterministic 32-bit xorshift PRNG matching TypeScript Battle.random().

var state: int = 1


func _init(seed_val: int = 1) -> void:
	var masked: int = seed_val & 0xFFFFFFFF
	state = masked if masked != 0 else 1


func next_float() -> float:
	var x: int = state & 0xFFFFFFFF
	x = (x ^ ((x << 13) & 0xFFFFFFFF)) & 0xFFFFFFFF
	x = (x ^ (x >> 17)) & 0xFFFFFFFF
	x = (x ^ ((x << 5) & 0xFFFFFFFF)) & 0xFFFFFFFF
	state = x
	return float(x) / 4294967296.0

