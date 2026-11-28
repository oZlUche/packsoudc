## 182（作者 2026-10-17 15:26）：出生点在开局第三页挑定 —— 纸上画这张图的几个入口，点一个才亮「出发」，直接从它开局；
## 作者 11-28：停到旗上出悬浮窗，点一下只选中（不放大、不弹大窗）；开局后另几个入口变普通搜索点
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func run_demote(t: TestCase) -> void:
	t.begin("182 · 挑定出生点：只留这一个入口，别的入口就地变搜索点（环与位置、边不动），路线只留这一条")
	var c := TestSupport.load_content()
	var ch: ChapterDef = c.chapter1
	t.not_null(ch, "有一章不止一个入口")
	if ch == null:
		return
	var g: MapGraph = ch.map_source.resolve(7, &"")
	var keep := g.entry_ids[1]
	var others := g.entry_ids.filter(func(id: int) -> bool: return id != keep)
	var edges_before := g.edges.size()
	var layout_before: Dictionary = g.get_node(others[0]).layout.duplicate(true)
	t.check(not g.demote_entries(-99), "不是入口：不改")
	t.check(g.demote_entries(keep), "挑定")
	t.eq(g.entry_ids, [keep] as Array[int], "入口只剩挑的那个")
	t.check(others.all(func(id: int) -> bool: return g.get_node(id).type == &"search"), "别的入口变普通搜索点")
	t.eq(g.get_node(keep).type, &"spawn", "挑的那个还是出生点")
	t.eq(g.edges.size(), edges_before, "边不动")
	t.eq(g.get_node(others[0]).layout, layout_before, "环与位置不动")
	t.eq(g.routes.size(), 1, "路线只留一条")
	if g.routes.size() == 1:
		t.eq(int(g.routes[0]["entry_id"]), keep, "就是这个入口的那条，在下标 0")

	# 开局直接站上去：begin(spawn_id) 之后不进挑出生点阶段
	var flow := Support.flow(c, "spawn182")
	var g1: MapGraph = ch.map_source.resolve(11, &"")
	var pick := g1.entry_ids[g1.entry_ids.size() - 1]
	var run := flow.begin(ch, null, 11, [] as Array[int], flow.characters_for(ch)[0] if not flow.characters_for(ch).is_empty() else null, [], null, &"", 0, pick)
	t.not_null(run, "开得了")
	if run != null:
		t.eq(run.phase, RunState.Phase.ON_MAP, "直接在图上")
		t.eq(run.travel.current_id, pick, "站在挑的出生点上")
		t.eq(run.map.entry_ids, [pick] as Array[int], "别的入口已经降成搜索点")
		var back := RunState.from_dict(run.to_dict(), ch, run.items, run.enemies)
		t.not_null(back, "读得回来")
		if back != null:
			t.eq(back.map.entry_ids, [pick] as Array[int], "存档里也是降过的图")
	Support.cleanup("spawn182")


