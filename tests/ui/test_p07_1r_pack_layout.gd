## P07-1R 质变选牌时拿自己的背包试摆（docs/collaboration/推进/发布/P07-1R.md）：
## 真实新局（自由模式，种子 38，奉大地，大地试验开）→ 开局那次大地质变选牌 → 选牌框下单列「用背包试摆」
## → 开 1M 的试摆窗（模态）→ 窗开着时选牌、重选、跳过、禁用、退出键都不动选牌框 → 试两张牌、挪一件、撤销、返回
## → 回到原批次和原焦点，本局（扣次、已选、这一批、背包、编号、局内随机）、存档、全局随机都没动 → 正常选一张
## → 实战数（选完后本局按自己的背包算）与窗里「按原来的摆法」一致 → 同种子不开试摆的对照局：下一批和背包一样。
## 失效：本局有变化 → 窗关、还在同一页就刷新并写「请重新试摆」；选牌框收起 → 窗随页走、不回焦点；别的窗的旧回调不理。
## 不给入口：大地试验没开、不奉大地、普通选牌（那里是 1P 的借盾，两者不同现）。其余不开的情形（甄选、改信重选、兜底、没发牌、
## 这批没有大地牌）由 1M 的 why_not 判断，入口照它，1M 自己的测试逐条覆盖。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const T1P := preload("res://tests/ui/test_p07_1p_try_layout.gd")
const PREFIX := "p07_1r_layout"
const SEED := 38


## 真实新局到开局那次质变选牌，选牌框开着。返回 {g, flow, run, map, panel}
static func to_qual(root: Window, prefix: String = PREFIX, faith: StringName = TempLayers.EARTH, trial := true, lang := "") -> Dictionary:
	var g := Formal.game(root, prefix)
	if lang != "":
		UiText.lang = lang
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = trial
	Formal.open_temple(flow, faith)
	var run := _depart(g, faith)
	var out := {"g": g, "flow": flow, "run": run, "map": null, "panel": null}
	if run == null:
		return out
	if not flow.meta.coach_seen.has("level_pick"):
		flow.meta.coach_seen.append("level_pick")
	var map = g.base()
	map.show_level_pick()
	out["map"] = map
	out["panel"] = map.level_pick_panel()
	return out


## 和 [method Formal.depart] 一样像玩家那样出发（自由模式、种子 38、选神、把仓库装备拖进包），但不跳过开局那次质变选牌
static func _depart(g: Node, faith: StringName) -> RunState:
	var flow: GameFlow = g.flow
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.choose_scale(&"")
	setup.set_run_seed(SEED)
	if not setup.choose_god(faith):
		return null
	var stock: Array = flow.meta.warehouse.items().duplicate()
	stock.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for raw in stock:
		var inst := raw as ItemInstance
		if not inst.def.is_bag and not inst.def.is_bullion():
			setup.carry_in(inst.uid)
	if not Support.depart(setup) or flow.run == null:
		return null
	var map = g.base()
	if map != null and map.has_method("rules_open") and map.rules_open():
		map.close_rules()
	return flow.run


## 本局这一刻：扣次与已选、这一批、背包与地上、编号计数、局内随机
static func snapshot(run: RunState) -> String:
	var lv := LevelModule.of(run)
	var items: Array = []
	for inst: ItemInstance in run.board.items() + run.storage.items():
		items.append([inst.uid, String(inst.def.id), inst.origin, inst.rotation])
	return JSON.stringify([lv.to_dict(), items, ItemInstance._next_uid, run.rng.to_dict()])


static func _gone(n: Node) -> void:
	if n != null and is_instance_valid(n):
		n.free()


static func _esc(w: Window) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	w.call("_handle", ev)


## 每件装备的确定数（护甲、真实伤害）和随机增益层数（随机项只核条件：给不给、几层）
static func sure(eff: Dictionary) -> Dictionary:
	var out := {}
	for uid in (eff.get("per", {}) as Dictionary):
		var row: Dictionary = eff["per"][uid]
		out[int(uid)] = [int(row["armor"]), int(row["sky"]), int(row["boons"])]
	return out


