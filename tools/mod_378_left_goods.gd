## MOD-378 证据表：同一份地面清单，原离开日志那句 vs 独立重建，及实例数 / 堆内数量 / 定义标价 / 实例价值 / 可售价分列。
## godot --headless --path . --script res://tools/mod_378_left_goods.gd
extends SceneTree

const T := preload("res://tests/run/test_mod_378_left.gd")
const X := preload("res://core/run/mod_378/mod378_left.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-378 离开节点遗留物品分列", ""]
	var rules := (T._run()["run"] as RunState).economy
	var a := T._common()
	var s := T._stackable()
	var st := T._inst(s, 3)
	st.set_stack(4)
	var br := T._inst(T._wear_drop(), 5)
	br.state[WearProfile.CHARGES_KEY] = 0
	var nd := ItemInstance.new()
	nd.uid = 6
	var cases := [
		["空地面", []],
		["同名三件 + rarity 1 + rarity 2", [T._inst(a, 1), T._inst(a, 2), T._inst(a, 7), T._inst(T._r1(), 8), T._inst(T._r2(), 9)]],
		["堆叠 ×4 + 一件普通", [st, T._inst(a, 4)]],
		["碎了降一档", [br]],
		["缺定义（构造）+ 一件普通", [nd, T._inst(a, 10)]],
	]
	for cs in cases:
		var l := X.look(cs[1], rules)
		var tl: Dictionary = l["tally"]
		out.append("## %s" % cs[0])
		out.append("")
		out.append("原句「%s」；重建逐字相同 %s；实例 %d / 堆内 %d；定义标价 %d / 实例价值 %d / 可售 %d；稀有以上 原句 %d / 实物 %d；分歧 %s" % [
			l["host"], str(l["same"]), int(tl["instances"]), int(tl["units"]), int(tl["host_value"]), int(tl["inst_value"]), int(tl["sell"]),
			int(tl["host_rare"]), int(tl["inst_rare"]), ", ".join(l["gaps"]) if not (l["gaps"] as Array).is_empty() else "无"])
		out.append("")
		if not (tl["rows"] as Array).is_empty():
			out.append("| UID | 定义 | 堆 | 定义标价 | 实例价值 | 可售 | 稀有 定义/实例 | 碎 |")
			out.append("| --- | --- | --- | --- | --- | --- | --- | --- |")
			for r in tl["rows"]:
				out.append("| %d | %s | %d | %d | %d | %d | %d/%d | %s |" % [int(r["uid"]), r["id"] if bool(r["has_def"]) else "（缺）", int(r["stack"]), int(r["def_price"]),
					int(r["inst_value"]), int(r["sell"]), int(r["rarity_def"]), int(r["rarity_inst"]), "是" if bool(r["broken"]) else ""])
			out.append("")
	print("\n".join(out))
	quit(0)
