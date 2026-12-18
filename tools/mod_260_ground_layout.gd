## MOD-260：地面落点的预览 / 读回对照（真实物品库；原 ItemStash 的 next_free_spot / insert / from_dict）。每组只改一项。
##
##     godot --headless --path . --script res://tools/mod_260_ground_layout.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/inventory/test_mod_260_ground.gd")


func _v(v: Vector2) -> String:
	return "(%.4f, %.4f)" % [v.x, v.y]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var db := T._db()
	var odd := T._odd(db)
	var sword := db.get_def(&"longsword")
	var lines: PackedStringArray = ["# MOD-260 地面落点恢复与腾位", "", "异形件 = `%s`（转 0 格 %s）。默认一格 = 60/1600 × 60/900（归一化）。工具：`tools/mod_260_ground_layout.gd`。" % [odd.id, str(odd.cells_rotated(0))], "",
		"| 组 | 件 | 朝向 | 预览 / 读回 | 原样真做 | 一致 | 压着 | 回退 / 来源 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	# A 预览 vs 实放
	var g := ItemStash.new()
	g.insert(ItemInstance.create(sword))
	g.insert(ItemInstance.create(sword))
	var uid0 := T._next_uid()
	var pv := Mod260Ground.preview(g, [{"def": odd, "rot": 0}, {"def": odd, "rot": 1}, {"def": sword, "rot": 0}])
	var same_uid := T._next_uid() == uid0
	var reals: Array = []
	for x in [[odd, 0], [odd, 1], [sword, 0]]:
		var it := ItemInstance.create(x[0], x[1])
		g.insert(it)
		reals.append(it)
	for i in 3:
		var r: Dictionary = pv["rows"][i]
		lines.append("| A 两把长剑后再放 | %s | %d | %s | %s | %s | %s | %s |" % [r["id"], int(r["rot"]), _v(r["spot"]), _v(g.spot_of(reals[i].uid)),
			"是" if r["spot"].is_equal_approx(g.spot_of(reals[i].uid)) else "否", str(r["overlaps"]), "回退" if bool(r["fallback"]) else "—"])
	# B 面板 / C 整屏
	for case in [["B 左下角面板", Rect2(0.0, 0.5, 0.4, 0.5)], ["C 整屏都是面板", Rect2(0.0, 0.0, 1.0, 1.0)]]:
		var h := ItemStash.new()
		h.avoid = [case[1]] as Array[Rect2]
		var p := Mod260Ground.preview(h, [{"def": sword, "rot": 0}, {"def": sword, "rot": 0}])
		var rr: Array = []
		for k in 2:
			var it := ItemInstance.create(sword)
			h.insert(it)
			rr.append(it)
		for k in 2:
			var r: Dictionary = p["rows"][k]
			lines.append("| %s | longsword | 0 | %s | %s | %s | %s | %s |" % [case[0], _v(r["spot"]), _v(h.spot_of(rr[k].uid)), "是" if r["spot"].is_equal_approx(h.spot_of(rr[k].uid)) else "否",
				str(r["overlaps"]), ("回退" if bool(r["fallback"]) else "—") + ("，压面板" if bool(r["in_avoid"]) else "")])
	# D 拾走再放
	var d := ItemStash.new()
	d.insert(ItemInstance.create(sword))
	var b := ItemInstance.create(sword)
	d.insert(b, -1, Vector2(0.5, 0.5))
	d.set_tilt(b.uid, deg_to_rad(20.0))
	var rp := Mod260Ground.repick(d, b.uid)
	var copy := ItemStash.from_dict(d.to_dict(), db)
	copy.insert(copy.remove(b.uid))
	lines.append("| D 拾走再放（原 (0.5, 0.5) 斜 20°） | longsword | 0 | %s 斜 %.1f° | %s | %s | %s | 原件仍在 %s |" % [_v(rp["after"]), float(rp["row"]["tilt_deg"]), _v(copy.spot_of(b.uid)),
		"是" if (rp["after"] as Vector2).is_equal_approx(copy.spot_of(b.uid)) else "否", str(rp["row"]["overlaps"]), _v(d.spot_of(b.uid))])
	# E 旧档缺 spots / F 中间缺定义
	var e := ItemStash.new()
	var e_items: Array = []
	for i in 3:
		var it := ItemInstance.create(sword)
		e.insert(it, -1, Vector2(0.1 + 0.3 * i, 0.3))
		e_items.append(it)
	var old := e.to_dict()
	old.erase("spots")
	var broken := JSON.parse_string(JSON.stringify(e.to_dict())) as Dictionary
	(broken["items"] as Array)[1]["def"] = "gone_mod260"
	for case in [["E 旧档缺 spots", old], ["F 第二行缺定义", broken]]:
		var rd := Mod260Ground.read(case[1], db)
		var real := ItemStash.from_dict(case[1], db)
		for r in rd["rows"]:
			lines.append("| %s | uid %d（第 %d 行） | %d | %s | %s | %s | — | %s |" % [case[0], int(r["uid"]), int(r["index"]), int(r["rot"]), _v(r["spot"]), _v(real.spot_of(int(r["uid"]))),
				"是" if (r["spot"] as Vector2).is_equal_approx(real.spot_of(int(r["uid"]))) else "否", String(r["from"])])
		for m in rd["missing"]:
			lines.append("| %s | uid %d（第 %d 行，定义 `%s` 没了） | — | 丢掉，落点 %s 不给别人用 | 原 from_dict 同样丢掉 | 是 | — | missing |" % [case[0], int(m["uid"]), int(m["index"]), String(m["id"]), str(m["spot_raw"])])
	# G 两轮 JSON
	var j := ItemStash.new()
	var a := ItemInstance.create(odd, 1)
	j.insert(a, -1, Vector2(0.123456789, 0.654321987))
	j.set_tilt(a.uid, deg_to_rad(12.34))
	var one := ItemStash.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())), db)
	var two := ItemStash.from_dict(JSON.parse_string(JSON.stringify(one.to_dict())), db)
	lines.append("")
	lines.append("两轮 JSON：落点 %s → 第一轮 %s（误差 %s）→ 第二轮 %s（误差 %s）；斜角 12.34° → %.2f° → %.2f°；朝向 %d → %d → %d。" % [
		_v(j.spot_of(a.uid)), _v(one.spot_of(a.uid)), str((one.spot_of(a.uid) - j.spot_of(a.uid)).length()), _v(two.spot_of(a.uid)), str((two.spot_of(a.uid) - one.spot_of(a.uid)).length()),
		rad_to_deg(one.tilt_of(a.uid)), rad_to_deg(two.tilt_of(a.uid)), a.rotation, one.get_item(a.uid).rotation, two.get_item(a.uid).rotation])
	lines.append("")
	lines.append("预览前后 UID 计数不变：%s。" % ("是" if same_uid else "否"))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
