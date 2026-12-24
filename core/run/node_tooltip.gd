## 地图节点的浮窗文字（084，作者：鼠标移到节点上显示；第二章开放，所以是开关；内容能在默认 / 自定义之间切）。
##
## 一个点归到一个**类别**（[method category_of]）：用过的点一律 `visited`（已经没东西了），其余按类型。
## 模板从三处取，先到先得：节点内容 `tooltip`（这个点专有）→ 章节 `tooltip_texts[类别]`（`tooltip_mode == "custom"` 时）→ 内置 [constant DEFAULTS]
## （221 F1：[constant DEFAULTS] 是中文原文，按语言取用 [method default_for]，`UiText` 的 `node.tip.<类别>`）。
## 模板经 [TextTemplate] 渲染，战斗点常用 `{battle_data}`；全部键见 docs/text-placeholders.md。
## 纯逻辑：返回 BBCode 文字与要不要画对手的棋盘，画是地图屏的事
class_name NodeTooltip
extends RefCounted

const DEFAULTS := {
	"battle": "{c:danger}{enemy_name}{/c}\n生命 {enemy_hp}\n带着 {enemy_count} 件：{enemy_items}",
	"visited": "{c:dim}这里已经没东西了。{/c}",
	"search": "这里有值得搜索的东西，但翻得越久越可能惊动附近的人。",
	"event": "这里可能会发生什么。",
	"shop": "有人在这里做买卖。",
	"rest": "能歇脚的地方，回一点体力；里面有一座铸炉，能把三件道具熔铸成一枚铸牌（用一次就熄）。",
	"extract": "撤离点：站上去按「撤离」结束这一局。",
	"random": "{c:dim}看不透的地方，踩上去才知道是什么。{/c}",
	"spawn": "出发的地方。",
	"chest": "上锁的宝箱：长按开锁，越好的箱子越费时。",
	"other": "{node_type}",
}


## 这个点算哪一类
static func category_of(node: MapNode) -> String:
	if node == null:
		return "other"
	if node.is_visited() and node.type != &"extract" and node.type != &"spawn":
		return "visited"
	var type := NodeEvents.effective_type(node)
	match type:
		&"battle", &"elite", &"core":
			return "battle"
		&"search", &"event", &"shop", &"rest", &"extract", &"random", &"spawn", &"chest":
			return String(type)
	return "other"


## BOSS-STAY-01：打赢首领没走，首领那一格就是撤离点
static func boss_exit(run: RunState, node: MapNode) -> bool:
	return run != null and node != null and run.boss_stay != RunState.BossStay.ASK and node.type == &"core" and node.is_visited()


## 这个点该用的模板（未渲染）
static func template_for(chapter: ChapterDef, node: MapNode) -> String:
	if node != null and String(node.content.get("tooltip", "")) != "":
		return String(node.content["tooltip"])
	var cat := category_of(node)
	if chapter != null and chapter.tooltip_mode == "custom" and chapter.tooltip_texts.has(cat):
		return String(chapter.tooltip_texts[cat])
	return default_for(cat)


## 221 F1：内置模板，按当前语言（没登记的类别用 `other`）
static func default_for(cat: String) -> String:
	if not DEFAULTS.has(cat):
		cat = "other"
	return UiText.pick(UiText.TEXT.get("node.tip.%s" % cat), String(DEFAULTS[cat]))


