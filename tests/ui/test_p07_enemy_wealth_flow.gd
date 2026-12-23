## P07-L1-14 敌人身家 · 地图浮窗（Godot 4.7.1，正式流程：种子 38 出发，中英文）：
## 悬停有敌人的战斗点：敌人信息下、行动代价上多一行「敌人身家 金币 N」（金币是图）；有修正时写预计到手与三个数；
## 旧摘要（地图日志「打 …」那一行的出处）同一份基础额；悬停 20 次钱包、倒计时、随机流、物品编号、存档都不动；
## 非战斗点、打过的点没有这一行，也不多一个空行；候选开关关着：浮窗和旧摘要与开之前一字不差。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const W := preload("res://core/run/p07/p07_enemy_wealth.gd")
const PREFIX := "p07_enemy_wealth"


## 离脚下最近、看得见敌情的战斗点
static func _foe(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if NodeTooltip.category_of(n) == "battle" and EnemyKit.has_enemy(n.content) and run.intel_visible(id) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]):
				best = id
	return best


static func _file(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "<none>"


static func _go(t: TestCase, root: Window, prefix: String, lang: String, on: bool) -> Dictionary:
	var g := Formal.game(root, prefix)
	var flow: GameFlow = g.flow
	if lang != "":
		UiText.lang = lang     # 游戏建好以后再切
	flow.settings.earth_trial = on
	flow.settings.p07_faith_runs = on
	flow.settings.p07_encounter = on
	flow.settings.node_tooltips_preview = true
	var run := Formal.depart(g, 38)
	t.check(run != null and flow.pick_spawn(R.ROUTE["entry"]), "%s：出发（种子 38），站上出生点 %d" % [prefix, R.ROUTE["entry"]])
	return {"g": g, "flow": flow, "run": run, "map": g.base()}


static func frame_tooltip(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-14 · A1 地图浮窗（中、英）：战斗点多一行敌人身家，在敌人信息下、行动代价上；旧摘要同一份基础额；有修正写预计到手和三个数；悬停 20 次什么都不动")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		var d := _go(t, root, PREFIX + "_" + lang, lang, true)
		var run: RunState = d["run"]
		var map = d["map"]
		var flow: GameFlow = d["flow"]
		if run == null or map == null:
			R._free(d["g"])
			continue
		var id := _foe(run)
		t.check(id >= 0, "%s：图上有看得见敌情的战斗点" % lang)
		var w: Dictionary = map.enemy_wealth(id)
		var node := run.map.get_node(id)
		t.eq([w["state"], w["base"]], [W.EXPECTED, W.base_of(run, node)], "%s：可预计，基础额同打赢那一下" % lang)
		map._on_node_hovered(id)
		var tip: String = map.tooltip_text()
		var line: String = map.wealth_line(id)
		t.check(line != "" and tip.contains(line), "%s：浮窗里有这一行（%s）" % [lang, line])
		t.check(line.contains("[img=") and not line.contains("[coin="), "%s：金币换成了图" % lang)
		var head := NodeTooltip.text_for(run, run.chapter, node)
		var at := head.split("\n").size()     # 浮窗把样式码换成了颜色：按行数对位
		t.eq(tip.split("\n")[at] if tip.split("\n").size() > at else "", line, "%s：紧跟在敌人信息下（行动代价、地上物品在它后面）" % lang)
		t.check(map.enemy_preview(id).contains(UiText.t("map.enemy_reward") % int(w["base"])), "%s：旧摘要写同一份基础额" % lang)
		# 修正：军功 ×1.2、钱包对打赢的钱 +10%
		run.hooks.register(&"run_context", func() -> RunContext:
			var c := RunContext.new()
			c.battle_reward_mult = 1.2
			return c)
		run.wallet.bonus_pct = func(reason: StringName) -> float: return 10.0 if reason == &"battle" else 0.0
		w = map.enemy_wealth(id)
		var merit := int(roundf(int(w["base"]) * 1.2))
		t.eq([w["merit"], w["wallet"]], [merit, roundi(merit * 1.1)], "%s：两次取整" % lang)
		map._on_node_hovered(-1)
		map._on_node_hovered(id)
		tip = map.tooltip_text()
		t.check(tip.contains(W.tx("chain") % [int(w["base"]), merit, roundi(merit * 1.1)]), "%s：写三个数" % lang)
		var cd := CountdownModule.of(run)
		var before := [run.wallet.balance, cd.left() if cd != null else -1, JSON.stringify(run.rng.to_dict()), _file(flow.meta_path)]
		for _i in 20:
			map._on_node_hovered(-1)
			map._on_node_hovered(id)
		t.eq([run.wallet.balance, cd.left() if cd != null else -1, JSON.stringify(run.rng.to_dict()), _file(flow.meta_path)], before,
			"%s：悬停 20 次：钱包、倒计时、随机流、存档都没动" % lang)
		var uid0 := ItemInstance._next_uid
		for _i in 20:
			map.enemy_wealth(id)
			map.wealth_line(id)
		t.eq(ItemInstance._next_uid, uid0, "%s：身家这一行查 20 次不建物品（敌人信息那几行本来就会现建敌人背包，见简报）" % lang)
		t.eq(map.tooltip_text(), tip, "%s：每次是同一份" % lang)
		# 非战斗点、打过的点
		var other := -1
		for x in run.map.node_ids():
			if NodeTooltip.category_of(run.map.get_node(x)) != "battle":
				other = x
				break
		map._on_node_hovered(other)
		t.eq(map.wealth_line(other), "", "%s：非战斗点没有这一行" % lang)
		t.check(not map.tooltip_text().contains(W.tx("wealth").get_slice("%", 0)), "%s：浮窗里也没有" % lang)
		var keep_state := node.state
		node.state = MapNode.State.VISITED     # 构造：打过了
		map._on_node_hovered(-1)
		map._on_node_hovered(id)
		t.check(map.wealth_line(id) == "" and not map.tooltip_text().contains(W.tx("wealth").get_slice("%", 0)) and not map.tooltip_text().contains("\n\n"),
			"%s：打过的点撤下整行，不留空行" % lang)
		node.state = keep_state
		R._free(d["g"])
	UiText.lang = keep


static func frame_off(t: TestCase, root: Window) -> void:
	t.begin("LIVE-SIGHT-01 · 试用开关关着（普通玩家设置）：战斗点照样有敌人身家这一行；拨开关不改浮窗；旧摘要同一份基础额")
	var d := _go(t, root, PREFIX + "_off", "zh", false)
	var run: RunState = d["run"]
	var map = d["map"]
	if run == null or map == null:
		R._free(d["g"])
		return
	var id := _foe(run)
	map._on_node_hovered(id)
	var tip: String = map.tooltip_text()
	var node := run.map.get_node(id)
	var line: String = map.wealth_line(id)
	t.check(line != "" and tip.contains(line), "开关关着：浮窗里有这一行")
	var flow: GameFlow = d["flow"]
	flow.settings.earth_trial = true
	flow.settings.p07_faith_runs = true
	flow.settings.p07_encounter = true     # 拨别的试用开关：浮窗不变
	map._on_node_hovered(-1)
	map._on_node_hovered(id)
	t.eq(map.tooltip_text(), tip, "拨开试用开关再悬停：浮窗一字不差")
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_encounter = false
	var depth: float = EnemyPlacer.depths_of(run.map).get(id, 0.0)
	t.check(map.enemy_preview(id).contains(UiText.t("map.enemy_reward") % run.economy.battle_reward(int(node.content.get("strength", 0)), depth, run.chapter.difficulty)),
		"旧摘要照旧（经济规则现算）")
	R._free(d["g"])


static func frame_rehover(t: TestCase, root: Window) -> void:
	t.begin("LIVE-SIGHT-01 · QA-Enemy-Wealth-Refresh：同一点修正变了之后移开再悬停，浮窗显示完整链；修正撤掉再悬停回到基础额（中、英）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		var d := _go(t, root, PREFIX + "_re_" + lang, lang, false)
		var run: RunState = d["run"]
		var map = d["map"]
		if run == null or map == null:
			R._free(d["g"])
			continue
		var id := _foe(run)
		map._on_node_hovered(id)
		var w0: Dictionary = map.enemy_wealth(id)
		var base := int(w0["base"])
		t.eq(int(w0["wallet"]) if int(w0["wallet"]) > 0 else base, base, "%s 没修正：预计 = 基础 %d" % [lang, base])
		var keep: Callable = run.wallet.bonus_pct
		run.hooks.register(&"run_context", func() -> RunContext:
			var c := RunContext.new()
			c.battle_reward_mult = 1.2
			return c)
		run.wallet.bonus_pct = func(reason: StringName) -> float: return 10.0 if reason == &"battle" else 0.0
		var merit := int(roundf(base * 1.2))
		var got := roundi(merit * 1.1)
		for k in 3:
			map._on_node_hovered(-1)
			map._on_node_hovered(id)
			var tip: String = map.tooltip_text()
			t.check(tip.contains(str(base)) and tip.contains(str(merit)) and tip.contains(str(got)), "%s 第 %d 次重新悬停：%d → %d → %d 都在：%s" % [lang, k + 1, base, merit, got, tip.replace("\n", " | ")])
		t.eq(int(map.enemy_wealth(id)["wallet"]), got, "%s 预计到手 = %d" % [lang, got])
		run.hooks.register(&"run_context", run.buff_context)
		run.wallet.bonus_pct = keep
		map._on_node_hovered(-1)
		map._on_node_hovered(id)
		t.check(not map.tooltip_text().contains(str(got)) or got == base, "%s 修正撤掉：不留旧的预计数" % lang)
		R._free(d["g"])
	UiText.lang = was


#region A2 · 钉住后的只读敌盘
## 钉住地图浮窗，叫一次展开（帧测试不跑帧：手动走一帧）
## 返回 `{helper, grew}`：`grew` = 展开那一下物品编号涨了多少（悬停本身现建敌人信息的那一份不算在内）
static func _pin(map, id: int) -> Dictionary:
	map._on_node_hovered(-1)
	map._on_node_hovered(id)
	var tip: HoverTip = map.hover_tip()
	tip.pin(tip._panel)
	var helper := map.find_child("EnemyWealthPin", false, false) as P07EnemyWealthPin
	var uid0 := ItemInstance._next_uid
	helper._process(0.0)
	return {"helper": helper, "grew": ItemInstance._next_uid - uid0}


## 构造：把那个点的敌人棋盘改成 [param cells]（道具不动；摆不下的自己找空位）
static func _resize(run: RunState, id: int, cells: Vector2i) -> void:
	run.map.get_node(id).content["board"] = [cells.x, cells.y]


static func frame_pin_board(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-14 · A2 钉住才展开只读敌盘（中、英）：7×6、9×6 画在浮窗里（连外框 324×216 取小，居中），超宽转侧栏；看一眼不改物品编号；没钉住只有文字")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		var d := _go(t, root, PREFIX + "_pin_" + lang, lang, true)
		var run: RunState = d["run"]
		var map = d["map"]
		if run == null or map == null:
			R._free(d["g"])
			continue
		var id := _foe(run)
		var tip: HoverTip = map.hover_tip()
		map._on_node_hovered(id)
		var helper := map.find_child("EnemyWealthPin", false, false) as P07EnemyWealthPin
		helper._process(0.0)
		t.check(tip.extra_node() == null and not tip.is_pinned(), "%s：没钉住：只有文字（不画缩略图）" % lang)
		for cells in [Vector2i(7, 6), Vector2i(9, 6)]:
			_resize(run, id, cells)
			var pinned := _pin(map, id)
			helper = pinned["helper"]
			t.eq(int(pinned["grew"]), 0, "%s：%s：展开敌盘不改物品编号" % [lang, cells])
			var b := tip.extra_node() as P07EnemyWealthBoard
			t.check(b != null and b.view != null and b.view.inventory.size == cells, "%s：%s：钉住后浮窗里挂上只读敌盘" % [lang, cells])
			if b != null:
				var fit := P07EnemyWealth.board_fit(cells, P07EnemyWealthBoard.pad())
				t.eq([b.view.cell_px, (b.get_node("Area") as Control).custom_minimum_size], [fit["cell"], Vector2(324.0, (fit["size"] as Vector2).y)], "%s：%s：棋盘区 324 宽，格子连外框一起按 324×216 取小" % [lang, cells])
				t.check(BoardFrame.framed(b.view) and float(fit["cell"]) >= P07EnemyWealth.MIN_CELL, "%s：%s：有外框和格线，每格不小于 24" % [lang, cells])
				t.check(b.view.mouse_filter == Control.MOUSE_FILTER_IGNORE and not b.view.auto_tooltip and not b.insight.visible, "%s：%s：只看（不接鼠标、不出道具浮窗），侦察位空着藏起" % [lang, cells])
				t.eq(b.view.inventory.items().size(), EnemyKit.board_of(run.map.get_node(id).content, run.items).items().size(), "%s：%s：画的是节点内容那一份（件数同战前屏）" % [lang, cells])
			t.check(helper.side == null, "%s：%s：不进侧栏" % [lang, cells])
			if cells == Vector2i(7, 6):
				tip.refresh_text("x", null)
				helper._process(0.0)
				t.check(tip.extra_node() is P07EnemyWealthBoard and tip.text() != "x", "%s：浮窗的字被别处整段换掉：下一帧按这个点重画，敌盘挂回来" % lang)
			if cells == Vector2i(9, 6):
				tip._panel.position.y = map.get_viewport_rect().size.y - 40.0 - tip.global_position.y
				helper._process(0.0)
				t.check(helper.in_side() and tip.extra_node() == null and tip.is_pinned(), "%s：钉住的窗下半截出了屏：敌盘挪到侧栏，浮窗只留文字" % lang)
			tip.hide_tip()
			helper._process(0.0)
		_resize(run, id, Vector2i(16, 6))
		var wide := _pin(map, id)
		helper = wide["helper"]
		t.check(tip.extra_node() == null and helper.in_side() and helper.side.is_inside_tree(), "%s：16×6（每格不到 24）：浮窗里不画，挪到侧栏" % lang)
		var sv := helper.side.find_child("View", true, false) as InventoryView if helper.side != null else null
		t.check(sv != null and sv.cell_px >= P07EnemyWealth.MIN_CELL and BoardFrame.framed(sv), "%s：侧栏每格不小于 24（放不下横向滚动），有外框" % lang)
		t.eq(int(wide["grew"]), 0, "%s：侧栏也不改物品编号" % lang)
		tip.hide_tip()
		helper._process(0.0)
		t.check(helper.side == null, "%s：浮窗收了，侧栏一起收" % lang)
		R._free(d["g"])
	UiText.lang = keep


static func frame_pin_changes(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-14 · A2 钉住期间重算：加成变了改预计到手；退回（敌人仍在）身家与敌盘照留；打过了 / 敌情失效收掉整行和敌盘；开关关着钉住照样展开")
	var d := _go(t, root, PREFIX + "_pin_change", "zh", true)
	var run: RunState = d["run"]
	var map = d["map"]
	var flow: GameFlow = d["flow"]
	if run == null or map == null:
		R._free(d["g"])
		return
	var id := _foe(run)
	var tip: HoverTip = map.hover_tip()
	var helper: P07EnemyWealthPin = _pin(map, id)["helper"]
	var base := int(map.enemy_wealth(id)["base"])
	t.check(tip.extra_node() is P07EnemyWealthBoard and tip.text().contains(str(base)), "钉住：身家与敌盘都在")
	run.hooks.register(&"run_context", func() -> RunContext:
		var c := RunContext.new()
		c.battle_reward_mult = 1.2
		return c)
	helper._process(0.0)
	var merit := int(roundf(base * 1.2))
	t.check(tip.is_pinned() and tip.text().contains(W.tx("chain").get_slice("%", 0).strip_edges()) and tip.extra_node() is P07EnemyWealthBoard, "加成变了：钉住的窗原地重算（写三个数），敌盘照挂")
	t.eq(int(map.enemy_wealth(id)["wallet"]), merit, "预计到手 = 军功后")
	var keep_state := run.map.get_node(id).state
	run.map.get_node(id).state = MapNode.State.VISITED     # 构造：打赢了，只剩地面物
	helper._process(0.0)
	t.check(tip.is_pinned() and tip.extra_node() == null and not tip.text().contains(str(base) + "\n") and not tip.text().contains(W.tx("wealth").get_slice("%", 0)), "打过了：整行和敌盘收掉，浮窗只留这个点现在的文字")
	run.map.get_node(id).state = keep_state
	helper._process(0.0)
	t.check(tip.extra_node() is P07EnemyWealthBoard, "敌人还在（退回 / 逃跑后的样子：点没用过、内容不变）：身家与敌盘回来，同一份不重抽")
	var keep_diff := run.difficulty
	var dd := DifficultyDef.new() if run.difficulty == null else run.difficulty.duplicate() as DifficultyDef
	dd.intel_range = 1     # 构造：敌情只看得见一步内，且这一刻不再揭示
	run.difficulty = dd
	run.intel_seen.clear()
	run._intel_at = run.travel.current_id
	helper._process(0.0)
	t.check(tip.is_pinned() and tip.extra_node() == null and not tip.text().contains(W.tx("wealth").get_slice("%", 0)), "敌情失效：整行和敌盘收掉")
	run.difficulty = keep_diff
	run._intel_at = -2
	tip.hide_tip()
	helper._process(0.0)
	flow.settings.earth_trial = false
	flow.settings.p07_faith_runs = false
	flow.settings.p07_encounter = false
	helper = _pin(map, id)["helper"]
	t.check(tip.is_pinned() and tip.extra_node() is P07EnemyWealthBoard, "LIVE-SIGHT-01：试用开关关着，钉住照样展开敌盘")
	R._free(d["g"])
#endregion
