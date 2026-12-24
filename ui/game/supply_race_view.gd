extends RefCounted

static func label(r: RunState,id: int,detail := false) -> String:
	if r == null or r.race.is_empty() or r.hunters == null:
		return ""
	var s := r.race
	var item := Names.of(r.items.get_def(StringName(s.item)))
	var here := SupplyRace.location(s)
	if s.owner == "carrier" and here == id:
		return UiText.pick({"zh":"携货猎手 · %s","en":"Carrier · %s"}) % item + (UiText.pick({"zh":" · 离图前击败可夺回","en":" · Defeat before exit to recover"}) if detail else "")
	if s.owner != "ground":
		return ""
	if id == s.target:
		var left := SupplyRace.remaining(s,r.hunters.step_count())
		var tag := UiText.pick({"zh":"物资 · %s","en":"Supply · %s"}) % item
		if left >= 0:
			tag += UiText.pick({"zh":" · 剩 %d 步","en":" · %d steps left"}) % left
		if detail:
			tag += UiText.pick({"zh":"\n结清此处后取物。每过 4 步猎手前进一格，到点后再过 4 步取货。同刻你先取，也可绕行。","en":"\nResolve this stop for loot. Every 4 steps the hunter moves one stop; on arrival it takes 4 more steps to collect. You win ties. Optional."})
		return tag
	if id == here and s.phase == "approach":
		return UiText.pick({"zh":"争物猎手","en":"Rival"})
	return ""


static func arrows(view: Control, r: RunState, positions: Dictionary) -> void:
	if r == null or r.race.is_empty() or r.hunters == null:
		return
	var s := r.race
	if SupplyRace.location(s)<0 or s.owner not in ["ground","carrier"]:
		return
	var path: Array = s.route if s.phase == "approach" else s.escape
	for i in range(s.pos+1,path.size()):
		if not positions.has(path[i-1]) or not positions.has(path[i]):
			continue
		var a: Vector2 = positions[path[i-1]]
		var b: Vector2 = positions[path[i]]
		var tip := a.lerp(b,0.55)
		var back := b.direction_to(a)*11
		view.draw_polyline(PackedVector2Array([tip+back.rotated(0.55),tip,tip+back.rotated(-0.55)]),Color("bb5327"),3,true)