## 渲染好的浮窗文字（BBCode）
static func text_for(run: RunState, chapter: ChapterDef, node: MapNode) -> String:
	if LanternRow.is_stall(node):     # AREA-01：走到跟前之前只看得见卖哪一类
		return "[b]%s[/b]%s" % [UiText.t("lantern.title") % LanternRow.kind_name(node), "\n" + UiText.t("lantern.dark") if LanternRow.is_dark(node) else ""]
	if MovingModule.is_room(node):     # AREA-02
		return UiText.t("node.hint.search_room")
	if WellModule.level_of(node) > 0:     # AREA-03
		return UiText.t("well.level_tip") % WellModule.level_of(node)
	if BeeModule.hive_of(node) > 0:     # AREA-04
		return UiText.t("bee.hive_tip" if BeeModule.of(run) == null or not BeeModule.of(run).is_last(BeeModule.hive_of(node)) else "bee.last_tip")
	if node != null and Weather.hidden(run, node.id):     # WEATHER-01：雾里只说看不清
		return TextTemplate.render(UiText.t("night.hidden" if Night.dark(run) else "weather.hidden"), {})
	if node != null and node.content.has(Night.SHUT):     # NIGHT-01
		return UiText.t("night.shut")
	if hides_enemy(run, node):     # 360 A11：远处只说是什么点，不说是谁
		return _countdown_line(run, node, _guard_line(run, node, TextTemplate.render(UiText.t("node.tip.unknown_enemy"), TextTemplate.context_for(run, null))))
	if node != null and node.content.has(NodeEvents.PEEKED) and NodeEvents.shown_type(node) != node.type:
		return _countdown_line(run, node, MapNodeTypes.hint_of(NodeEvents.shown_type(node)))     # 图囊看清了的点：只说是哪一类，里面有什么不说
	var template := template_for(chapter, node)
	if boss_exit(run, node):
		template = default_for("extract")
	var resource := ResourceNodes.is_resource(node)
	var kind_key := "node.hint.search_%s" % String(node.content.get("search_kind", "")) if node != null and node.type == &"search" else ""
	if resource:
		kind_key = "node.hint.search_resource"
	if category_of(node) == "search" and UiText.TEXT.has(kind_key) and template == default_for("search"):
		template = UiText.t(kind_key) % kind_names(node) if resource else UiText.t(kind_key)     # 267 C：材料节点说它出什么；456 资源点说能搜哪几种
	var text := TextTemplate.render(template, TextTemplate.context_for(run, node))
	var cat := category_of(node)
	if (cat == "search" or cat == "chest") and (resource or not UiText.TEXT.has(kind_key)):     # 456：资源点种类自己选，环的产物表又有用了     # 复测 v4.77：材料节点自己说了出什么，不再接一句环的产物（外环矿脉会读成「多半是矿石…多翻出草木」）
		var line := produce_line(node)
		if line != "":
			text += "\n" + line
	if cat == "chest" and run != null and run.travel != null and ChestTemper.seen(run.map, node, run.travel.current_id):     # CHEST-01
		var temper := ChestTemper.of(node)
		text = "[b]%s[/b]\n%s" % [UiText.t("chest." + String(temper)), UiText.t("chest.%s_tip" % temper)]
		if temper == ChestTemper.SCALE:
			text = text % ChestTemper.needs(node, run.events.chest_rules())
	# 127：没用过的搜索点 —— 进阶的第一行写明；有保底就加一行「每次至少几件，其中……」
	if node != null and category_of(node) == "search":
		if SearchSession.is_advanced(node):
			text = "[color=#f0ad4e]%s[/color]\n" % UiText.t("node.advanced_search") + text
		var p_floor := SearchSession.floor_for(node, run.node_rules.search if run != null and run.node_rules != null else null, run.difficulty if run != null else null)
		if not p_floor.is_empty():
			text += "\n" + TextTemplate.render(UiText.t("node.search_floor_line"), {"search_floor_count": p_floor.size(), "search_floor_text": SearchSession.floor_text(p_floor)})
	if node != null and node.type == &"elite" and not node.is_visited() and EnemyKit.has_enemy(node.content):
		var origin := EliteOrigin.intel(node.content)     # ELITE-MOD-01
		if origin != "":
			text += "\n" + origin
	if node != null and node.type in [&"battle", &"elite"] and not node.is_visited():     # TERRAIN-01
		var ground := Terrain.intel(node.content)
		if ground != "":
			text += "\n" + ground
	return _countdown_line(run, node, _guard_line(run, node, text))


## 456：资源点能搜的种类，按当前语言连起来（「矿脉、林地、遗骸」）
static func kind_names(node: MapNode) -> String:
	var names: Array[String] = []
	for k in ResourceNodes.kinds_of(node):
		names.append(NodeText.label_of(StringName("search_" + String(k))))
	return UiText.t("node.kind_sep").join(names)


