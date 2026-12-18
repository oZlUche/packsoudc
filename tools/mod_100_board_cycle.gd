## MOD-100 告示栏按趟推进对照表（只读，临时存档路径）：
##     godot --headless --path . --script res://tools/mod_100_board_cycle.gd -- --out table.md
## 同一起点两份：原 NoticeBoard.refresh 每趟一次，候选按趟记录；第 2 趟关闭、第 3 趟重开、第 3 趟重放；
## 每行列钉位上纸条的剩余趟数与这一趟的撤下 / 补贴。退出码 0。
extends SceneTree

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const G342 := preload("res://tests/meta/test_growers_342b3.gd")
const R342 := preload("res://tests/meta/test_reputation_342.gd")


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, "mod100_tool_" + tag)
	Support.pass_tutorials(f)
	f.meta.market_seed = 77
	G342._open(f)
	R342._open_legion(f.meta.commissions)
	NoticeBoard.first_fill(f.meta)
	return f


static func _lefts(f: GameFlow) -> String:
	return " ".join(Mod100Board.view(f).map(func(r: Dictionary) -> String: return "-" if String(r["id"]) == "" else str(int(r["left"]))))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var c := TestSupport.load_content("free_mode")
	ItemInstance.reset_uid_counter()
	var a := _flow(c, "a")
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "b")
	var lines: Array[String] = ["# MOD-100 告示栏按趟推进", "", "| 趟 | 候选开关 | 原版这一趟 | 原版钉位剩余 | 候选结果 | 候选钉位剩余 |", "|---|---|---|---|---|---|",
		"| 起点 | — | — | %s | — | %s |" % [_lefts(a), _lefts(b)]]
	var book := Mod100Board.fresh_book()
	for row in [[1, true], [2, false], [3, true], [3, true]]:
		var n := int(row[0])
		var on: bool = row[1]
		var replay := (book["board"] as Dictionary).has("r%d" % n)
		var orig := "—"
		if not replay:
			a.meta.runs = n
			var w := NoticeBoard.refresh(a.meta)
			orig = "撤 %d 贴 %d" % [int(w["expired"]), int(w["posted"])]
		b.meta.runs = n
		var r := Mod100Board.refresh(b, K.snapshot({} if on else {K.COMMISSIONS: false}), book, "r%d" % n)
		book = r["book"]
		var res: Dictionary = r["res"]
		var said := ("跳过 %s" % String(res["skip"])) if res.has("skip") else "撤 %d 贴 %d" % [int(res["expired"]), int(res["posted"])]
		if not bool(r["ok"]):
			said = "%s（回原记录）" % String(r["why"])
		lines.append("| r%d | %s | %s | %s | %s | %s |" % [n, "开" if on else "关", orig, _lefts(a), said, _lefts(b)])
	lines.append("")
	lines.append("原版第 2 趟照常扣时限；候选第 2 趟关着跳过、第 3 趟重开只扣一趟，所以候选比原版多留一趟（不追扣）。")
	Support.cleanup("mod100_tool_a")
	Support.cleanup("mod100_tool_b")
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
