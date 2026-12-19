## MOD-475：规则构件四槽、合法性与编辑预览（只在内存与临时导入上下文里，不写正式资产）
extends RefCounted

const M := preload("res://core/run/mod_475/mod475_part_slots.gd")
const SINGLE := ["扳机", "节奏·冷却", "节奏·每次", "节奏·轮读", "费用·资源", "费用·限次", "检查·概率", "检查·资源条件", "效果"]
const SHOWN_ILLEGAL := ["两槽 扳机+节奏", "两槽 节奏+扳机（换序）", "两槽 效果+费用", "四槽", "四槽（倒序）", "缺 id", "效果多一个未知字段"]


static func _by_label(rows: Array) -> Dictionary:
	var out := {}
	for r in rows:
		out[r.label] = r
	return out


static func run_single_slots(t: TestCase) -> void:
	t.begin("MOD-475 · 四种单槽：导入通过、计数 1、首项 / 基类 / 预览与独立一致")
	var rows := _by_label(M.import_rows())
	for label in SINGLE:
		var r: Dictionary = rows[label]
		t.check(r.import_ok and r.own_legal and r.registered, label + "：导入通过、独立判合法、进了登记表")
		t.eq(r.filled, 1, label + "：filled 1")
		t.check(r.match and r.preview != "", label + "：part / root / 预览与独立一致且非空 " + r.preview)
	t.eq(rows["节奏·冷却"].root, "Cadence", "冷却接在节奏上")
	t.eq(rows["检查·概率"].root, "Cost", "检查与费用同在消耗槽")
	t.eq(rows["节奏·轮读"].preview, "每 2.0 秒", "轮读的预览只说总冷却")


static func run_empty_and_multi(t: TestCase) -> void:
	t.begin("MOD-475 · 全空、两槽、四槽、换赋值次序：取首项按固定槽序，导入报错仍登记")
	var rows := _by_label(M.import_rows())
	var none: Dictionary = rows["全空"]
	t.check(not none.import_ok and none.preview == "" and none.root == "" and none.filled == 0, "全空：报错、预览空、无基类")
	t.check(none.registered, "全空：报错了也进了登记表")
	for label in ["两槽 扳机+节奏", "两槽 节奏+扳机（换序）", "四槽", "四槽（倒序）"]:
		var r: Dictionary = rows[label]
		t.check(not r.import_ok and r.registered, label + "：报错但进了登记表")
		t.eq(r.part_slot, "trigger", label + "：首项是扳机（与键序无关）")
		t.check(r.match, label + "：预览 = 只留首项的副本的预览")
	t.eq(rows["四槽"].filled, 4, "四槽 filled 4")
	t.eq(rows["两槽 效果+费用"].part_slot, "cost", "效果写在前，首项仍是消耗")
	t.eq(rows["两槽 扳机+节奏"].preview, rows["两槽 节奏+扳机（换序）"].preview, "换序预览不变")
	t.eq(rows["四槽"].preview, rows["四槽（倒序）"].preview, "倒序预览不变")
	for r in M.memory_rows():
		t.check(r.match and r.part_slot == r.slots[0], r.label + "：内存赋值次序不影响首项")


static func run_counter_examples(t: TestCase) -> void:
	t.begin("MOD-475 · 非空预览但不合法的反例；放错基类 / 未知类型 / 构件套构件")
	var rows := M.import_rows()
	var got: Array = rows.filter(func(r: Dictionary) -> bool: return M.shown_but_illegal(r)).map(func(r: Dictionary) -> String: return r.label)
	t.eq(got, SHOWN_ILLEGAL, "预览非空但不合法的正好这些")
	var by := _by_label(rows)
	t.check(not by["缺 id"].registered, "缺 id 不进登记表")
	t.check(by["效果多一个未知字段"].own_legal and not by["效果多一个未知字段"].import_ok, "多字段：槽数合法、导入报错")
	for label in ["槽里放错基类", "槽里未知类型", "构件里引用构件"]:
		var r: Dictionary = by[label]
		t.check(not r.import_ok and r.filled == 0 and r.preview == "", label + "：槽被丢空、预览空")
		t.eq(r.errors.size(), 2, label + "：两条诊断（原因 + 填了 0 个）")


static func run_ref_illegal_part(t: TestCase) -> void:
	t.begin("MOD-475 · 两槽构件被引用：按首项基类放行，别的槽拒")
	var refs := M.ref_rows()
	t.check(refs[0].ok and refs[0].got == "on_schedule", "放进扳机：通过，只复制了扳机")
	t.check(not refs[1].ok and str(refs[1].errors).contains("Trigger"), "放进节奏：报类不对")


static func run_real_library(t: TestCase) -> void:
	t.begin("MOD-475 · 真实构件库（只读）：都正好一槽、一致；下拉顺序与预览重名")
	var real := M.real_rows()
	t.eq(real.size(), 18, "18 份")
	t.check(real.all(func(r: Dictionary) -> bool: return r.match and r.own_legal and r.preview != ""), "每份都一致、合法、预览非空")
	t.check(M.real_ids_match(), "与作者数据 id 一一对应")
	for o in M.order_rows():
		var a: Array = o.got.duplicate()
		a.sort()
		t.eq(a, o.sorted, String(o.root) + "：parts_for 不漏不多")
	for c in M.collision_rows():
		t.check(c.ok and c.same, c.label + "：都合法，预览相同 " + c.a)
