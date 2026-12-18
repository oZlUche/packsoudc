## MOD-177：百科视图对照表（只读；隔离临时档）。每行一种状态：页数、遮名件数、与原版是否逐项相同、跳不过去的链接。
##
##     godot --headless --path . --script res://tools/mod_177_encyclopedia_view.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_177_encyclopedia_view.gd")
const S := preload("res://tests/run/flow_support.gd")
const V := preload("res://core/run/mod_177/mod177_view.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func _row(name: String, f: GameFlow) -> String:
	var v := V.build(V.inputs_of(f))
	var book: Encyclopedia = v["book"]
	var masked := 0
	for id in f.items.all_ids():
		if book._item_name(id) == UiText.t("codex.unknown"):
			masked += 1
	var re := RegEx.create_from_string("\\[url=([^\\]]+)\\]")
	var broken: Array[String] = []
	for id in book.ids():
		for m in re.search_all(book.render(id)):
			if not book.has_page(m.get_string(1)):
				broken.append("%s→%s" % [id, m.get_string(1)])
	f._encyclopedia = null
	return "| %s | %s | %d | %d | %d | %s | %s |" % [name, UiText.lang, book.ids().size(), (v["facts"]["lit"] as Dictionary).size(), masked,
		T._same(f.encyclopedia(), book) == "", " ".join(broken)]


static func table() -> String:
	var lines: Array[String] = ["| 状态 | 语言 | 页数 | 点亮件数 | 遮名件数 | 同原版 | 跳不过去的链接 |", "|---|---|---|---|---|---|---|"]
	var f := T._flow("tool")
	lines.append(_row("新档、遮名", f))
	T._light(f, ["knife", "whetstone", "bandage"])
	lines.append(_row("见过三件、遮名", f))
	f.settings.reveal_names = true
	lines.append(_row("见过三件、名字全显", f))
	f.settings.reveal_names = false
	var keep := UiText.lang
	UiText.lang = "en"
	lines.append(_row("见过三件、遮名", f))
	UiText.lang = keep
	f.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	lines.append(_row("万神院已来", f))
	S.cleanup(T.PREFIX + "tool")
	return "\n".join(lines) + "\n"