static func frame_try_then_pick(t: TestCase, root: Window) -> void:
	t.begin("P07-1R · 开局大地质变 →「用背包试摆」→ 窗开着选牌框不动 → 试两张、挪一件、撤销、返回 → 本局与存档都没动 → 正常选一张，实战数同窗里，对照局一致")
	var o := to_qual(root)
	var flow: GameFlow = o["flow"]
	var run: RunState = o["run"]
	var panel: LevelPickPanel = o["panel"]
	t.check(run != null and panel != null, "到了开局那次选牌")
	if panel == null:
		R._free(o["g"])
		return
	var lv := LevelModule.of(run)
	var batch := lv.offer().duplicate()
	t.eq([String(run.chapter.id), String(run.character_id), SEED, bool(lv.current_pick().get("qual", false)), String(lv.god())],
		["free_mode", String(run.character_id), SEED, true, String(EarthPool.GOD)], "现场：自由模式、种子 38、奉大地、质变位")
	print("1R 现场 角色 %s 这一批 %s 背包 %s" % [run.character_id, batch, run.board.items().map(func(i: ItemInstance): return [String(i.def.id), i.uid, i.origin])])
	t.check(panel.layout_key.is_visible_in_tree() and not panel.layout_key.disabled, "选牌框下有「用背包试摆」")
	t.eq(panel.layout_key.text, LevelPickPanel.layout_tx("key"), "键上写「用背包试摆」")
	t.check(o["map"].earth_trial_box() == null, "这里没有 1P 的借盾（两者不同现）")
	t.check(panel.layout_key.get_parent() != panel._keys, "单列一行，不和重选那排挤在一起")
	t.check(flow.save(), "存一次")
	var disk := FileAccess.get_file_as_string(flow.save_path)
	var before := snapshot(run)
	var holder := Button.new()
	holder.focus_mode = Control.FOCUS_ALL
	panel.add_child(holder)
	holder.grab_focus()
	var hub := AudioHub.instance()     # 按键音效本就用全局随机挑文件：这一段静音，只量试摆本身
	var sound_on := hub != null and hub.enabled
	if hub != null:
		hub.enabled = false
	seed(3838)
	var r0 := randi()
	seed(3838)
	panel.layout_key.pressed.emit()
	var w := panel.layout_window
	t.check(w != null and w.visible and w.exclusive, "开出试摆窗（模态：底下点不到）")
	if w == null:
		R._free(o["g"])
		return
	t.check(panel.layout_key.disabled, "窗开着：入口键灰掉")
	t.eq(panel.open_layout(), w, "连开：不开第二扇")
	panel.choose(0)
	panel.reroll()
	panel.skip()
	panel.toggle_remove()
	t.eq([lv.pending(), lv.offer(), panel.removing], [1, batch, false], "窗开着：选牌、重选、跳过、禁用都不认")
	t.check(o["map"].escape() and o["map"].level_pick_open() and panel.layout_open(), "退出键归窗：选牌框不收")
	var cards := w.practice().cards
	t.check(cards.size() >= 2, "这一批至少两张大地牌：%s" % [cards])
	var first := w.look_card(cards[0])
	var seen := {cards[0]: first}
	t.check(not first.is_empty(), "试第一张")
	var second := w.look_card(cards[1])
	seen[cards[1]] = second
	t.check(not second.is_empty() and w.practice().shown == cards[1], "换第二张")
	var bd := w.practice().board
	var moved := -1
	for inst: ItemInstance in bd.items():
		if inst.def.is_bag or moved >= 0:
			continue
		var was := inst.origin
		for y in bd.size.y:
			for x in bd.size.x:
				if moved < 0 and Vector2i(x, y) != was and w.move_piece(inst.uid, Vector2i(x, y)):
					moved = inst.uid
	t.check(moved >= 0, "挪了一件")
	w._undo()
	t.eq(w.practice().board.to_dict(), w.practice().start.to_dict(), "撤销：回到原来的摆法")
	w.call("_begin", moved, Vector2i.ZERO, [] as Array[int])
	_esc(w)
	t.check(not w.is_closed() and w._uid == 0, "拖动中按退出键：先取消拖动，窗还在")
	_esc(w)
	t.check(panel.layout_window == null and w.is_closed() and w.gone_reason == "", "再按退出键：返回（只回一次）")
	_gone(w)
	t.eq(root.gui_get_focus_owner(), holder, "回到原焦点")
	t.check(o["map"].level_pick_open() and o["map"].level_pick_panel() == panel and lv.offer() == batch, "回到同一批牌")
	t.check(not panel.layout_key.disabled and panel._layout_note.text == LevelPickPanel.layout_tx("note"), "入口照旧可用，没有多余提示")
	t.eq(snapshot(run), before, "扣次、已选、这一批、背包与地上、编号、局内随机都没动")
	t.eq(randi(), r0, "全局随机流没动")
	if hub != null:
		hub.enabled = sound_on
	t.eq(FileAccess.get_file_as_string(flow.save_path), disk, "存档没动（不留试摆草稿）")
	# 正常选第二张
	var pick_at := batch.find(cards[1])
	panel.choose(pick_at)
	t.check(lv.has_card(cards[1]), "真的拿到了这张")
	var live := sure(P07EarthChoices.effects(lv, run.board))
	t.eq(live, sure(second["start"]["with"]), "实战数（本局按自己的背包）与窗里「按原来的摆法」一致：护甲、真实伤害一样，随机增益只核层数")
	var next := lv.offer().duplicate() if lv.pending() > 0 else []
	var after := snapshot(run)
	R._free(o["g"])
	Support.cleanup(PREFIX)
	# 对照局：同种子，不开试摆，选同一张
	var c := to_qual(root, PREFIX + "_c")
	var cl := LevelModule.of(c["run"])
	t.eq(cl.offer(), batch, "对照局：同一批")
	(c["panel"] as LevelPickPanel).choose(pick_at)
	t.eq(cl.offer().duplicate() if cl.pending() > 0 else [], next, "下一批一样")
	t.eq(snapshot(c["run"]), after, "扣次、已选、背包、编号、局内随机都和对照局一样")
	R._free(c["g"])
	Support.cleanup(PREFIX + "_c")


