## 大地线 6 项实走（PR #3024，2026-12-23）：开发区打开「大地试摆入口」，一趟里把已接进游戏的 6 项逐个用鼠标点开。
## 底座 _base.gd 取自 verify-packsoudc（PR #1274，还没进主线），原样放在旁边。
##   VERIFY_SHOTS=<截图目录> xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --path . --script res://docs/reports/testing/evidence/2026-12-23-p07-earth-walk/walk.gd -- [zh|en] [small|medium|large]
## 每个入口都是真的鼠标点击（先看命中的是不是那颗键）。不是点出来的地方都打 VERIFY_DIRECT。
extends "res://docs/reports/testing/evidence/2026-12-23-p07-earth-walk/_base.gd"

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const T1R := preload("res://tests/ui/test_p07_1r_pack_layout.gd")
const PREFIX := "p07_earth_walk"

var lang := "zh"
var opened := {}
var run: RunState = null


## 没过就把当时的画面留下再退出
func expect(ok: bool, what: String) -> bool:
	if not ok:
		root.get_texture().get_image().save_png(OS.get_environment("VERIFY_SHOTS").path_join("FAIL.png"))
	return super(ok, what)


func direct(what: String) -> void:
	print("VERIFY_DIRECT ", what)


## 点控件：滚进视野、看鼠标底下是不是它，再走真实输入。命中别的控件 = 被挡住，算没点到
func tap(c: Control, what: String) -> bool:
	if c == null or not is_instance_valid(c) or not c.is_visible_in_tree():
		return expect(false, "%s：键在屏上" % what)
	var up: Node = c.get_parent()
	while up != null and not (up is Window):
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(c)
		up = up.get_parent()
	await settle(4)
	if c is BaseButton and (c as BaseButton).disabled:
		return expect(false, "%s：键是亮的" % what)
	var w := c.get_window()
	var pos := c.get_global_transform_with_canvas() * (c.size / 2)
	var to: Window = root if w.is_embedded() else w     # 嵌在主窗口里的子窗口：从主窗口进来，被别的窗盖住就点不到
	if to != w:
		pos += Vector2(w.position)
	var move := InputEventMouseMotion.new()
	move.position = pos
	move.global_position = pos
	to.push_input(move, true)
	await settle(2)
	var hit := w.gui_get_hovered_control()
	if not (hit == c or (hit != null and c.is_ancestor_of(hit))):
		return expect(false, "%s：鼠标底下是这颗键（实际 %s，位置 %s）" % [what, str(hit.get_path()) if hit != null else "空", pos])
	for down in [true, false]:
		mouse(to, pos, down)
	await settle(16)
	return expect(true, "点到了：%s" % what)


