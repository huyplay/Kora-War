class_name StableSort
extends RefCounted
## Deterministic stable merge sort matching JavaScript Array.prototype.sort stability.


static func sort_cmp(items: Array, cmp: Callable) -> Array:
	var n: int = items.size()
	if n <= 1:
		return items.duplicate()
	var mid: int = n / 2
	var left: Array = sort_cmp(items.slice(0, mid), cmp)
	var right: Array = sort_cmp(items.slice(mid, n), cmp)
	var out: Array = []
	out.resize(n)
	var i: int = 0
	var j: int = 0
	var k: int = 0
	var nl: int = left.size()
	var nr: int = right.size()
	while i < nl and j < nr:
		if float(cmp.call(left[i], right[j])) <= 0.0:
			out[k] = left[i]
			i += 1
		else:
			out[k] = right[j]
			j += 1
		k += 1
	while i < nl:
		out[k] = left[i]
		i += 1
		k += 1
	while j < nr:
		out[k] = right[j]
		j += 1
		k += 1
	return out