## 360 A12：守卫那一点说它带着哪件联动道具；首领那一点在守卫还活着时说带着增援（敌情看不见也说：守卫在哪是要让人看见的）
static func _guard_line(run: RunState, node: MapNode, text: String) -> String:
	if node == null or not EnemyKit.has_enemy(node.content):
		return text
	var link := ""
	var key := ""
	if bool(node.content.get(DifficultyMap.GUARD_KEY, false)):
		link = String(node.content.get(DifficultyMap.LINK_KEY, ""))
		key = "node.guard"
	elif DifficultyMap.reinforced(run.map if run != null else null, node.content):
		link = String((node.content[DifficultyMap.REINFORCE_KEY] as Dictionary).get("link", ""))
		key = "node.reinforced"
	if key == "":
		return text
	var def := run.items.get_def(StringName(link)) if run != null and run.items != null else null
	return text + "\n" + TextTemplate.render(UiText.t(key), {"guard_link": Names.of(def) if def != null else link})


## 267 B：「这一带多翻出【草木】」—— 这个点的产物表里倍率最高的那个标签（倍率 > 1 才说）；没有是空
static func produce_line(node: MapNode) -> String:
	if node == null or node.produce.is_empty():
		return ""
	var best := ""
	var best_mult := 1.0
	var tags: Array = node.produce.keys()
	Ids.sort(tags)     # 303
	for t in tags:
		if float(node.produce[t]) > best_mult:
			best = String(t)
			best_mult = float(node.produce[t])
	return UiText.t("node.hint.produce") % TagRegistry.name_of(StringName(best)) if best != "" else ""


## MAP07-A：船身 —— 绳梯现在够不够得着；还没搜的搜索点现在开始搜多几次少几次
static func _hull_line(run: RunState, node: MapNode, text: String) -> String:
	var hull := HullModule.of(run)
	if hull == null or node == null:
		return text
	if PaidExtracts.is_ladder(node):
		return text + "\n[color=%s]%s[/color]" % ["#d9534f" if hull.out_of_reach(node) else "#f0ad4e", UiText.t("hull.ladder_out" if hull.out_of_reach(node) else "hull.ladder")]
	var delta := hull.search_delta(node) if node.type == &"search" and not node.is_visited() and not node.content.has(HullModule.KEY) else 0
	if delta != 0:
		text += "\n[color=%s]%s[/color]" % ["#5cb85c" if delta > 0 else "#f0ad4e", UiText.t("hull.search_more" if delta > 0 else "hull.search_less") % absi(delta)]
	return text


static func _countdown_line(run: RunState, node: MapNode, text: String) -> String:
	text = _hull_line(run, node, text)
	# 092：倒计时过半关闭的撤离点，浮窗里说清楚
	var cd := CountdownModule.of(run)     # 101：倒计时是一局的模块
	if node != null and PaidExtracts.closes_at(node) >= 0 and cd != null and cd.has_countdown():
		if cd.extract_closed(node):
			text += "\n[color=#d9534f]%s[/color]" % UiText.t("node.extract_closed")
		else:
			text += "\n[color=#f0ad4e]%s[/color]" % (UiText.t("node.extract_closes_at") % [PaidExtracts.closes_at(node), cd.left() - PaidExtracts.closes_at(node)])
	return text


## 反馈：每个点的地上各自留着 —— 这个点上放着的东西（站在上面时是身上地上的，走开了是留在这里的），一行 BBCode；没有返回 ""。
## 和 [NodeStorageModule] 同一份账，不受章节的「节点浮窗」开关管（这是玩家自己放的东西）
static func stash_text(run: RunState, node: MapNode) -> String:
	if run == null or node == null:
		return ""
	var here := run.travel != null and run.travel.current_id == node.id
	var ns := NodeStorageModule.of(run)
	var items: Array = (run.storage.items() if run.storage != null else []) if here else (ns.stored_at(node.id) if ns != null else [])
	if items.is_empty():
		return ""
	var counts := {}
	var order: Array[String] = []
	for inst in items:
		var it := inst as ItemInstance
		if it == null or it.def == null:
			continue
		var name := Names.of(it.def)
		if not counts.has(name):
			order.append(name)
		counts[name] = int(counts.get(name, 0)) + 1
	var parts: Array[String] = []
	for name in order:
		parts.append(name if int(counts[name]) == 1 else "%s ×%d" % [name, counts[name]])
	return "[color=#f0ad4e]%s[/color]%s" % [UiText.tn("node.stash", items.size()) % items.size(), UiText.t("node.stash_sep").join(parts)]


## 360 A11：这个点有敌人、但敌情还没揭示
static func hides_enemy(run: RunState, node: MapNode) -> bool:
	return run != null and node != null and EnemyKit.has_enemy(node.content) and not run.intel_visible(node.id)
