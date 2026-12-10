## 报告 428（v10.46 云测的改进建议，作者 2026-12-03 逐条选定）：
## 1 不许带入的章名牌上锁、悬浮列固定补给；3 容器里亮出来的、拾取后能合的标淡色小锤；4 角色横条头上一排特性徽记；
## 5 首次预设提示挂在预设牌旁边；6 搜索屏揭示没完只有【结束搜索】，完了换成【收起】—— 作者 12-10 反复搜索反馈：揭示完也只留【关闭】（回「再搜 / 走」）
extends RefCounted

const Slice := preload("res://tests/ui/test_slice_v614.gd")
const FusionTest := preload("res://tests/inventory/test_fusion_279.gd")
const ContainerPanel := preload("res://ui/game/container_screen.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")


static func _container_rig(root: Window, search: bool) -> Dictionary:
	var run := Slice._hint_run(true)
	var flow := GameFlow.new(run.items, run.enemies, run.sets, run.meta)
	flow.run = run
	flow.settings = GameSettings.new()
	var box := GridInventory.new(Vector2i(5, 4), 2, false)
	var session := SearchSession.new(MapNode.new(), SearchRules.new(), run.items, RandomNumberGenerator.new())
	session.haul_box = box
	FusionTest._put(run.board, run.items, &"knife", Vector2i.ZERO)
	var other := FusionTest._put(box, run.items, &"knife", Vector2i.ZERO)
	var screen = ContainerPanel.new()
	screen.flow = flow
	screen.font = UiPalette.cjk_font()
	root.add_child(screen)
	screen.open({"session": session} if search else {"container": box})
	return {"run": run, "screen": screen, "other": other}


static func frame_search_corner_and_pickup_fuse(t: TestCase, root: Window) -> void:
	t.begin("428 第 3、6 条 · 搜索屏：右上角只有【关闭】（揭示中、揭示完都是，作者 12-10：不然点不到「再搜一次」）；亮出来的匕首能和背包里那把合 → 淡色小锤 + 悬浮一行；没亮的不标")
	var rig := _container_rig(root, true)
	var screen = rig["screen"]
	var other: ItemInstance = rig["other"]
	t.check(not screen.search_done(), "前提：还在揭示")
	t.eq(screen.corner_button(), "close", "揭示中只有【结束搜索】")
	t.check(not screen.pickup_fuse().has(other.uid), "没亮的不标小锤")
	t.eq(rig["run"].meta.flag(&"guide_pickup_fuse"), 0, "未揭示不消耗拾取提示")
	var at: Vector2 = screen._close_btn.position
	screen.skip_reveal()
	t.check(screen.search_done(), "揭示完了")
	t.eq(rig["run"].meta.flag(&"guide_pickup_fuse"), 1, "首次可配对时提示拾取")
	t.eq(screen.corner_button(), "close", "揭示完还是【关闭】，不换成回地图的【收起】")
	t.is_null(screen._minimize_btn, "搜索屏没有【收起】")
	t.eq(screen._close_btn.position, at, "同一个位置")
	t.check(screen.pickup_fuse().has(other.uid), "亮出来能合：标了")
	t.check(String(screen.pickup_fuse().get(other.uid, "")).contains(Names.of_item(other)), "悬浮那一行写搭档的名字：%s" % str(screen.pickup_fuse()))
	var tip := ItemTooltip.describe_full(other, null, &"", "", String(screen.pickup_fuse()[other.uid]))
	var all := ""
	for k in tip:
		if tip[k] is String:
			all += String(tip[k])
	t.check(all.contains(UiText.t("fuse.pickup_hint").split("%s")[0]) and all.contains(Names.of_item(other)), "悬浮窗里有这一行")
	t.eq(int((rig["run"] as RunState).meta.flag(screen._inv.FLAG_FUSE_HINT)), 0, "首次合成教学没提前说")
	screen.quick_take(other.uid)
	t.check(not screen.pickup_fuse().has(other.uid), "拾取了：容器里不再标")
	screen.free()
	(rig["run"] as RunState).dispose()