static func frame_pick_on_page_3(t: TestCase, root: Window) -> void:
	t.begin("182 · 第三页：纸上画入口（位置与真图一致），没挑「出发」灰并写原因；停上去出悬浮窗（作者 11-28），点一下只选中；换图清零")
	var game = Setup._game(root, "setup182")
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = false
	var setup = game.base()
	setup.show_page(2)
	var pv: MapPreview = setup.preview()
	pv.size = Vector2(640, 600)
	pv.finish()
	var g: MapGraph = setup.preview_graph(setup.chapter(), setup.scale_id)
	t.not_null(g, "第三页按种子生成了这张图")
	if g == null:
		game.queue_free()
		return
	t.eq(pv.entry_ids(), g.entry_ids, "纸上的入口就是这张图的入口（%d 个）" % g.entry_ids.size())
	t.check(g.entry_ids.size() >= 2, "不止一个入口可挑")
	var outer := pv.ring_gap() * float(pv.levels)
	t.check(pv.entry_ids().all(func(id: int) -> bool: return absf(pv.entry_base(id).distance_to(pv.center()) - outer) < 1.0), "入口都落在最外一圈上")
	var lay := MapLayout.for_graph(g) as RingLayoutBase
	var canvas := Rect2(Vector2.ZERO, lay.canvas_size(g))
	var pos := lay.positions(g, canvas)
	var a: int = g.entry_ids[0]
	var b: int = g.entry_ids[1]
	var real_dir := ((pos[a] as Vector2) - canvas.get_center()).normalized()
	t.check(real_dir.dot((pv.entry_base(a) - pv.center()).normalized()) > 0.999, "方位和真图一致")
	t.eq(setup.spawn_id, -1, "进页没挑")
	t.check(setup.needs_spawn() and setup.can_depart() != "", "没挑：出发不了（%s）" % setup.can_depart())
	t.check(setup._enter_btn.disabled, "「出发」灰着")
	t.check(not setup.depart(), "硬出发也被拒")

	t.eq(setup._why.text, "先在地图上点一面旗，选出生点", "作者 11-28：「出发」上面写为什么灰着")
	t.check(setup._why.visible, "那一行看得见")
	t.check(pv.beckon, "没挑：旗都描淡金光")

	# 停上去（走真的输入）：出悬浮窗，不选中、不放大
	var move := InputEventMouseMotion.new()
	move.position = pv.entry_point(a)
	pv._gui_input(move)
	var tip: SpawnTip = setup.hint_card()
	t.check(tip.is_open() and tip.node_id == a, "停到旗上：出悬浮窗")
	t.eq(setup.spawn_id, -1, "停着只是看，不选中")
	t.eq(pv.view_zoom, 1.0, "不放大")
	var texts := tip.texts()
	var style := ""
	for r in g.routes:
		if int(r.get("entry_id", -1)) == a:
			style = String(r.get("style", ""))
	var rt := RouteStyle.player_text(StringName(style))
	t.check(not rt.is_empty(), "这条路线有给玩家的名字（%s）" % style)
	var dir: StringName = setup.spawn_biases().get(a, MaterialBias.NONE)
	if dir == MaterialBias.NONE:
		t.check(texts.has("出生点·" + String(rt.get("name", ""))), "标题「出生点·路线名」")
	else:
		t.check(texts.any(func(x: String) -> bool: return x.contains("这一局搜索更容易出")), "有偏向：写偏向那句")
	t.check(texts.has(String(rt.get("text", ""))), "路线特点那一句")
	t.check(not texts.any(func(x: String) -> bool: return x.contains("点别处") or x.contains("挑一个入口")), "旧的两句小字去掉")
	t.check(not texts.any(func(x: String) -> bool: return x.contains("风险")), "路线风险 / 收益跟着地图屏一起藏着")
	var flag_at := pv.get_global_transform() * pv.entry_point(a)
	var r_tip := tip.get_global_rect()
	t.check(r_tip.position.x > flag_at.x or r_tip.end.x < flag_at.x, "摆在旗旁边（不压着旗）")
	move.position = pv.center() + Vector2(3, 3)
	pv._gui_input(move)
	t.check(not tip.is_open(), "移开：收")

	# 点旗：只选中
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = pv.entry_point(a)
	pv._gui_input(click)
	t.eq(setup.spawn_id, a, "点旗 = 挑中")
	t.eq(pv.selected, a, "旗换选中态")
	t.check(not setup._enter_btn.disabled and setup.can_depart() == "", "「出发」亮了")
	t.eq(pv.view_zoom, 1.0, "地图不放大")
	t.eq(pv.view_shift, Vector2.ZERO, "地图不移动")
	t.check(not setup._why.visible, "原因那一行去掉")
	t.check(not pv.beckon, "其余旗的光收掉")

	setup.pick_spawn(b)
	t.eq(setup.spawn_id, b, "点另一面：换过去")
	click.position = pv.center() + Vector2(3, 3)
	pv._gui_input(click)
	t.eq(setup.spawn_id, b, "点空白不取消选中")

	# 手柄 / 键盘：焦点在预览上，左右换旗出悬浮窗，确认 = 挑它
	var right := InputEventAction.new()
	right.action = &"ui_right"
	right.pressed = true
	pv.grab_focus()
	if pv.has_focus():
		pv.set_hovered(-1)
		pv._gui_input(right)
		t.check(tip.is_open() and tip.node_id == pv.hovered and pv.hovered >= 0, "焦点换到旗上：出悬浮窗")
		var ok := InputEventAction.new()
		ok.action = &"ui_accept"
		ok.pressed = true
		var want := pv.hovered
		pv._gui_input(ok)
		t.eq(setup.spawn_id, want, "确认 = 挑它")
		pv.release_focus()
		t.check(not tip.is_open(), "焦点离开：收")
		setup.pick_spawn(b)

	setup.choose_difficulty(0)
	t.eq(setup.spawn_id, b, "换难度不动种子、不清选择")
	var other := -1
	for i in setup._chapters.size():
		if setup._chapters[i] != setup.chapter():
			other = i
	if other >= 0:
		setup.choose_chapter(other)
		t.eq(setup.spawn_id, -1, "换图：清零")
		t.check(setup._enter_btn.disabled or setup.preview().entries.is_empty(), "「出发」重新灰")
	setup.set_run_seed(setup.run_seed + 1)
	t.eq(setup.spawn_id, -1, "换种子：清零")

	# 出发：从挑的出生点开局，另几个入口降为搜索点
	var ids: Array[int] = setup.preview().entry_ids()
	if not ids.is_empty():
		var pick: int = ids[ids.size() - 1]
		setup.pick_spawn(pick)
		t.check(Support.depart(setup), "出发")
		t.eq(flow.run.phase, RunState.Phase.ON_MAP, "新局不进挑出生点阶段")
		t.eq(flow.run.travel.current_id, pick, "站在挑的出生点上")
		t.check(ids.all(func(id: int) -> bool: return id == pick or flow.run.map.get_node(id).type == &"search"), "另几个入口变成搜索点")
	game.queue_free()
	Support.cleanup("setup182")