static func frame_stale_and_gates(t: TestCase, root: Window) -> void:
	t.begin("P07-1R · 本局有变化：窗关、同一页刷新并写「请重新试摆」；选牌框收起：窗随页走；旧回调不理；试验关、不奉大地、普通选牌都不给入口")
	var o := to_qual(root)
	var panel: LevelPickPanel = o["panel"]
	var run: RunState = o["run"]
	if panel == null:
		t.check(false, "到了开局那次选牌")
		R._free(o["g"])
		return
	var w := panel.open_layout()
	t.not_null(w, "开着试摆窗")
	var inst: ItemInstance = null
	for i: ItemInstance in run.board.items():
		if not i.def.is_bag:
			inst = i
			break
	run.board.remove(inst.uid)     # 本局的东西动了（比如别处的流程）
	t.check(w.is_closed() and w.gone_reason == P07EarthLayout.R_STALE and panel.layout_window == null, "本局有变化：窗立刻关")
	_gone(w)
	panel._layout_stale_check(run)     # 帧末那一下（延后调用）
	t.check(panel.layout_key.is_visible_in_tree() and panel._layout_note.text == LevelPickPanel.layout_tx("stale"), "还在同一页：按现在的数据刷新，写「牌或物品有变化，请重新试摆」")
	var w2 := panel.open_layout()
	t.check(w2 != null and panel._layout_note.text == LevelPickPanel.layout_tx("note"), "再进：按新现场开一扇，提示清掉")
	var other := P07EarthLayoutWindow.new()
	panel._layout_back(other, P07EarthLayout.R_STALE)
	t.check(panel.layout_window == w2 and not w2.is_closed(), "别的窗的旧回调：不理")
	other.free()
	var holder := Button.new()
	holder.focus_mode = Control.FOCUS_ALL
	root.add_child(holder)
	holder.grab_focus()
	w2._focus = holder
	var pick: Node = o["map"]._level_pick
	o["map"].close_level_pick()
	_gone(pick)     # 帧末释放选牌框
	t.check(not is_instance_valid(w2) or w2.is_closed(), "选牌框收起：窗随页走")
	t.check(LevelModule.of(run).pending() == 1, "没有替玩家选牌")
	holder.free()
	R._free(o["g"])
	Support.cleanup(PREFIX)
	# 试验没开
	var off := to_qual(root, PREFIX + "_off", TempLayers.EARTH, false)
	var p_off: LevelPickPanel = off["panel"]
	t.check(p_off != null and not p_off._layout_row.visible and p_off.layout_why() == "layout.off" and p_off.open_layout() == null, "大地试验没开：没有入口")
	R._free(off["g"])
	Support.cleanup(PREFIX + "_off")
	# 不奉大地
	var brute := to_qual(root, PREFIX + "_b", &"brute")
	var p_b: LevelPickPanel = brute["panel"]
	t.check(p_b != null and not p_b._layout_row.visible and p_b.layout_why() == P07EarthLayout.R_NOT_EARTH, "不奉大地：没有入口")
	R._free(brute["g"])
	Support.cleanup(PREFIX + "_b")
	# 普通选牌：那里是 1P 的借盾
	var n := T1P.to_offer(root, PREFIX + "_n")
	var p_n: LevelPickPanel = n["map"].level_pick_panel() if n["map"] != null else null
	t.check(p_n != null and n["box"] != null and not p_n._layout_row.visible and p_n.layout_why() == P07EarthLayout.R_NORMAL, "普通选牌：只有 1P 的借盾，没有本入口")
	R._free(n["g"])
	Support.cleanup(PREFIX + "_n")
