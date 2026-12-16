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
	t.begin("P07-L1-14 · 候选开关关着：同种子同一点的浮窗与旧摘要和没有这张卡时一样（没有敌人身家这一行）")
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
	t.eq(map.wealth_line(id), "", "没有这一行")
	t.check(not tip.contains(W.tx("wealth").get_slice("%", 0)), "浮窗里没有敌人身家")
	var flow: GameFlow = d["flow"]
	flow.settings.earth_trial = true     # 同一局同一点打开候选再悬停：只多身家这一行
	map._on_node_hovered(-1)
	map._on_node_hovered(id)
	var on_line: String = map.wealth_line(id)
	t.check(on_line != "" and map.tooltip_text().replace("\n" + on_line, "") == tip, "开候选的浮窗去掉身家这一行 = 关着时的浮窗（一字不差）")
	flow.settings.earth_trial = false
	var depth: float = EnemyPlacer.depths_of(run.map).get(id, 0.0)
	t.check(map.enemy_preview(id).contains(UiText.t("map.enemy_reward") % run.economy.battle_reward(int(node.content.get("strength", 0)), depth, run.chapter.difficulty)),
		"旧摘要照旧（经济规则现算）")
	R._free(d["g"])