static func frame_loot_corner_unchanged(t: TestCase, root: Window) -> void:
	t.begin("428 第 6 条 · 战利品屏不受影响：只有【收起】；亮了的同样标淡色小锤")
	var rig := _container_rig(root, false)
	var screen = rig["screen"]
	t.eq(screen.corner_button(), "minimize", "只有收起")
	screen.skip_reveal()
	t.check(screen.pickup_fuse().has((rig["other"] as ItemInstance).uid), "亮了：标小锤")
	t.eq(rig["run"].meta.flag(&"guide_pickup_fuse"), 1, "战利品也使用同一份拾取标记")
	screen.free()
	(rig["run"] as RunState).dispose()


static func frame_setup_lock_badges_hint(t: TestCase, root: Window) -> void:
	t.begin("428 第 1、4、5 条 · 出征：切片章名牌上锁、悬浮列补给；角色横条头上一排特性徽记；首次预设提示挂在预设牌下面")
	var game = Setup._game(root, "report_428_setup")
	var setup = game.base()
	var ch := Slice._slice()
	setup._chapters.append(ch)
	setup.choose_chapter(setup._chapters.size() - 1)
	var tip: String = setup.fixed_supply_tip(ch)
	t.check(tip != "", "不许带入：有悬浮")
	for id in ch.starting_items:
		t.check(tip.contains(Names.of(game.flow.items.get_def(id))), "列了%s：%s" % [id, tip])
	var open_ch: ChapterDef = null
	for c in setup._chapters:
		if (c as ChapterDef).allow_carry_in:
			open_ch = c
	if open_ch != null:
		t.eq(setup.fixed_supply_tip(open_ch), "", "能带入的章不上锁")
	setup._rebuild_map_list()
	var locked := 0
	for p in setup._map_list.get_children():
		if p is MapPlaque and (p as MapPlaque).locked:
			locked += 1
	t.eq(locked, 1, "只有切片那块名牌上锁")
	# 4：角色横条头
	var badges := setup.bar(setup.BAR_CHARACTER).summary.find_child("HeadBadges", true, false) as Control
	var ch_def: CharacterDef = setup.character()
	t.check(badges != null and badges.get_child_count() == ch_def.skill_entries().size(), "徽记一枚一项特性（%d）" % ch_def.skill_entries().size())
	if badges != null and badges.get_child_count() > 0:
		var b := badges.get_child(0) as Control
		t.check(b.tooltip_text.contains(String(ch_def.skill_entries()[0]["name"])), "停上去写名字和效果")
		t.eq(b.mouse_filter, Control.MOUSE_FILTER_PASS, "点一下照样展开横条")
	# 5：首次预设提示
	game.flow.meta.set_flag(setup.FLAG_PRESET_HINT, 0)
	setup.show_page(1)
	await_frames(root)
	var hint: Control = setup.preset_hint_box()
	t.check(hint != null and hint.visible, "第一次翻到配装页：预设提示出来")
	if hint != null:
		setup._place_preset_hint()
		var col: Rect2 = setup._preset_scroll.get_global_rect()
		t.check(hint.global_position.y >= col.end.y, "挂在预设牌那一列下面（不在屏顶压标题）")
		t.check(absf(hint.global_position.x + setup.PRESET_HINT_ARROW + 14.0 - col.get_center().x) <= 1.0, "箭头对着预设那一列")
		setup.choose_preset(0)
		t.check(not hint.visible, "选了预设就收")
	var tag := setup._preset_btns[1] as PresetTag
	tag.grab_focus()
	t.eq(root.gui_get_focus_owner(), tag, "配装牌可获焦")
	t.eq(setup.bias_tip_text(), tag.tooltip_text, "聚焦可读到当前预设的装备清单")
	for key in [KEY_ENTER, KEY_SPACE]:
		setup.choose_preset(-1)
		for down in [true, false]:
			var press := InputEventKey.new()
			press.keycode = key
			press.pressed = down
			root.push_input(press, true)
		t.eq(setup.preset_index, 0, "按确认选中第一套")
		t.eq(setup.page(), 1, "键盘选装备不意外翻页")
	game.queue_free()


static func await_frames(_root: Window) -> void:
	pass