func mouse(w: Window, pos: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.global_position = pos
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	w.push_input(e, true)


func glide(w: Window, from: Vector2, to: Vector2) -> void:
	for i in range(1, 9):
		var m := InputEventMouseMotion.new()
		m.position = from.lerp(to, i / 8.0)
		m.global_position = m.position
		m.relative = (to - from) / 8.0
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		w.warp_mouse(m.position)     # 拖拽层看的是真实光标位置
		w.push_input(m, true)
		await process_frame


## 截当前最上面的窗（独立系统窗口单独截）
func shot(label: String, w: Window = null) -> void:
	await settle()
	await RenderingServer.frame_post_draw
	var from: Viewport = w if w != null and not w.is_embedded() else root
	var path := OS.get_environment("VERIFY_SHOTS").path_join(label + ".png")
	from.get_texture().get_image().save_png(path)
	print("VERIFY_SHOT ", label)


func by_text(host: Node, text: String) -> BaseButton:
	for b in host.find_children("*", "BaseButton", true, false):
		if (b as Control).is_visible_in_tree() and "text" in b and String(b.get("text")) == text:
			return b
	return null


## 新玩家的讲解挡着：一路点「知道了」看完
func coach_off() -> bool:
	for i in 12:
		var ok := by_text(root, UiText.t("coach.ok"))
		if ok == null:
			return true
		if not await tap(ok, "讲解 → 知道了"):
			return false
	return true


func mark(n: int, what: String) -> void:
	opened[n] = true
	print("VERIFY_OPENED ", n, " ", what)


func clear_picks() -> void:
	var map = game.base()
	if map.level_pick_open():
		map.close_level_pick()
	await settle(6)


## 走到最近的普通战斗点，点战前屏的开战旗，看到结束。返回战斗屏；没走到 null
func fight(tag: String):
	var ids := run.map.node_ids()
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in ids:
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	if best < 0:
		expect(false, "%s：图上还有普通战斗" % tag)
		return null
	direct("%s：走到战斗点 %d 用 step_to，不是点地图" % [tag, best])
	Support.walk_to(flow, best, GameFlow.Screen.PREBATTLE)
	await settle(20)
	if not expect(flow.screen == GameFlow.Screen.PREBATTLE, "%s：到了战前屏（现在 %d）" % [tag, flow.screen]):
		return null
	var pre = game.overlay()
	if not await coach_off():
		return null
	var flag: Control = pre.get("_start_btn")
	if not await tap(flag, tag + "：开战"):
		return null
	await settle(30)
	var s = game.overlay()
	if not expect(s != null and s.screen == GameFlow.Screen.BATTLE and s.view() != null, tag + "：进了战斗屏"):
		return null
	s.view().skip_to_end()     # 与点「跳到结尾」同一个方法
	await settle(150)
	return s


func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: lang = args[0]
	if args.size() > 1:
		UiTheme.pinned_text_size = StringName(args[1])
		UiTheme.set_text_size(StringName(args[1]))
	GameDirector.fades_allowed = false
	print("VERIFY_INFO lang=", lang, " size=", args[1] if args.size() > 1 else "medium", " embed=", root.gui_embed_subwindows)
	game = Formal.game(root, PREFIX)
	flow = game.flow
	UiText.lang = lang
	flow.settings.language = lang
	expect(not flow.settings.earth_trial, "新档里开关默认是关的")
	direct("开两座神殿、给万神院 50 声望（老玩家存档的前置）；跳过序章")
	Formal.open_temple(flow, &"brute")
	Formal.open_temple(flow, TempLayers.EARTH)
	flow.meta.commissions.rep[String(Pantheon.faction().id)] = 50
	for c in ["level_pick"]:
		if not flow.meta.coach_seen.has(c):
			flow.meta.coach_seen.append(c)
	flow.show_meta()
	await settle(30)
	if not await switch_on():
		return
	if not await item1():
		return
	if not await in_run():
		return
	print("VERIFY_RESULT opened=", opened.keys())
	if expect(opened.size() == 6, "6 项都打开了"):
		done()


func switch_on() -> bool:
	var camp = game.base()
	camp.show_tab("pantheon")
	await settle(20)
	if not expect(camp.pantheon_panel() != null and camp.pantheon_panel().find_child("EarthTrial", true, false) == null, "开关关着：万神院没有「免费试摆」"):
		return false
	await press_key(KEY_ESCAPE)     # 先回出征页
	await press_key(KEY_ESCAPE)
	if not expect(camp._sys_menu != null, "Esc 打开系统菜单"):
		return false
	if not await tap(camp._sys_menu.find_child("SystemSettings", true, false), "系统菜单 → 设置"):
		return false
	var b: Button = camp._sys_settings.get("_earth_trial_btn")
	if not await tap(b, "设置 → 开发 → 大地试摆入口"):
		return false
	await shot("00-switch")
	if not expect(flow.settings.earth_trial, "点一下开关就开了"):
		return false
	camp.close_system_settings()
	if camp._sys_menu != null:
		camp.toggle_system_menu()
	camp.show_tab("pantheon")
	camp.pantheon_panel().refresh()
	await settle(20)
	return true


func item1() -> bool:
	var pan = game.base().pantheon_panel()
	if not await tap(pan.find_child("EarthTrial", true, false), "万神院 → 免费试摆"):
		return false
	var w: EarthTrialWindow = null
	for n in root.find_children("*", "Window", true, false):
		if n is EarthTrialWindow:
			w = n
	if not expect(w != null and w.visible, "试摆窗开了"):
		return false
	await shot("1a-free-trial", w)
	if not await tap(w.pair_key, "试摆窗 → 再借一面盾"):
		return false
	if not expect(w.pair_window != null and w.pair_window.visible, "双盾窗开了"):
		return false
	await shot("1b-pair", w.pair_window)
	mark(1, "万神院免费试摆、再借一面盾")
	var p = w.pair_window
	p._close()
	await settle()
	if is_instance_valid(w):
		w._close()
	await settle()
	return true


func in_run() -> bool:
	run = T1R._depart(game, TempLayers.EARTH)
	await settle(40)
	if not expect(run != null and not run.earth_trial.is_empty(), "奉大地出发（种子 38）"):
		return false
	direct("出发页的选章、选神、带装备用方法做，不是逐个点")
	var map = game.base()
	map.show_level_pick()
	await settle(20)
	# 6 质变选牌用背包试摆
	var panel: LevelPickPanel = map.level_pick_panel()
	if not await tap(panel.layout_key, "开局质变选牌 → 用背包试摆"):
		return false
	if not expect(panel.layout_open(), "背包试摆窗开了"):
		return false
	await shot("6-pack-layout", panel.layout_window)
	mark(6, "质变选牌用背包试摆")
	if not await tap(panel.layout_window.back_key, "背包试摆 → 返回"):
		return false
	var lv := LevelModule.of(run)
	var at := lv.offer().find(&"god_earth_practice")
	panel.choose(at if at >= 0 else 1)
	await clear_picks()
	# 两件盾：真搜到，摆放用试摆工具
	direct("走到两个搜索点、搜索、把两面盾摆到位用方法做")
	flow.pick_spawn(int(R.ROUTE["entry"]))
	flow.step_to(int(R.ROUTE["source_node"]))
	var a: ItemInstance = R._search_for(flow, run, String(R.ROUTE["source"]))["item"]
	if not expect(a != null and R._place(run, a.uid, R.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)]), "搜到铆接护板并摆好"):
		return false
	Support.walk_to(flow, int(R.ROUTE["receiver_node"]), GameFlow.Screen.EVENT)
	var b: ItemInstance = R._search_for(flow, run, String(R.ROUTE["receiver"]))["item"]
	var c: Vector2i = R.ROUTE["receiver_at"]
	if not expect(b != null and R._place(run, b.uid, c, [c, c + Vector2i(1, 0), c + Vector2i(0, 1), c + Vector2i(1, 1)]), "搜到钢圆盾并摆好"):
		return false
	Support.settle(flow)
	await settle(30)
	if not await item5(a.uid):
		return false
	print("VERIFY_INFO 第一场前：等级 %d、欠选 %d" % [lv.level(), lv.pending()])
	# 2 战后显示守护给了谁
	var s = await fight("第一场")
	if s == null:
		return false
	if not expect(s.view().earth_box() != null and s.view().earth_box().is_visible_in_tree(), "战后「继续」右边有大地守护那一块"):
		return false
	await shot("2-battle-facts")
	print("VERIFY_INFO 战后：", s.view().earth_box().find_children("Earth*", "Label", true, false).map(func(l): return l.text))
	mark(2, "战后显示守护给了谁")
	print("VERIFY_INFO 第一场后：等级 %d、欠选 %d" % [lv.level(), lv.pending()])
	Support.settle(flow)
	await settle(20)
	if not await item3(lv):
		return false
	# 接受后再打一场：发现
	s = await fight("第二场")
	if s == null:
		return false
	await shot("3b-first-share")
	print("VERIFY_INFO 第二场战后：", s.view().earth_box().find_children("Earth*", "Label", true, false).map(func(l): return l.text) if s.view().earth_box() != null else "无")
	Support.settle(flow)
	await settle(20)
	if not expect(bool(run.earth_trial.get("discovered", false)), "分担生效一次，本趟记下发现（离开这一局时才写进账号）"):
		return false
	if not await item4(lv):
		return false
	return await again()


