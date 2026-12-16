## P05-3 白绿返修（Codex 1dedd42dc）：宝石化 × 提炼 × 破损的组合估价表 —— 每种先后走真路径（EarthHeavenPerk 宝石化 / 提炼 / 压缩，
## 碎 = 次数清零），列出基地估价、基地实卖（MetaState.sell_item）、三套局内卖价、存读档后是否一样，和按配置手算的对照；再列旧档每种记法怎么读。
## 用法：godot --headless --path . -s res://tools/p05/value_combo_table.gd -- <输出目录（绝对路径）>；有一行对不上退出 1
extends SceneTree

const C := preload("res://tests/run/test_p05_value_combo.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")
const T := preload("res://tests/run/test_p05_shop_stack.gd")


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if not args.is_empty() else ""
	var run: RunState = G._start(71, &"earth")
	var lv := LevelModule.of(run)
	var per := roundi(lv.card_value(C.REFINE, "n"))
	var head := "样本\t先后\t件数\t单价（基础 + 加值）× 倍率\t碎\t基地估价\t基地实卖\t局内 standard\t局内 prologue\t局内 slice_ruins\t存读档后一样\t手算\t对不上"
	var lines: Array[String] = [head]
	var bad := 0
	var fire := run.items.get_def(&"fire_crystal")
	var earth := run.items.get_def(&"earth_crystal")
	var plans := [
		[fire, 1, "只碎", ["break"]], [fire, 1, "碎→宝石化", ["break", "gem"]], [fire, 1, "宝石化→碎", ["gem", "break"]],
		[fire, 1, "宝石化×2→碎", ["gem", "gem", "break"]], [fire, 1, "碎→宝石化×2", ["break", "gem", "gem"]], [fire, 1, "只宝石化", ["gem"]],
		[earth, 5, "只提炼", ["r1"]], [earth, 5, "提炼→宝石化", ["r1", "gem"]], [earth, 5, "宝石化→提炼", ["gem", "r1"]],
		[earth, 5, "宝石化→提炼→宝石化", ["gem", "r1", "gem"]], [earth, 5, "提炼→宝石化→再提炼", ["r1", "gem", "r2"]],
	]
	for p in plans:
		lv.taken.erase(String(C.REFINE))
		var def: ItemDef = p[0]
		var inst := ItemInstance.create(def)
		inst.set_stack(int(p[1]))
		C._solo(run, inst)
		var gems := 0
		var add := 0
		for step in p[3]:
			match step:
				"gem":
					C._gem(run, inst)
					gems += 1
				"break":
					C._break(inst)
				_:
					var k := int(String(step).substr(1))
					C._refine(run, k)
					add = per * k
		var unit := (ItemValue.of(def) + add) * (1 << gems)
		var want := C._hand_prices(def, unit, inst.stack_count(), inst.is_broken())
		var got := C._prices(inst, run.items)
		var same := C._prices(C._json_back(inst, run.items), run.items) == got
		var ok := got == want and same
		bad += 0 if ok else 1
		lines.append("%s\t%s\t%d\t(%d + %d) × %d = %d\t%s\t%s\t%s\t%s\t%s" % [def.id, p[2], inst.stack_count(), ItemValue.of(def), add, 1 << gems, unit,
			"是" if inst.is_broken() else "否", "\t".join(got.map(func(x: Variant) -> String: return str(x))), "是" if same else "否",
			"/".join(want.map(func(x: Variant) -> String: return str(x))), "" if ok else "对不上"])
	_write(dir, "combo_orders.tsv", lines)
	# 旧档
	var fv := ItemValue.of(fire)
	var ev := ItemValue.of(earth)
	var broken_gem := maxi(1, roundi(float(fv) * fire.wear.broken_value_ratio)) * 2
	var olds := [
		["纯提炼 5 枚", earth, 5, {"value": ev + 1, "weight_add": 1}],
		["提炼后宝石化 5 枚（1576bdcf8 记单价）", earth, 5, {"value": (ev + 1) * 2, "weight_add": 1, "weight_mult": 2.0}],
		["旧版一摞宝石化（记成整摞 × 2）", earth, 5, {"value": (ev + 1) * 10, "weight_add": 1, "weight_mult": 2.0}],
		["魔晶石 先碎后宝石化", fire, 1, {"value": broken_gem, "charges": 0, "weight_mult": 2.0}],
		["魔晶石 先宝石化后碎", fire, 1, {"value": fv * 2, "charges": 0, "weight_mult": 2.0}],
		["魔晶石 宝石化没碎", fire, 1, {"value": fv * 2, "weight_mult": 2.0}],
		["记死的固定价 77（碎）", fire, 1, {"value": 77, "charges": 0}],
	]
	var old_lines: Array[String] = ["旧档记法\t件数\t旧 state\t认成\t旧读法基地估价（记的 × 件数）\t新读法基地估价\t基地实卖\t局内 standard\t局内 prologue\t局内 slice_ruins\t读回来的 state"]
	for o in olds:
		var inst := ItemInstance.create(o[1])
		inst.set_stack(int(o[2]))
		for key in (o[3] as Dictionary):
			inst.state[key] = o[3][key]
		var kind := String(ItemValue.legacy_parts(inst).get("kind", "frozen"))
		var got := C._prices(inst, run.items)
		var back := C._json_back(inst, run.items)
		if C._prices(back, run.items) != got:
			bad += 1
		var st := back.state.duplicate()
		st.erase(WearProfile.CHARGES_KEY)
		old_lines.append("%s\t%d\t%s\t%s\t%d\t%s\t%s" % [o[0], int(o[2]), JSON.stringify(o[3]), kind, int(o[3]["value"]) * int(o[2]),
			"\t".join(got.map(func(x: Variant) -> String: return str(x))), JSON.stringify(st)])
	_write(dir, "combo_legacy.tsv", old_lines)
	print("组合估价：%d 行，对不上 %d" % [lines.size() - 1, bad])
	run.dispose()
	quit(0 if bad == 0 else 1)


func _write(dir: String, name: String, lines: Array[String]) -> void:
	if dir.is_empty():
		print("\n".join(lines))
		return
	DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
