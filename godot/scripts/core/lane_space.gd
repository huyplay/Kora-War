class_name LaneSpace
extends RefCounted
## Deterministic 3-lane board geometry. Visual transforms never feed combat coordinates.

const LANES: Array[float] = [-4.8, 0.0, 4.8]

const DEFAULT_SPACE: Dictionary = {
	"minX": -14.0,
	"maxX": 14.0,
	"spawnMin": 5.8,
	"spawnMax": 13.5,
	"halfWidth": 1.55,
}


static func is_lane(lane: int) -> bool:
	return lane >= 0 and lane < LANES.size()


static func can_deploy_at(side: int, x: float, space: Dictionary = DEFAULT_SPACE) -> bool:
	if is_nan(x) or is_inf(x):
		return false
	var s_min: float = float(space.get("spawnMin", 5.8))
	var s_max: float = float(space.get("spawnMax", 13.5))
	if side == 0:
		return x >= -s_max and x <= -s_min
	return x >= s_min and x <= s_max


static func nearest_lane(z: float) -> int:
	var best: int = 0
	var best_dist: float = absf(z - LANES[0])
	for i: int in range(1, LANES.size()):
		var d: float = absf(z - LANES[i])
		if d < best_dist:
			best_dist = d
			best = i
	return best


static func advance_along_lane(
	x: float,
	direction: float,
	speed: float,
	dt: float,
	space: Dictionary = DEFAULT_SPACE,
) -> float:
	var min_x: float = float(space.get("minX", -14.0))
	var max_x: float = float(space.get("maxX", 14.0))
	return clampf(x + direction * speed * dt, min_x, max_x)


static func pick_deployment(
	x: float,
	z: float,
	side: int = 0,
	space: Dictionary = DEFAULT_SPACE,
) -> Dictionary:
	var lane: int = nearest_lane(z)
	var half_w: float = float(space.get("halfWidth", 1.55))
	var valid: bool = (
		can_deploy_at(side, x, space)
		and not is_nan(z)
		and not is_inf(z)
		and absf(z - LANES[lane]) < half_w
	)
	return {
		"x": x,
		"z": z,
		"lane": lane,
		"valid": valid,
	}

