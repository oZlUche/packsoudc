## 111（作者定）：编辑器里字符串枚举是下拉（值仍是原字符串）；字段按别的字段的值显隐（`FIELD_WHEN`），切走后被藏起来的字段归默认。
## 作者 2026-11-30 删了信力等级：原来拿信仰加成的「方式」当例子，现在换成生长每阶的「锁什么」与增益的「可叠层」。
extends RefCounted


static func run_string_enum_options(t: TestCase) -> void:
	t.begin("111 · 字符串枚举的可选值原样给出（不当整数枚举解析）")
	var st := GrowthStage.new()
	var opts := ContentImporter._string_choices(st, "lock")
	t.eq(opts, ["none", "item", "bag"] as Array[String], "lock 三个选项，值是小写原文")
	t.eq(FieldText.enum_label("none"), "不锁", "下拉显示中文：不锁")
	t.eq(FieldText.enum_label("bag"), "连包一起锁", "连包一起锁")


static func run_field_visible(t: TestCase) -> void:
	t.begin("111 · 按别的字段显隐：不可叠层的增益不露每层秒数；没列进表的字段照常显示")
	var b := BuffDef.new()
	b.stackable = true
	t.check(ContentSchema.field_visible(b, "seconds_per_stack"), "可叠层：显示每层秒数")
	b.stackable = false
	t.check(not ContentSchema.field_visible(b, "seconds_per_stack"), "不可叠层：不显示每层秒数")
	t.check(ContentSchema.field_visible(b, "stackable"), "没列进表的字段照常显示")


static func run_faith_bonus_has_no_tiers(t: TestCase) -> void:
	t.begin("作者 2026-11-30 · 赐福效果不再分阶：没有 mode / tier / per_points / max_shares 字段；现有内容照常导入")
	var b := FaithBonus.new()
	for key in ["mode", "tier", "per_points", "max_shares"]:
		t.check(not (key in b), "FaithBonus 没有 %s" % key)
	var ctx := ContentImporter.Context.new()
	var hunt := load(ContentPaths.asset_file("faiths", "hunt")) as FaithDef
	if hunt != null:
		ctx.register_faith(hunt)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file("items", "blessed_longbow")))
	var ok_report := ImportReport.new()
	ContentImporter.import_item(data.duplicate(true), ctx, ok_report)
	t.check(ok_report.ok(), "原样的祝福长弓导得进来：%s" % ok_report.to_text())
	var empty := data.duplicate(true)
	(empty["faith_bonuses"] as Array).append({})
	var report := ImportReport.new()
	ContentImporter.import_item(empty, ctx, report)
	t.check(not report.ok(), "空的赐福效果报错")


static func _picker_in(row: Node) -> OptionButton:
	if row is OptionButton:
		return row
	for c in row.get_children():
		var got := _picker_in(c)
		if got != null:
			return got
	return null


static func frame_form_dropdown_and_hiding(t: TestCase, root: Window) -> void:
	t.begin("111 · 表单：字符串枚举是下拉，选中写回原字符串")
	var st := GrowthStage.new()
	st.lock = "item"
	var form := PropertyForm.create(st, UiPalette.cjk_font())
	root.add_child(form)
	t.check(form.row_visible("lock"), "锁什么那一行在")
	var picker := _picker_in(form._rows["lock"])
	t.not_null(picker, "是下拉框，不是输入框")
	if picker == null:
		form.queue_free()
		return
	t.eq(picker.item_count, 3, "三个选项")
	t.eq(picker.get_item_text(picker.selected), "锁这件", "选中的是「锁这件」")
	picker.item_selected.emit(2)
	t.eq(st.lock, "bag", "值写回原字符串 bag")
	form.queue_free()
