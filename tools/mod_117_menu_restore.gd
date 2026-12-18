## MOD-117：食堂套用菜单场景表（真实食堂）：预览的留锅、退库、取料、缺格与实际摆位，及各拒绝原因。
##
##     godot --headless --path . --script res://tools/mod_117_menu_restore.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_117_menu_restore.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const M := preload("res://core/run/mod_117/mod117_menu.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _q(lines: Array[String], label: String, q: Dictionary) -> void:
	var s: Dictionary = q["sim"]
	lines.append("| %s | %s | `%s` | `%s` | `%s` | `%s` | %d |" % [label, q["why"] if q["why"] != "" else "-", JSON.stringify(s.get("keep", [])),
		JSON.stringify(s.get("back", [])), JSON.stringify(s.get("take", [])), JSON.stringify(s.get("gaps", [])), (s.get("pot", []) as Array).size()])


static func _r(f: GameFlow, label: String, r: Dictionary) -> String:
	return "| %s | %s | %s | %d | %d |" % [label, r["ok"], r["why"] if r["why"] != "" else "-", f.meta.canteen.pot.item_count(), f.meta.canteen.store.item_count()]


static func table() -> String:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := T._flow(c, "tool")
	var u := T._menu(f, "a")
	var desk := M.new(f, K.snapshot({}), "S1")
	var lines: Array[String] = ["## previews (menu `a`, uids %s; wheat %d sits in the pot)" % [JSON.stringify(u.slice(0, 3)), u[3]], "",
		"| case | why | keep | back | take | gaps | pot after |", "|---|---|---|---|---|---|---|"]
	var q := desk.quote(M.SRC_MENU, 0)
	_q(lines, "menu 0", q)
	_q(lines, "cook off", M.new(f, K.snapshot({K.CANTEEN_COOK: false}), "S1").quote(M.SRC_MENU, 0))
	_q(lines, "menu 5", desk.quote(M.SRC_MENU, 5))
	lines += ["", "## applies", "", "| case | ok | why | pot items | store items |", "|---|---|---|---|---|"]
	var rows: Array[String] = []
	var w := M.new(f, K.snapshot({}), "S1")
	w.writer = func() -> bool: return false
	rows.append(_r(f, "write failed", w.apply(q, "r1")))
	rows.append(_r(f, "apply", desk.apply(q, "r1")))
	rows.append(_r(f, "same req again", desk.apply(q, "r1")))
	rows.append(_r(f, "other save", M.new(f, K.snapshot({}), "S2").apply(q, "r2")))
	f.meta.canteen.eat()
	rows.append(_r(f, "after eat", desk.apply(desk.quote(M.SRC_MENU, 0), "r3")))
	lines += rows
	T._clean("tool")
	return "\n".join(lines) + "\n"
