## MOD-210：放弃返营棋盘余货时回收背包对照（真实 MetaState / BagRack；原 discard_board / drop_empty_board 对照）。
##
##     godot --headless --path . --script res://tools/mod_210_board_discard.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_210_discard.gd")
const P := preload("res://core/run/mod_210/mod210_discard.gd")


func _rack(m: MetaState) -> String:
	var s := ",".join(m.rack.items().map(func(x: ItemInstance) -> String: return str(x.uid)))
	return s if s != "" else "—"


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._c()
	var out: Array[String] = ["# MOD-210 放弃返营棋盘余货（本层 look / confirm vs 原 MetaState.discard_board / drop_empty_board，同一份档各跑一次）", "",
		"包 = bag_small，货 = knife，开局钱 100。", "",
		"| 情形 | 预览：回包架 UID / 放弃 UID | 本层结果 | 本层板 / 包架 UID / 钱 | 原入口板 / 包架 UID / 钱 | 与原 |", "|---|---|---|---|---|---|"]
	var cases := [["2 包 + 2 货（同名不同件）", 2, 2, 0, {}], ["仅有包", 1, 0, 0, {}], ["空板", 0, 0, 0, {}], ["包架只收 1（2 包 1 货）", 2, 1, 1, {}],
		["真包架插 1 只后失败（测试注入）", 2, 1, 0, {"fail_after": 1}], ["存档写失败", 2, 1, 0, {"save": func() -> bool: return false}]]
	for cs in cases:
		var a := T._meta(c, cs[1], cs[2])
		var b := T._meta(c, cs[1], cs[2])
		if int(cs[3]) > 0:
			a.rack.capacity = int(cs[3])
			b.rack.capacity = int(cs[3])
		var lk := P.look(a)
		var r := P.confirm(a, Mod210Config.from({}), P.new_book(), lk, "d1", cs[4])
		if String(lk["kind"]) == P.KIND_EMPTY:
			b.drop_empty_board()
		else:
			b.discard_board()
		var pre := "%s / %s" % [",".join((lk["bags"] as Array).map(func(x: Dictionary) -> String: return str(x["uid"]))), ",".join((lk["goods"] as Array).map(func(x: Dictionary) -> String: return str(x["uid"])))]
		out.append("| %s | %s | %s | %s / %s / %d | %s / %s / %d | %s |" % [cs[0], pre, String(r["why"]) if String(r["why"]) != "" else ("收起" if String(lk["kind"]) == P.KIND_EMPTY else "放弃"),
			"在" if a.board != null else "没了", _rack(a), a.funds, "在" if b.board != null else "没了", _rack(b), b.funds, "一样" if T._m(a) == T._m(b) else "不同"])
	out.append_array(["", "「不同」三格：包架插不全时原入口板没了、白丢一只包；本层预览就拒、板与包架原样。后两格的失败是测试注入，原入口没有注入照常放弃；本层退回原样，之后照常放弃一次与原一样（见测试）。"])
	var text := "\n".join(out) + "\n"
	if path != "":
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	print(text)
	quit(0)
