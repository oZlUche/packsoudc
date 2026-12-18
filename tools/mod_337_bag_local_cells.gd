## MOD-337：合成异形包（原点无格、带孔）与实包（麻袋装鹿角 + 砍刀）四个起始朝向 × 转 1 / 2 / 3 / -1 步，逐件列转前、本地、推算与副本实转；
## 再列贴边、出界与四次回原位、存读。试算全在副本上，原棋盘不动。
##
##     godot --headless --path . --script res://tools/mod_337_bag_local_cells.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_337_local.gd")


static func _c(a: Array) -> String:
	var p: PackedStringArray = []
	for v in a:
		p.append("%d,%d" % [v.x, v.y])
	return " ".join(p)


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-337 旋转异形包时内容物的局部坐标还原", "",
		"工具：`tools/mod_337_bag_local_cells.gd`。逻辑对照：原 to_local / to_global 与一次纯旋转减整体最小角的独立算法逐格比；实转 = 副本上原 detach_bag → bag_fit_report → attach_bag_shedding。", "",
		"## 逐件", "", "| 包 | 起始朝向 | 转 | UID | 物品 | 转前 左上角 / 朝向 | 本地 左上角 / 朝向 | 推算 左上角 / 朝向 · 格 | 实转 | 对照 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var groups: Array = []
	for start in 4:
		groups.append(["合成 .111/11.1/1111", start, T._synth_board(start)])
	groups.append(["麻袋（实）", 0, T._real()])
	var summary: PackedStringArray = []
	for g in groups:
		var st: Dictionary = g[2]
		var b: GridInventory = st["board"]
		var bag: ItemInstance = st["bag"]
		for steps in [1, 2, 3, -1]:
			var pl := Mod337Local.plan_turn(b, bag.uid, steps)
			var tri := Mod337Local.trial(b, st["db"], bag.uid, steps)
			for i in (pl["rows"] as Array).size():
				var r: Dictionary = pl["rows"][i]
				var got: Dictionary = tri["rows"][i]["got"]
				lines.append("| %s | %d | %+d | %d | %s | %s / %d | %s / %d | %s / %d · %s | %s | %s |" % [g[0], g[1], steps, int(r["uid"]), r["id"],
					str(r["from"]["origin"]), int(r["from"]["rot"]), str(r["local"]["origin"]), int(r["local"]["rot"]),
					str(r["to"]["origin"]), int(r["to"]["rot"]), _c(r["to"]["cells"]), "%s / %d" % [str(got.get("origin")), int(got.get("rot", -1))] if not got.is_empty() else "—",
					"无差" if tri["rows"][i]["same"] and r["look"]["same"] and r["look"]["shape_ok"] and r["look"]["inside"] and r["project"]["same"] else "差"])
		var sp := Mod337Local.spin_round(b, st["db"], bag.uid)
		summary.append("| %s | %d | %s | %s | %s |" % [g[0], g[1], "是" if sp["back"] else "否（卡在第 %d 步）" % int(sp["stuck_at"]),
			"是" if Mod337Local.reload_same(b, st["db"]) else "否", "是" if Mod337Local.trial(b, st["db"], bag.uid, 1)["board_untouched"] else "否"])
	lines.append_array(["", "## 四次回原位与存读", "", "| 包 | 起始朝向 | 转一圈回原位 | 存读按 UID 不变 | 原棋盘不动 |", "| --- | --- | --- | --- | --- |"])
	lines.append_array(summary)
	var st0: Dictionary = T._synth_board(0)
	var b0: GridInventory = st0["board"]
	var bag0: ItemInstance = st0["bag"]
	var sz: Vector2i = bag0.def.shape.size_rotated(1)
	lines.append_array(["", "## 偏移、贴边与放不下（合成，起始朝向 0，转 1）", "", "| 落点 | 数学可变换 | 放得下 | 实转一致 | 原棋盘不动 |", "| --- | --- | --- | --- | --- |"])
	for o in [Vector2i(0, 0), Vector2i(9, 9) - sz, Vector2i(9, 9) - sz + Vector2i(1, 0), Vector2i(-1, 0)]:
		var tri := Mod337Local.trial(b0, st0["db"], bag0.uid, 1, o)
		lines.append("| %s | %s | %s | %s | %s |" % [str(o), "是" if tri["math_ok"] else "否", "是" if tri["fit"] else "否", "是" if tri["match"] else "—", "是" if tri["board_untouched"] else "否"])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