## 5 地图背包拖盾：真按住、拖过去、看一行、拖回原位松手
func item5(uid: int) -> bool:
	if not await coach_off():
		return false
	game.base().toggle_bag()
	direct("开背包用 toggle_bag（和背包键同一个方法）")
	await settle(20)
	var panel = game.base().bag_panel()
	if not expect(panel != null, "地图背包开了"):
		return false
	var view: InventoryView = panel.board_view
	var it := run.board.get_item(uid)
	var from := view.get_global_transform_with_canvas() * (view.cell_origin_px(it.origin) + Vector2.ONE * view.cell_px * 0.5)
	var to := view.get_global_transform_with_canvas() * (view.cell_origin_px(it.origin + Vector2i(0, 1)) + Vector2.ONE * view.cell_px * 0.5)
	var w := view.get_window()
	var e := InputEventMouseMotion.new()
	e.position = from
	e.global_position = from
	w.warp_mouse(from)
	w.push_input(e, true)
	await settle(2)
	mouse(w, from, true)
	await glide(w, from, to)
	await settle(6)
	var drag: DragLayer = panel.drag_layer()
	print("VERIFY_INFO 拖动提示：", drag.drop_hint)
	if not expect(drag.is_dragging() and drag.drop_hint.contains("→"), "按住护板往下拖一格，提示写大地守护变化"):
		return false
	await shot("5-drag")
	await glide(w, to, from)
	mouse(w, from, false)
	await settle(10)
	if not expect(run.board.get_item(uid) != null and run.board.get_item(uid).origin == it.origin, "拖回原位松手，护板没动"):
		return false
	mark(5, "地图背包拖盾预览")
	game.base().toggle_bag()
	await settle(6)
	return true


