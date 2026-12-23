## P05-7 回退开关 · 铁匠铺入口：affix_rules.process_open 关掉的加工收起页签键；刷新关了但还有待选时照留（好结清），
## 结清后收起并回第一类；重开三个都回来。不加新字，其余页签不受影响
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const RU := preload("res://tests/ui/test_p05_refresh_ui.gd")
const B := preload("res://tests/run/test_p05_rollback.gd")


static func _shown(p) -> Array:
	return ["refresh", "fill", "transfer"].map(func(g: String) -> bool: return (p._group_keys[g] as Control).visible)


static func frame_rollback_entries(t: TestCase, root: Window) -> void:
	t.begin("P05-7 回退开关 · 铁匠铺：全开三个入口都在；全关但有待选只留刷新、点不开其余；结清后都收起、回第一类；重开都回来；配方页签照旧")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	var staff := RU._setup(f)
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	t.eq(_shown(p), [true, true, true], "全开：刷新、补一条、转移三个入口都在")
	var q := String(AffixRefresh.plan(f.meta, staff.uid, 2, f.items)["key"])
	t.eq(f.refresh_affix(staff.uid, 2, q), "", "开着时付一次刷新（留下待选）")
	var op := int(f.meta.process_pending.get("op", -1))
	ItemAffixes.set_rules_for_test(B._closed(["refresh", "fill", "transfer"]))
	p.rebuild()
	t.eq(_shown(p), [true, false, false], "全关、有待选：只留刷新（好结清），补一条、转移收起")
	p.show_group("fill")
	t.check(p.selected_group() != "fill", "点不开关着的补一条")
	p.show_group("refresh")
	t.eq(p.selected_group(), "refresh", "刷新页还能进")
	t.eq(f.choose_refresh(op, false), "", "留旧结清")
	p.rebuild()
	t.eq([_shown(p), p.selected_group()], [[false, false, false], SmithRecipeDef.GROUPS[0]], "结清后：三个入口都收起，正看的刷新页关了回第一类")
	t.check((p._group_keys[SmithRecipeDef.GROUPS[0]] as Control).visible and (p._group_keys["fletch"] as Control).visible, "配方页签、补箭照旧")
	B._reset()
	p.rebuild()
	t.eq(_shown(p), [true, true, true], "重开：三个都回来")
	s.queue_free()
	W178._cleanup()
