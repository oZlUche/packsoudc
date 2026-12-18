## MOD-115：仓库扩页效果关闭时逐页去留表，另给原 Mod103Effects.apply（直接按推导页数调原规则）的对照。
##
##     godot --headless --path . --script res://tools/mod_115_pages.gd -- --out [out.md]
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")
const P := preload("res://core/run/mod_115/mod115_pages.gd")
const Run := preload("res://core/run/mod_115/mod115_run.gd")
const T := preload("res://tests/run/test_mod_115_pages.gd")
const Support := preload("res://tests/run/flow_support.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


## 一个场景：在 [param f] 上按 [param cfg] 预览并调整，对照列在原样拷贝上跑原 apply
static func _row(f: GameFlow, name: String, cfg: Dictionary, ticket: Variant = null) -> String:
	var desk := Run.open(f, cfg)
	var got: Dictionary = desk.preview()
	var copy := MetaState.from_dict(f.meta.to_dict(), f.items, f.meta_rules)
	for id in f.meta.tech_levels:
		copy.tech_levels[id] = f.meta.tech_levels[id]
	copy.warehouse.set_page_count(f.meta.warehouse.page_count())
	E.apply(copy, E.derive(copy, f.tech_defs, K.snapshot(cfg)))
	var raw_after := copy.warehouse.page_count()
	var raw_same := P.layout(copy.warehouse) == P.layout(f.meta.warehouse)
	var lay := P.layout(f.meta.warehouse)
	var levels := E._plain(f.meta.tech_levels)
	var done: Dictionary = desk.adjust(got if ticket == null else ticket)
	return "| %s | %d | %d | %d | %s | %s | %d | %s | %s | %d | %s |" % [name, int(got["target"]), int(got["now"]), int(got["needed"]),
		",".join(PackedStringArray(T._states(got))), String(done["why"]) if String(done["why"]) != "" else "ok",
		f.meta.warehouse.page_count(), P.layout(f.meta.warehouse) == lay, E._plain(f.meta.tech_levels) == levels, raw_after, raw_same]


static func table() -> String:
	var c := TestSupport.load_content("free_mode")
	var lines: Array[String] = ["## levels", "", "`%s`，效果关 = `%s`" % [JSON.stringify(T.LEVELS), JSON.stringify(T.OFF)], "",
		"## pages", "", "| case | target | now | needed | states | adjust | after | layout same | levels same | raw apply pages | raw layout same |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	var f := T._flow(c, "tool")
	var a := T._put(f, 0, Vector2i(0, 0))
	var b := T._put(f, 2, Vector2i(1, 1))
	lines.append(_row(f, "last page used + middle gap", T.OFF))
	f.meta.warehouse.remove(b.uid)
	lines.append(_row(f, "last item moved away", T.OFF))
	lines.append(_row(f, "back on", {}))
	var old: Dictionary = Run.open(f, T.OFF).preview()
	var late := T._put(f, 2, Vector2i(3, 2))
	lines.append(_row(f, "old preview, item added after", T.OFF, old))
	lines.append(_row(f, "fresh preview after add", T.OFF))
	f.meta.warehouse.remove(late.uid)
	for i in 3:
		lines.append(_row(f, "toggle %d off" % i, T.OFF))
		lines.append(_row(f, "toggle %d on" % i, {}))
	lines.append("")
	lines.append("## save / load")
	lines.append("")
	lines.append("| round | loaded pages | layout same | adjust | after | layout same |")
	lines.append("|---|---|---|---|---|---|")
	T._put(f, 1, Vector2i(4, 3))
	var desk := Run.open(f, T.OFF)
	desk.adjust(desk.preview())
	var lay := P.layout(f.meta.warehouse)
	var m := f.meta
	for r in 2:
		var back := MetaState.from_dict(m.to_dict(), f.items, f.meta_rules, f.tech_defs)
		var loaded := back.warehouse.page_count()
		var same := P.layout(back.warehouse) == lay
		var done := P.adjust(back, f.tech_defs, K.snapshot(T.OFF), P.preview(back, f.tech_defs, K.snapshot(T.OFF)))
		lines.append("| %d | %d | %s | %s | %d | %s |" % [r + 1, loaded, same, String(done["why"]) if String(done["why"]) != "" else "ok",
			back.warehouse.page_count(), P.layout(back.warehouse) == lay])
		m = back
	lines.append("")
	lines.append("uids: a=%d (page %d)" % [a.uid, m.warehouse.page_of(a.uid) + 1])
	Support.cleanup(T.PREFIX + "tool")
	return "\n".join(lines) + "\n"
