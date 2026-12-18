## MOD-201：双侧地图选出生点与撤离点重标对照（真实 RunState.start；预演 vs 原 pick_spawn 逐点）。
##
##     godot --headless --path . --script res://tools/mod_201_spawn_extracts.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_201_spawn.gd")
const P := preload("res://core/run/mod_201/mod201_spawn.gd")


func _cell(r: Dictionary) -> String:
	var s := String(r["type"])
	if int(r["fee"]) > 0:
		s += " 费 %d" % int(r["fee"])
	if int(r["closes_at"]) >= 0:
		s += " 第 %d 步关" % int(r["closes_at"])
	return s


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._c()
	var out: Array[String] = ["# MOD-201 选出生点与撤离点重标（原 RunState.pick_spawn → MapGraph.demote_entries → _remark_extracts → _trim_extracts）", "",
		"「与原」= 另一份同章同种子同难度的局直接调原 pick_spawn，比整张图（逐点、入口、路线、侵蚀方向）。每局带 40 钱开局。", "",
		"| 情形 | 入口 | 变动点 | 撤离点（后） | 付费 | 过半关闭 | 钱 / 步数（后） | 与原 |", "|---|---|---|---|---|---|---|---|"]
	var cases := [["机关沙漏 种子 7", T._hourglass(), 7, null], ["机关沙漏 种子 31", T._hourglass(), 31, null], ["机关沙漏 A5（无付费）", T._hourglass(), 13, T._diff(5)]]
	var arch: ChapterDef = T._hourglass().duplicate()
	arch.profile = &"mod201_archive"
	cases.append(["档案章 A5", arch, 13, T._diff(5)])
	var quiet: ChapterDef = T._hourglass().duplicate()
	quiet.closing_extract = false
	cases.append(["关倒计时关闭", quiet, 13, null])
	var first: Dictionary = {}
	for cs in cases:
		var probe := T._start(c, cs[1], cs[2], cs[3])
		for i in [0, probe.map.entry_ids.size() - 1]:
			var a := T._start(c, cs[1], cs[2], cs[3], 40)
			var b := T._start(c, cs[1], cs[2], cs[3], 40)
			var e := int(a.map.entry_ids[i])
			var look := P.look(a, e)
			var r := P.commit(a, P.new_book(), look["ticket"], "t")
			b.pick_spawn(e)
			var ex := T._extracts(a.map)
			out.append("| %s | %d（%s） | %d | %d | %d | %d | %d / %d | %s |" % [cs[0], e, "左" if i == 0 else "右", (look["changes"] as Array).size(), ex.size(),
				ex.filter(func(x: Dictionary) -> bool: return int(x["fee"]) > 0).size(), ex.filter(func(x: Dictionary) -> bool: return int(x["closes_at"]) >= 0).size(),
				a.wallet.balance, a.travel.clock.total, ("一样" if JSON.stringify(a.map.to_dict()) == JSON.stringify(b.map.to_dict()) else "不同") + ("" if String(r["why"]) == "" else " " + String(r["why"]))])
			if first.is_empty():
				first = look
	out.append_array(["", "## 逐点（机关沙漏 种子 7 左入口）", "", "| 点 | 前 | 后 |", "|---|---|---|"])
	for ch in first["changes"]:
		out.append("| %d | %s | %s |" % [int(ch["id"]), _cell(ch["from"]), _cell(ch["to"])])
	var one := T._start(c, c.chapter, 11)
	out.append_array(["", "单侧对照（自由模式 种子 11）：两头出生 = %s，入口 %d 个，阶段 %s。" % [str(bool(one.map.layout_meta.get("two_sided", false))), one.map.entry_ids.size(),
		"挑出生点" if one.phase == RunState.Phase.PICK_SPAWN else "已站上出生点"]])
	var text := "\n".join(out) + "\n"
	if path != "":
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	print(text)
	quit(0)
