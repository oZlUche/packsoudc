## P07-L1-04 正式流程（Godot 4.7.1，安德烈乌斯，正式游戏场景）：万神院到营地 → 出发页信仰横条里点「无信者」→ 出发 →
## 升到 6 级 → 地图上的选牌窗：2～6 级普通牌照原样 → 6 级质变位除了原通用回退，还摆谈判、讨个价两张专属牌，提示改写 →
## 点谈判：这一位用掉，窗关或接着出下一批 → 升到 12 级：只剩讨个价 → 选通用牌不补发。
## 对照：出发前没点「无信者」的同一路线，6 级位只有原通用回退和原提示。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const PREFIX := "p07_faithless_run"
const SEED := 38
const CS := preload("res://tests/run/test_character_skills.gd")


static func _free(g: Node) -> void:
	if is_instance_valid(g):
		g.free()
	GameScreen._duel_min = Vector2.ZERO
	HeartBreak.owed = 0


## 正式场景出发：[param faithless] = 出发页信仰横条里点「无信者」（[method SetupScreen.choose_god] 走的是同一处）
static func _depart(root: Window, faithless: bool) -> Node:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	var fac := Pantheon.faction()
	if fac != null:
		flow.meta.commissions.arrived[String(fac.id)] = 1
	if faithless:
		flow.new_run()
		var setup = g.base()
		if not setup.choose_god(&""):
			return g
	Formal.depart(g, SEED)
	return g


static func _to_level(lv: LevelModule, to: int) -> void:
	var need := float(lv.rules().total_for(to)) - lv.xp
	if need > 0.0:
		lv.gain(need / lv.mult() + 0.001, &"test")


## 在选牌窗里点第一张通用牌，直到这一批是质变位（或窗收了）
static func _past_normals(panel: LevelPickPanel) -> int:
	var n := 0
	for _i in 40:
		if panel == null or not is_instance_valid(panel) or panel.level.pending() <= 0:
			break
		if bool(panel.level.current_pick().get("qual", false)):
			break
		panel.choose(0)
		n += 1
	return n


static func _own(panel: LevelPickPanel) -> Array[String]:
	var out: Array[String] = []
	for i in panel._pages.get_child_count():
		panel._select_page(i)
		var here := panel.find_children("Own_*", "Button", true, false)
		if here.size() > 4:
			return ["一页超过四张"]
		for c in here:
			out.append(String(c.name).trim_prefix("Own_"))
	panel._select_page(0)
	return out


## 翻到有这张专属牌的那一页，返回它的键；没有 = null
static func _own_key(panel: LevelPickPanel, cid: String) -> Button:
	for i in panel._pages.get_child_count():
		panel._select_page(i)
		var key := panel.find_child("Own_" + cid, true, false) as Button
		if key != null:
			return key
	return null


static func _note(panel: LevelPickPanel) -> String:
	var parts: Array[String] = []
	for l in panel.find_children("*", "Label", true, false):
		parts.append((l as Label).text)
	return " | ".join(parts)


