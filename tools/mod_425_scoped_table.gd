## MOD-425：按件修饰逐步对照表（[Mod425ScopedCheck]）。几组通用修饰（空、只限有规则、挑 2 / 全选 / 超额、连续两条、基础值缩放带例外）
## 在同一块武器棋盘上逐条重编译：候选、自己挑的、真正变了的件、各项检查；再扫 200 个种子的「挑 2 把」和倒序棋盘，看挑的和自己算的是否一致。
## 只编译，不打仗；不改编译器。
##
##     godot --headless --path . --script res://tools/mod_425_scoped_table.gd -- [--out=路径.md]
extends CliTool

const WEAPONS: Array[StringName] = [&"knife", &"shortsword", &"longsword", &"cleaver", &"scimitar", &"ration"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var db := ItemDatabase.new()
	db.load_dir()
	var board := LootPacker.board_of(WEAPONS, Vector2i(8, 6), db)
	var names := {}
	for inst in board.items():
		names[(inst as ItemInstance).uid] = String((inst as ItemInstance).def.id)
	var lines: Array[String] = ["## MOD-425 按件修饰：候选 → 挑选 → 实际挂载", "", "棋盘（uid → 道具）：%s" % JSON.stringify(names), "",
		"| 样例 | 第几条 | 候选 | 只按开局规则的候选 | 自己挑的 | 实际变了的 | 挑选 | 基础值 | 修饰 | 规则条数 | 来源 | 只听自己 | 未选件不变 | 再编译无残留 | 原件未改 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for cs in _cases():
		var inp := CompileInput.new()
		inp.seed = int(cs[1])
		for s in cs[2]:
			inp.scoped.append(s)
		var w := Mod425ScopedCheck.walk(board, inp)
		for st in w["steps"]:
			lines.append("| %s | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [cs[0], st["index"], _ids(st["candidates"]),
				_ids(st["active_start"]), _ids(st["expected"]), _ids(st["actual"]), _y(st["ok_pick"]), _y(st["base_ok"]), _y(st["mods_ok"]), _y(st["rules_ok"]),
				_y(st["origin_ok"]), _y(st["bound_ok"]), _y(st["others_same"]), _y(w["residue_ok"]), _y(w["originals_ok"])])
	var bad := 0
	var reversed_bad := 0
	for sd in range(1, 201):
		var s := ScopedMod.new()
		s.tags.append(&"weapon")
		s.pick = 2
		s.require_active = true
		var m := StatModifier.new()
		m.stat = &"damage"
		m.amount = 1.0
		s.mods.append(m)
		var inp := CompileInput.new()
		inp.seed = sd
		inp.scoped.append(s)
		if not bool(Mod425ScopedCheck.walk(board, inp)["steps"][0]["ok_pick"]):
			bad += 1
	var rev := GridInventory.new(Vector2i(10, 8))
	var moved: Array = board.items().duplicate()
	moved.reverse()
	for inst in moved:
		board.remove((inst as ItemInstance).uid)
		rev.try_add(inst as ItemInstance)
	for sd in range(1, 201):
		var s := ScopedMod.new()
		s.tags.append(&"weapon")
		s.pick = 2
		s.require_active = true
		var m := StatModifier.new()
		m.stat = &"damage"
		m.amount = 1.0
		s.mods.append(m)
		var inp := CompileInput.new()
		inp.seed = sd
		inp.scoped.append(s)
		if not bool(Mod425ScopedCheck.walk(rev, inp)["steps"][0]["ok_pick"]):
			reversed_bad += 1
	lines.append("")
	lines.append("种子 1～200「武器里挑 2 把」：原棋盘对不上 %d 个；同一批实例倒序放进另一块棋盘，对不上 %d 个。" % [bad, reversed_bad])
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（扫种子对不上 %d / %d）" % [out, bad, reversed_bad])
	else:
		print(md)
	finish(0)


func _cases() -> Array:
	var rule := AbilityRule.new()
	rule.trigger = OnItemFired.new()
	var d := DealDamage.new()
	d.amount = 1.0
	d.damage_stat = &""
	rule.effects.append(d)
	var haste := StatModifier.new()
	haste.stat = &"haste"
	haste.mode = StatModifier.Mode.MULT
	haste.amount = 10.0
	var out: Array = []
	out.append(["空修饰", 7, [_s(["weapon"], 0, false, &"", [], [])]])
	out.append(["只限有规则", 7, [_s([], 0, true, &"", [haste], [])]])
	out.append(["不限规则", 7, [_s([], 0, false, &"", [haste], [])]])
	out.append(["挑 2", 12345, [_s(["weapon"], 2, true, &"mod425", [], [rule])]])
	out.append(["挑 0 全选", 12345, [_s(["weapon"], 0, true, &"mod425", [], [rule])]])
	out.append(["挑 9 超额", 12345, [_s(["weapon"], 9, true, &"mod425", [], [rule])]])
	out.append(["连续两条", 5, [_s([], 0, false, &"first", [], [rule]), _s([], 0, true, &"second", [haste], [])]])
	var scale := _s(["weapon"], 3, true, &"", [haste], [])
	scale.base_scale = 2.0
	scale.base_scale_except.append(&"haste")
	out.append(["基础值 ×2（急速例外）", 42, [scale]])
	return out


func _s(tags: Array, pick: int, active: bool, origin: StringName, mods: Array, rules: Array) -> ScopedMod:
	var s := ScopedMod.new()
	for x in tags:
		s.tags.append(StringName(x))
	s.pick = pick
	s.require_active = active
	s.origin = origin
	for m in mods:
		s.mods.append(m)
	for r in rules:
		s.rules.append(r)
	return s


func _ids(a: Variant) -> String:
	return ",".join((a as Array).map(func(x): return str(x))) if not (a as Array).is_empty() else "—"


func _y(v: Variant) -> String:
	return "是" if bool(v) else "否"
