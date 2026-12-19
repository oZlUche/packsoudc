## MOD-381 证据表：自造食堂在副本上照原 Canteen.fit 扩容，逐件列扩容前后原点 / 朝向 / 序号 / 去向，及新盘置入计数与存读。
## godot --headless --path . --script res://tools/mod_381_canteen_fit.gd
extends SceneTree

const T := preload("res://tests/run/test_mod_381_fit.gd")
const X := preload("res://core/run/mod_381/mod381_fit.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-381 食材仓和锅扩容逐件去向", ""]
	var c := T._sample()
	var cases := [
		["单轴：仓 3×3 → 5×3", {"store": Vector2i(5, 3)}],
		["双轴反向：仓要 6×2", {"store": Vector2i(6, 2)}],
		["只缩：仓 2×2、锅 1×1", {"store": Vector2i(2, 2), "pot": Vector2i(1, 1)}],
		["两处同时：仓 4×4、锅 3×3", {"store": Vector2i(4, 4), "pot": Vector2i(3, 3)}],
	]
	for cs in cases:
		out.append_array(_table(cs[0], X.run(T._make(c), cs[1])))
	print("\n".join(out))
	quit(0)


func _table(title: String, r: Dictionary) -> Array[String]:
	var o: Array[String] = ["## %s" % title, ""]
	var k: Dictionary = r["cmp"]["counters"]
	var rt := X.roundtrip(r["canteen"], T._items())
	o.append("换盘 仓 %s / 锅 %s；仓 %s、锅 %s；余件 %d；守恒 %s；新仓计数 %d（老件最大 %d）；读档后计数 %s；两轮存读逐件不漂 %s" % [
		str(r["swapped"]["store"]), str(r["swapped"]["pot"]), str(k["store"]["size"]), str(k["pot"]["size"]), int(r["left_n"]), str(r["cmp"]["conserved"]),
		int(k["store"]["place_seq"]), int(k["store"]["top_seq"]), rt["grids_one"], str(rt["ok"])])
	o.append("")
	o.append("| UID | 定义 | 盘 | 原点 → | 去向 | 序号留着 |")
	o.append("| --- | --- | --- | --- | --- | --- |")
	for row in r["cmp"]["rows"]:
		o.append("| %d | %s | %s | %s → %s | %s | %s |" % [int(row["uid"]), row["id"], row["box"], str(row["from"]), str(row["to"]), row["fate"], "是" if bool(row["seq_kept"]) else ""])
	o.append("")
	return o
