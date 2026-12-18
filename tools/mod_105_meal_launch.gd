## MOD-105：备饭与出发一次提交的场景对照表（可控出发回调）。
##
##     godot --headless --path . --script res://tools/mod_105_meal_launch.gd -- --out [out.md]
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const T := preload("res://tests/run/test_mod_105_meal_launch.gd")
const T98 := preload("res://tests/run/test_mod_98_meal_depart.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L := preload("res://core/run/mod_105/mod105_launch.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func _row(name: String, setup: Callable) -> String:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := T._flow(c, "tool")
	T._meal(f)
	var recv := T.Recv.new()
	var ctx := {"snap": K.snapshot({}), "writer": func() -> bool: return true, "book": L.fresh_book(), "hungry": false, "save": T.SAVE}
	setup.call(f, recv, ctx)
	var ticket := L.quote(f, K.snapshot({}), c.chapter, T.SAVE, "S1#1", bool(ctx["hungry"]))
	if ctx.has("after_quote"):
		(ctx["after_quote"] as Callable).call(f)
	var r := L.launch(f, ctx["snap"], c.chapter, String(ctx["save"]), ctx["book"], ticket, recv.api(), ctx["writer"])
	var line := "| %s | %s | %s | %d | %d | %d | %d | %s |" % [name, r["ok"], r["why"] if r["why"] != "" else "-", recv.departs, recv.revokes,
		f.meta.canteen.pot.item_count(), int(recv.effect.get("count", 0)), ",".join(PackedStringArray(r["ops"]))]
	Support.cleanup(T.PREFIX + "tool")
	return line


static func table() -> String:
	var lines: Array[String] = ["| case | ok | why | departs | revokes | pot left | effect count | ops |", "|---|---|---|---|---|---|---|---|"]
	var none := func(_f: GameFlow, _r: T.Recv, _x: Dictionary) -> void: pass
	lines.append(_row("meal ok", none))
	lines.append(_row("cell moved after quote", func(_f: GameFlow, _r: T.Recv, x: Dictionary) -> void:
		x["after_quote"] = func(g: GameFlow) -> void: g.meta.canteen.pot.remove((g.meta.canteen.pot.items()[0] as ItemInstance).uid)))
	lines.append(_row("eat off after quote", func(_f: GameFlow, _r: T.Recv, x: Dictionary) -> void: x["snap"] = K.snapshot({K.CANTEEN_EAT: false})))
	lines.append(_row("pot changed during depart", func(f: GameFlow, r: T.Recv, _x: Dictionary) -> void:
		r.during = func() -> void: f.meta.canteen.pot.try_add(T98._new(f, &"black_bean"), true)))
	lines.append(_row("receiver not ready", func(_f: GameFlow, r: T.Recv, _x: Dictionary) -> void: r.is_ready = false))
	lines.append(_row("depart failed", func(_f: GameFlow, r: T.Recv, _x: Dictionary) -> void: r.ok = false))
	lines.append(_row("other trip receipt", func(_f: GameFlow, r: T.Recv, _x: Dictionary) -> void: r.trip = "S1#9"))
	lines.append(_row("write failed", func(_f: GameFlow, _r: T.Recv, x: Dictionary) -> void: x["writer"] = func() -> bool: return false))
	lines.append(_row("other save", func(_f: GameFlow, _r: T.Recv, x: Dictionary) -> void: x["save"] = "slot2"))
	lines.append(_row("hungry", func(_f: GameFlow, _r: T.Recv, x: Dictionary) -> void: x["hungry"] = true))
	return "\n".join(lines) + "\n"