## 3 选牌试用分担防护
func item3(lv: LevelModule) -> bool:
	if P07EarthTrial.window_of(lv) == "":
		direct("第一场打完还没升到普通选牌：用测试经验补到下一次普通选牌")
		R._to_normal_pick(lv)
	await clear_picks()
	if not await coach_off():
		return false
	var map = game.base()
	map.show_level_pick()
	await settle(20)
	var box: EarthTrialBox = map.earth_trial_box()
	if not expect(box != null, "普通选牌框下面有「分担防护」试用"):
		return false
	await shot("3a-offer")
	if not await tap(box.find_child("TrialTry", true, false), "先试摆"):
		return false
	if not expect(box.try_window != null, "借盾试摆窗开了"):
		return false
	await shot("3c-try", box.try_window)
	box.try_window._close()
	await settle(10)
	if not await tap(box.find_child("TrialAccept", true, false), "试用"):
		return false
	if not expect(P07EarthTrial.active(run), "本趟分担防护生效"):
		return false
	mark(3, "选牌试用分担防护")
	map.level_pick_panel().choose(0)
	await clear_picks()
	return true


func item4(lv: LevelModule) -> bool:
	var guard := 0
	while lv.pending() > 0 and guard < 10:
		guard += 1
		if P07EarthTrial.window_of(lv) != "" and flow.earth_trial_offer() != "":
			flow.earth_trial_answer(P07EarthTrial.window_of(lv), false)
		lv.pick(0)
	await clear_picks()
	direct("走到最近的休息点、选进神坛那一项用方法做")
	var best := -1
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"rest" and not n.is_visited() and dist.has(id) and (best < 0 or int(dist[id]) < int(dist[best])):
			best = id
	Support.walk_to(flow, best, GameFlow.Screen.EVENT)
	var def: EventDef = flow.last_payload.get("def", null)
	if def != null:
		for i in def.options.size():
			if (def.options[i] as EventOption).outcomes.any(func(o): return o is OpenAltar):
				flow.choose_event(i)
				break
	guard = 0
	while GameFlow.is_overlay(flow.screen) and flow.screen != GameFlow.Screen.ALTAR and guard < 6:
		guard += 1
		flow.resume()
	await settle(30)
	if not expect(flow.screen == GameFlow.Screen.ALTAR, "进了神坛（现在 %d）" % flow.screen):
		return false
	var s = game.overlay()
	var pick: OptionButton = s.find_child("ConvertPick", true, false)
	direct("神坛的改信对象下拉框用 select 选蛮神")
	pick.select((pick.get_meta("options") as Array).find(&"brute"))
	pick.item_selected.emit(pick.selected)
	await settle()
	if not await tap(s.find_child("Convert", true, false), "神坛 → 查看改信"):
		return false
	var p: P07AltarPreview = s.altar_preview()
	if not expect(p != null and run.active_faith_id() == TempLayers.EARTH, "预览开了，还没改信"):
		return false
	await shot("4-convert-preview")
	mark(4, "神坛改信预览")
	if not await tap(p.get("_cancel"), "预览 → 取消"):
		return false
	return expect(run.active_faith_id() == TempLayers.EARTH, "取消后仍奉大地")


## 跨局发现：撤离 → 万神院那一行 → 打开 → 下一趟的选牌给「选用」
func again() -> bool:
	run.force_extract()
	direct("撤离用 force_extract，不走到撤离点")
	Support.settle(flow)
	flow.resume()
	flow.show_meta()
	await settle(30)
	game.base().show_tab("pantheon")
	await settle(20)
	var news: Node = game.base().find_child("Arrival", true, false)     # 「万神院来了」那一页
	if news != null and not await tap(news.find_children("*", "BaseButton", true, false).front(), "万神院到营地的说明 → 知道了"):
		return false
	var pan = game.base().pantheon_panel()
	var row: Control = pan.find_child("EarthMemory", true, false)
	if not expect(row != null, "万神院出现「已发现」那一行"):
		return false
	if not await tap(row.find_child("Join", true, false), "打开「奉大地时在选牌处给出」"):
		return false
	if not expect(P07EarthMemory.prefer(flow.meta), "偏好记下了"):
		return false
	await shot("3d-memory")
	direct("第二趟用方法出发（种子 52），用测试经验升到普通选牌")
	run = Formal.depart(game, 52, &"", -1, TempLayers.EARTH)
	R._to_normal_pick(LevelModule.of(run))
	await clear_picks()
	game.base().show_level_pick()
	await settle(20)
	var box: EarthTrialBox = game.base().earth_trial_box()
	await shot("3e-next-run")
	return expect(box != null and flow.earth_trial_again() and not P07EarthTrial.active(run), "下一趟普通选牌给「选用」提议，不自动生效")