static func frame_slot(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-04 · 正式场景：出发页点「无信者」→ 6 级质变位的选牌窗多摆十张专属牌 → 点谈判占这一位 → 12 级剩九张，选通用牌不补发")
	var g := _depart(root, true)
	var flow: GameFlow = g.flow
	var run := flow.run
	t.not_null(run, "出发")
	if run == null:
		_free(g)
		return
	t.eq([flow.meta.flag(P07FaithlessRun.FLAG), run.character_id, run.selected_faith], [1, &"andreus", &""], "点了「无信者」：旗子立着，安德烈乌斯不奉神出发")
	t.eq(P07FaithlessRun.why(run), "", "出征身份：明确无信")
	var lv := LevelModule.of(run)
	_to_level(lv, 6)
	var map = g.base()
	t.check(map.show_level_pick(), "地图上开选牌窗")
	var panel: LevelPickPanel = map.level_pick_panel()
	var normals := _past_normals(panel)
	t.check(normals >= 1, "2～6 级普通牌照原样选了 %d 张" % normals)
	panel = map.level_pick_panel()
	t.not_null(panel, "窗还开着，到了 6 级质变位")
	if panel == null:
		_free(g)
		return
	t.eq(_own(panel), P07AndreusTen.LIVE.filter(func(c: String) -> bool: return not P07AndreusTen.AFTER.has(c)), "十张专属牌都摆出来")
	t.eq(panel.offered().size(), lv.rules().choices, "原通用回退照摆")
	t.check(_note(panel).contains(P07FaithlessRun.tx("note_slot")), "提示改成：选一张专属牌，或照原样选一张通用牌")
	var own_card := _own_key(panel, "01P2")
	t.check(own_card != null and (own_card.find_child("Title", true, false) as Label).text == P07FaithlessRun.card_name("01P2"), "牌名：谈判")
	var left := lv.pending()
	own_card.pressed.emit()
	t.eq([P07FaithlessRun.chosen(run), lv.pending()], [["01P2"] as Array[String], left - 1], "点谈判：拿到，占掉这一位")
	t.check(map.level_pick_panel() == null or _own(map.level_pick_panel()).is_empty(), "这一位过了：不再摆专属牌")
	if map.level_pick_open():
		map.close_level_pick()
	_to_level(lv, 12)
	t.check(map.show_level_pick(), "12 级再开选牌窗")
	panel = map.level_pick_panel()
	_past_normals(panel)
	panel = map.level_pick_panel()
	t.eq(_own(panel), P07AndreusTen.LIVE.filter(func(c: String) -> bool: return c != "01P2" and not P07AndreusTen.AFTER.has(c)), "12 级：拿走谈判后剩九张")
	panel.choose(0)
	t.eq(P07FaithlessRun.slots(run).map(func(r): return [int(r["level"]), String(r["took"]) == "01P2", bool(r["card"])]),
		[[6, true, true], [12, false, false]], "12 级选通用牌：记一笔，不补发")
	_free(g)


static func frame_control(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-04 · 对照：出发前没点「无信者」（字段默认空），6 级质变位只有原通用回退和原提示")
	var g := _depart(root, false)
	var flow: GameFlow = g.flow
	var run := flow.run
	t.not_null(run, "出发")
	if run == null:
		_free(g)
		return
	t.eq([run.selected_faith, P07FaithlessRun.why(run)], [&"", P07FaithlessChoice.F_UNDECLARED], "不奉神但没明确选：不算无信")
	_to_level(LevelModule.of(run), 6)
	var map = g.base()
	map.show_level_pick()
	_past_normals(map.level_pick_panel())
	var panel: LevelPickPanel = map.level_pick_panel()
	t.not_null(panel, "到了 6 级质变位")
	if panel != null:
		t.eq(_own(panel), [] as Array[String], "不摆专属牌")
		t.check(_note(panel).contains(UiText.t("level.qual_faithless")), "原提示：无信者多选一张通用牌")
	_free(g)


## Take [param cards] on the real slots 6, 12, ... (through the panel's own key), then lose a fight: the ransom screen
static func _to_ransom(g: Node, cards: Array, price: int = 0) -> Node:
	var flow: GameFlow = g.flow
	var run := flow.run
	var map = g.base()
	var lv := LevelModule.of(run)
	var at := 6
	for cid in cards:
		_to_level(lv, at)
		if not map.level_pick_open():
			map.show_level_pick()
		_past_normals(map.level_pick_panel())
		var key = _own_key(map.level_pick_panel(), String(cid)) if map.level_pick_panel() != null else null
		if key != null:
			key.pressed.emit()
		at += 6
	if map.level_pick_open():
		map.close_level_pick()
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(run.map.entry_ids[0])
	run.wallet.earn(1000)
	run.hooks.register(&"battle_player_spec", Callable())     # 开战走 battle_player_spec：撤掉，回落到下面测试控制的 player_spec
	run.hooks.register(&"player_spec", func() -> CombatantSpec: return BattleCompiler.compile_board(null))
	var node := CS._battle_node(run)
	run.events.pending_battle = {"node": node.id, "type": "battle", "content": node.content.duplicate(true), "kind": "node"}
	flow.start_battle()
	if price > 0 and not run.events.pending_ransom.is_empty():
		run.events.pending_ransom["price"] = price     # 测试控制：原总报价按刀的估价定（卡上的口径不变）
	flow.resume()
	return g.overlay()


static func _lines(scr) -> Array[String]:
	var out: Array[String] = []
	if scr.deal_panel() == null:
		return out
	for l in scr.deal_panel().find_children("DealLine*", "Label", true, false):
		out.append((l as Label).text)
	return out


static func frame_ransom(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-04 · 求饶天平：持谈判 + 讨个价，天平左边列原总报价、托盘、谈判多抵、偷袭前后、还需补；开讨个价后再补的少了；成交只付剩余、扣 1 次偷袭")
	var g := _depart(root, true)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		_free(g)
		return
	var scr = _to_ransom(g, ["01P2", "01S2"])
	t.eq(P07FaithlessRun.chosen(run), ["01P2", "01S2"] as Array[String], "选牌窗里拿了谈判（6 级）、讨个价（12 级）")
	t.check(scr != null and scr.screen == GameFlow.Screen.RANSOM and scr.deal_panel() != null, "打输了：天平窗，左边多一栏")
	if scr == null or scr.deal_panel() == null:
		_free(g)
		return
	var price: int = scr.price()
	t.eq(_lines(scr)[0], P07FaithlessRun.tx("d_price") % price, "第一行：原总报价 %d" % price)
	var knife := ItemInstance.create(run.items.get_def(&"knife"))
	run.board.try_add(knife, true)
	t.check(scr.offer(knife.uid), "刀放上托盘")
	var q: Dictionary = scr.deal_quote()
	t.check(_lines(scr).has(P07FaithlessRun.tx("d_neg") % [Names.of(knife.def), int(q["neg_extra"])]) or _lines(scr).any(func(l): return String(l).begins_with(P07FaithlessRun.tx("d_neg") % [Names.of(knife.def), int(q["neg_extra"])])),
		"谈判：【刀】多抵 %d" % int(q["neg_extra"]))
	t.eq(scr.weight() + int(q["credit"]), scr.scale_widget().left, "左盘 = 托盘 + 金币 + 多抵")
	var key: Button = scr.haggle_button()
	t.check(key != null and not key.disabled, "讨个价的键可以按")
	var save := P07FaithlessRun.saving(run, scr.tray().items())
	t.eq((scr.deal_panel().find_child("HaggleLine", true, false) as Label).text, P07FaithlessRun.tx("d_haggle_save") % save, "说明：用 1 次偷袭，少付 %d 金" % save)
	var before := int(q["due"])
	key.pressed.emit()
	var q2: Dictionary = scr.deal_quote()
	t.eq([scr.haggle_on, before - int(q2["due"])], [true, save], "开讨个价：还需补的少了 %d" % save)
	t.check(_lines(scr).has(P07FaithlessRun.tx("d_ambush") % [int(q2["ambush"]), int(q2["ambush"]) - 1]), "偷袭 %d → 成交后 %d" % [int(q2["ambush"]), int(q2["ambush"]) - 1])
	scr.set_coins(int(q2["due"]))
	var m0 := run.wallet.balance
	var a0 := run.skills.uses_of(&"ambush")
	t.eq(scr.pay(), "", "成交")
	t.eq([m0 - run.wallet.balance, a0 - run.skills.uses_of(&"ambush"), run.events.pending_ransom.is_empty()], [int(q2["due"]), 1, true], "只付还需补的、扣 1 次偷袭、天平了结")
	_free(g)


static func frame_ransom_auto_off(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-04 · 换物自动关：讨个价开着，托盘再加东西到抵足 → 自动关（不交偷袭），取下也不自己再开；对照：没明确无信的安德烈乌斯天平没有这一栏")
	var g := _depart(root, true)
	var v: int = g.flow.run.events.ransom_value_of(ItemInstance.create(g.flow.run.items.get_def(&"knife"))) if g.flow.run != null else 0
	var scr = _to_ransom(g, ["01P2", "01S2"], 2 * v + floori(v / 2.0))
	var run: RunState = g.flow.run
	if scr == null or scr.deal_panel() == null:
		t.check(false, "天平窗")
		_free(g)
		return
	var first := ItemInstance.create(run.items.get_def(&"knife"))
	run.board.try_add(first, true)
	scr.offer(first.uid)
	t.eq(scr.set_haggle(true), "", "原总报价 %d、托盘一把刀（%d）：讨个价能开" % [scr.price(), v])
	t.check(scr.haggle_on, "开着")
	var second := ItemInstance.create(run.items.get_def(&"knife"))
	run.board.try_add(second, true)
	scr.offer(second.uid)
	var added: Array[int] = [second.uid]
	t.eq([scr.haggle_on, (scr.deal_panel().find_child("HaggleLine", true, false) as Label).text], [false, P07FaithlessRun.tx("h_covered")], "抵足了：自动关，说明写「已抵足，无需讨价」")
	if not added.is_empty():
		scr.take_back(added[-1])
	t.check(not scr.haggle_on, "取下一件：不自己再开")
	_free(g)
	var h := _depart(root, false)
	var plain = _to_ransom(h, [])
	t.check(plain != null and plain.screen == GameFlow.Screen.RANSOM and plain.deal_panel() == null, "没明确无信：天平照原样，没有这一栏")
	_free(h)
