extends RefCounted

static func step(progress: float, seconds: float, delta: float, rarity: int, fast: bool) -> Vector2:
	var p := progress
	var d := delta
	if not is_finite(p):
		p = 0.0
	p = clampf(p, 0.0, 1.0)
	if not is_finite(d) or d < 0.0:
		d = 0.0
	var s := seconds
	if p >= 1.0 or s <= 0.0 or is_nan(s):
		return Vector2(1.0, d)
	var dur := s
	if fast:
		dur *= 0.25 if rarity <= 1 else 0.5
	if dur <= 0.0:
		return Vector2(1.0, d)
	var raw := p + d / dur
	if raw >= 1.0:
		return Vector2(1.0, maxf((raw - 1.0) * dur, 0.0))
	return Vector2(raw, 0.0)
