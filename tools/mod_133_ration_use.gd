## MOD-133：背包口粮预览、一次食用与已生效条目对照（真实 free_mode 开局；原入口 = FoodModule.eat / tick / compile_into）。
##
##     godot --headless --path . --script res://tools/mod_133_ration_use.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_133_ration.gd")


func _stats(d: Dictionary) -> String:
	var parts: Array[String] = []
	var keys := d.keys()
	keys.sort()
	for k in keys:
		parts.append("%s %s" % [k, str(snappedf(float(d[k]), 0.01))])
	return " ".join(PackedStringArray(parts)) if not parts.is_empty() else "—"


func _init() -> void:
	var out: Array[String] = ["# MOD-133 背包口粮预览、食用与计时（free_mode；本层预览 → 确认 vs 原入口直接吃）", "", "## 调用点", ""]
	for k in Mod133Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod133Run.HOST_POINTS[k]])
	out.append_array(["", "## 预览与原入口", "", "| 情形 | 序号（预览前后） | 包 / 倍率 | 预计步数 | 预计属性 / 回血 | 负重 前 → 后 | 确认 | 原入口同局同序号的条目一致 |", "|---|---|---|---|---|---|---|---|"])
	for cs in [["口粮（散放）", &"ration", false], ["口粮（药草囊）", &"ration", true], ["水果（野莓）", &"wild_berry", false]]:
		var a := T._run()
		var b := T._run()
		var ia: ItemInstance
		var ib: ItemInstance
		if bool(cs[2]):
			ia = T._in_pouch(a, T._put(a, &"herb_pouch"), cs[1])
			ib = T._in_pouch(b, T._put(b, &"herb_pouch"), cs[1])
		else:
			ia = T._put(a, cs[1])
			ib = T._put(b, cs[1])
		var fa := FoodModule.of(a)
		var n0 := fa.eaten_total
		var lk := Mod133Ration.look(a, ia.uid)
		var n1 := fa.eaten_total
		var res := Mod133Ration.eat(a, lk["ticket"])
		FoodModule.of(b).eat(ib)
		var same: bool = FoodModule.of(b).entries == fa.entries and b.carry_weight() == a.carry_weight()
		out.append("| %s | %d → %d | %s ×%s | %d | %s；回血 %s | %d → %d | %s | %s |" % [cs[0], n0, n1, String(lk["bag_def"]) if String(lk["bag_def"]) != "" else "—",
			str(lk["mult"]), int(lk["steps"]), _stats(lk["stats"]), str(lk["regen"]), int(lk["weight"]), int(lk["weight_after"]),
			"吃了" if bool(res["ok"]) else String(res["why"]), "是" if same else "否"])
		a.dispose()
		b.dispose()
	out.append_array(["", "## 其余情形", "", "| 情形 | 结果 |", "|---|---|"])
	var s := T._run()
	var fm := FoodModule.of(s)
	var m := Mod133Run.attach(s)
	var x := T._put(s, &"ration")
	var lk1 := m.look(x.uid)
	var at := x.origin
	s.board.remove(x.uid)
	var y := ItemInstance.create(s.items.get_def(&"ration"))
	s.board.place(y, at)
	out.append("| 同名换件后确认 | %s；换上的 %d %s；序号 %d |" % [String(m.eat("w", lk1["ticket"])["why"]), y.uid, "还在" if s.board.has_item(y.uid) else "没了", fm.eaten_total])
	var lk2 := m.look(y.uid)
	var first := m.eat("r", lk2["ticket"])
	var second := m.eat("r", lk2["ticket"])
	out.append("| 同号吃两次 | 第一次 %s（%d 步），第二次 %s；序号 %d、生效 %d 份 |" % ["吃了" if bool(first["ok"]) else String(first["why"]), int(first["steps"]),
		"回放" if bool(second.get("replay", false)) else "又吃", fm.eaten_total, fm.entries.size()])
	var steps := int(first["steps"])
	var lefts: Array[String] = []
	for i in steps:
		var act := m.active()
		lefts.append("%d（编译 %s）" % [int((act["entries"] as Array)[0]["left"]), _stats(act["compiled"]["mods"])])
		fm.tick()
	lefts.append("到期：%d 份（编译 %s）" % [(m.active()["entries"] as Array).size(), _stats(m.active()["compiled"]["mods"])])
	out.append("| 逐步计时 | %s |" % " → ".join(PackedStringArray(lefts)))
	s.dispose()
	var meal := T._run({"meal": false})
	var r1 := T._put(meal, &"ration")
	out.append("| 单停营地餐食 | 餐食模块 %s；口粮 %s |" % ["无" if MealModule.of(meal) == null else "有", "吃了" if bool(Mod133Ration.eat(meal, Mod133Ration.look(meal, r1.uid)["ticket"])["ok"]) else "拒"])
	meal.dispose()
	var off := T._run({"food": false})
	var r2 := T._put(off, &"ration")
	out.append("| 关进食 | 预览 %s；确认 %s；口粮 %s |" % [String(Mod133Ration.look(off, r2.uid)["why"]), String(Mod133Ration.eat(off, Mod133Ration.look(off, r2.uid)["ticket"])["why"]),
		"还在" if off.board.has_item(r2.uid) else "没了"])
	off.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)
