## QA-Entrust-Coverage#main416（MOD-416 P2）：难度 mechanics 是 Array[RunMechanic]，下拉只列继承 RunMechanic 的类型；
## 从真实下拉逐项添加都成功（类型对、数组 0 → 1、不报错），普通 RunModule 字段照旧列全部模块，旧别名表不动
extends RefCounted


static func _adder(form: Node) -> OptionButton:
	for n in form.find_children("*", "OptionButton", true, false):
		var ob := n as OptionButton
		for i in ob.item_count:
			if ob.get_item_tooltip(i) == "erosion":
				return ob
	return null


static func _add_button(ob: OptionButton) -> Button:
	for c in ob.get_parent().get_children():
		if c is Button and (c as Button).text == "+ 添加":
			return c
	return null


static func run_schema(t: TestCase) -> void:
	t.begin("qa-416 · 候选类型按声明基类筛：RunMechanic 只剩继承它的；RunModule 照旧全列；别名表不裁")
	var all := ContentRegistries.type_names(&"run_module")
	t.eq(ContentRegistries.type_names(&"run_mechanic"), all, "run_mechanic 别名表没被裁（仍是全部模块）")
	var mech := ContentSchema.available_types(&"RunMechanic")
	var want: Array[StringName] = []
	for n in all:
		var inst := ContentRegistries.instantiate(&"run_module", n)
		if inst is RunMechanic:
			want.append(n)
	want.sort()
	t.eq(mech, want, "RunMechanic 候选 = 注册表里实际继承 RunMechanic 的（按实例判定，不写死名单）")
	t.check(mech.has(&"erosion") and mech.has(&"hunters"), "现有内容：erosion、hunters 在列")
	for n in [&"safe", &"node_storage", &"countdown", &"crafting", &"altar", &"buff", &"belt", &"wear", &"growth", &"honor"]:
		if all.has(n):
			t.check(not mech.has(n), "%s 不再误列" % n)
			t.eq(ContentSchema.make(&"RunMechanic", n), null, "%s 按 RunMechanic 造不出来" % n)
	var mods := ContentSchema.available_types(&"RunModule")
	t.eq(mods.size(), all.size(), "RunModule 字段照旧列全部 %d 个模块" % all.size())
	for n in all:
		t.not_null(ContentSchema.make(&"RunModule", n), "RunModule 能造 %s" % n)
	t.eq(ContentSchema.available_types(&"Effect").size(), ContentRegistries.type_names(&"effect").size()
		+ ContentRegistries.type_names(&"loot_effect").size() + ContentRegistries.type_names(&"run_effect").size(),
		"多表共用的 Effect 候选不变")


static func frame_run_dropdown(t: TestCase, root: Window) -> void:
	t.begin("qa-416 · 难度编辑器真实下拉：逐项添加，类型对、数组 0 → 1、重读一致")
	var probe := PropertyForm.create(DifficultyDef.new(), null)
	root.add_child(probe)
	var ob := _adder(probe)
	t.not_null(ob, "mechanics 有「添加」下拉")
	if ob == null:
		probe.queue_free()
		return
	var listed: Array[StringName] = []
	for i in ob.item_count:
		listed.append(StringName(ob.get_item_tooltip(i)))
	t.eq(listed, ContentSchema.available_types(&"RunMechanic"), "下拉只列兼容类型")
	probe.queue_free()
	for i in listed.size():
		var def := DifficultyDef.new()
		var form := PropertyForm.create(def, null)
		root.add_child(form)
		var pick := _adder(form)
		var add := _add_button(pick) if pick != null else null
		t.not_null(add, "%s：有「+ 添加」" % listed[i])
		if add != null:
			pick.select(i)
			add.pressed.emit()
		t.eq(def.mechanics.size(), 1, "%s：数组 0 → 1" % listed[i])
		if def.mechanics.size() == 1:
			t.check(def.mechanics[0] is RunMechanic, "%s：元素是 RunMechanic" % listed[i])
			t.eq(ContentSchema.registry_name_of(def.mechanics[0]), listed[i], "%s：加的就是选的那一种" % listed[i])
			var back := DifficultyDef.new()
			back.mechanics = def.mechanics.duplicate()
			t.eq(back.mechanics.size(), 1, "%s：赋给另一份定义仍是 1（类型化数组收得下）" % listed[i])
		form.queue_free()
