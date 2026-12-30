## NIGHT-EVENT-01 只在夜里和天候里的六件事（docs/plans/2026-12-24-night-events.md）：夜里三则、起雾一则、下雨一则、没有天候的白天一则。
##
## - 开局 [method place] 按章节上的份额（[member ChapterDef.sky_event_share]）掷一次，掷中就从这一趟合条件的里抽一则，顶掉一则普通事件；
##   用自己的随机数，没掷中的局一概不动。每局最多一则。
## - 事件里现成的后果写在事件数据里；这里只管现成后果做不到的几件（[method turn]）。
## - 写给以后的变化是地图 buff，状态栏里看得见，用掉就去掉；整局的几样记在 `map.layout_meta` 的 [constant KEY]，跟着图存
class_name SkyEvents
extends RefCounted

const KEY := "sky_event"
const NIGHT: Array[StringName] = [&"event_night_other_lamp", &"event_night_sleeping_shop", &"event_night_count_stars"]
const FOG := &"event_fog_voice"
const RAIN := &"event_rain_bucket"
const CLEAR := &"event_clear_nothing"
const ALL: Array[StringName] = [&"event_night_other_lamp", &"event_night_sleeping_shop", &"event_night_count_stars", FOG, RAIN, CLEAR]

## 地图 buff：举高的灯、敲过门的店、照着数的步子、比平常好打的下一场
const HIGH_LAMP := &"high_lamp"
const KNOCKED := &"knocked_shop"
const COUNTED := &"counted_steps"
const EASY := &"easy_day"
## 带这个标签的地图 buff 只有真的走一步才少一步，原地耗时不算
const ON_FOOT := &"on_foot"
## 局外旗标：在哪张图敲过门（后面接图的编号）
const KNOCK_FLAG := "sleeping_shop_"

const LAMP_REACH := 2
const FOG_REACH := 1
const CLOCK := 1
const SHOP_CUT := 0.2
const FOE_CUT := 0.1
## 价目单上便宜百分之几；和事件数据里的定价倍率 0.9 对上（测试核对）
const LIST_CUT := 10
const XP_FIGHTS := 2
const REMEDIES := 2
## 治疗药：伤药、纱布这些草木做的；解毒的不算
const REMEDY: Array[StringName] = [&"remedy", &"nature"]
## 能装水的罐、瓶、坛；补得了屋顶的木板和布
const JARS: Array[StringName] = [&"clay_pot", &"glazed_vase", &"painted_jar", &"sealed_wine_jar", &"honey_jar"]
const PATCHES: Array[StringName] = [&"linen_bolt", &"wool_cloth", &"hardwood_plank"]


#region 投放
## 这一趟合条件的几则
static func fitting(run: RunState) -> Array[StringName]:
	var out: Array[StringName] = []
	if Night.chosen(run):
		out.append_array(NIGHT)
	match run.weather:
		Weather.FOG:
			out.append(FOG)
		Weather.RAIN:
			out.append(RAIN)
		&"" when Weather.enabled and not Night.chosen(run):
			out.append(CLEAR)
	return out


## 新开的一局，别的事件都放好以后调。返回放在哪个点，没放返回 -1。写进节点内容，跟着地图存档，读档不重抽
static func place(run: RunState, meta: MetaState) -> int:
	if run == null or run.map == null or run.travel == null or run.node_rules == null or not Weather.applies(run.chapter):
		return -1
	_open_early(run, meta)
	var some := fitting(run)
	if some.is_empty():
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("sky_event:%s:%d" % [run.chapter.id, run.run_seed])
	if rng.randf() >= run.chapter.sky_event_share:
		return -1
	var spots: Array[int] = []
	var near := MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int])
	for id in run.map.node_ids():
		if id != run.travel.current_id and near.has(id) and EventChain._plain_event(run, run.map.get_node(id)):
			spots.append(id)
	if spots.is_empty():
		return -1
	var at := spots[rng.randi_range(0, spots.size() - 1)]
	run.map.get_node(at).content["event"] = String(some[rng.randi_range(0, some.size() - 1)])
	return at


## 上回夜里敲过这张图的门：这次白天来，头一家店便宜
static func _open_early(run: RunState, meta: MetaState) -> void:
	var flag := StringName(KNOCK_FLAG + String(run.chapter.id))
	if meta == null or Night.chosen(run) or meta.flag(flag) <= 0 or not run.hooks.grant_map_buff(KNOCKED):
		return
	meta.set_flag(flag, 0)
#endregion


#region 选了以后
## [param what] 现在做不做得成：空串 = 行，否则是写给玩家的原因
static func refusal(run: RunState, what: StringName) -> String:
	match what:
		&"jar":
			return "" if spare(run, JARS) != null else UiText.t("sky.no_jar")
		&"roof":
			return "" if spare(run, PATCHES) != null else UiText.t("sky.no_patch")
	return ""


static func turn(run: RunState, what: StringName, ctx: EventContext) -> void:
	match what:
		&"knock":
			ctx.meta.set_flag(StringName(KNOCK_FLAG + String(run.chapter.id)), 1)
		&"stars":
			count_stars(run)
		&"xp":
			ctx.xp_gained += ctx.hooks.level_gain(_fight_xp(run) * XP_FIGHTS)
		&"look":
			run.look_around()
		&"thin":
			_book(run)["thin"] = true
			run.look_around()
		&"clock":
			_book(run)["clock"] = CLOCK
		&"jar":
			var jar := spare(run, JARS)
			if jar != null and _hand_over(run, jar, ctx):
				_remedies(ctx, jar.def.rarity)
		&"roof":
			var patch := spare(run, PATCHES)
			if patch != null and _hand_over(run, patch, ctx):
				run.events.retype(ctx.node, &"rest")
				ctx.start_over = true


## 交得出去的里最不值钱的一件；没有返回 null
static func spare(run: RunState, ids: Array[StringName]) -> ItemInstance:
	var best: ItemInstance = null
	for from: ItemContainer in [run.board, run.storage]:
		for inst: ItemInstance in (from.items() if from != null else []):
			if ids.has(inst.def.id) and EventContext.takeable(inst) and (best == null or ItemValue.of(inst.def) < ItemValue.of(best.def)):
				best = inst
	return best


static func _hand_over(run: RunState, inst: ItemInstance, ctx: EventContext) -> bool:
	var from: ItemContainer = run.storage
	if run.board.has_item(inst.uid):
		from = run.board
	if preload("res://core/run/scavenger_bundle.gd").take_one(from, inst.uid) == null:
		return false
	ctx.items_lost.append(Names.of(inst.def))
	return true


static func _remedies(ctx: EventContext, rarity: int) -> void:
	var pool := remedies(ctx.items, rarity)
	for i in REMEDIES if not pool.is_empty() else 0:
		ctx.items_given.append(pool[ctx.rng.randi_range(0, pool.size() - 1)])


static func remedies(items: ItemDatabase, rarity: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in items.ids():
		var d := items.get_def(id)
		if d.rarity == rarity and EventContext.has_tags(d, REMEDY) and not d.has_tag(&"no_random_source") and not d.is_bag and not d.is_unique():
			out.append(id)
	Ids.sort(out)
	return out


## 首领以前的点是哪一类全看得见：看不清的都看清，「？」点也认出来。首领那一圈往里的不管
static func count_stars(run: RunState) -> void:
	var graph := run.map
	var cores := graph.node_ids().filter(func(id: int) -> bool: return graph.get_node(id).type == &"core")
	var beyond := {}
	for id: int in cores:
		beyond.merge(_behind(graph, id, run.travel.current_id))
	for id in graph.node_ids():
		var node := graph.get_node(id)
		if beyond.has(id) or node.is_visited():
			continue
		run.fog_seen[id] = true
		if node.type == &"random" and String(node.content.get("resolved_type", "")) == "":
			run.events.peek(node)
			node.content["seen_ahead"] = true


## 不穿过 [param core] 就到不了的点
static func _behind(graph: MapGraph, core: int, from: int) -> Dictionary:
	var seen := {from: true}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		for next in graph.neighbors(queue.pop_front()):
			if next != core and not seen.has(next):
				seen[next] = true
				queue.append(next)
	var out := {}
	for id in graph.node_ids():
		if id != core and not seen.has(id):
			out[id] = true
	return out


static func _book(run: RunState) -> Dictionary:
	return run.map.layout_meta.get_or_add(KEY, {})


static func _noted(run: RunState, what: String) -> Variant:
	return (run.map.layout_meta.get(KEY, {}) as Dictionary).get(what, 0) if run != null and run.map != null else 0


## 行动钟多几点
static func clock_extra(run: RunState) -> int:
	return int(_noted(run, "clock"))
#endregion


#region 写给以后的
static func _has(run: RunState, buff: StringName) -> bool:
	var m := BuffModule.of(run)
	return m != null and m.has(buff)


static func _left(run: RunState, buff: StringName) -> int:
	for entry in BuffModule.entries_of(run):
		if String(entry["id"]) == String(buff):
			return int(entry["left"])
	return 0


## 灯举高了：提灯在背包里时多照几步
static func lamp_reach(run: RunState) -> int:
	return LAMP_REACH if _has(run, HIGH_LAMP) and Night.lamp_on(run.board) != null else 0


## 雾薄了一点：整局多看见几步
static func sight_extra(run: RunState) -> int:
	return FOG_REACH if bool(_noted(run, "thin")) else 0


## 照着他数的走：还有几步不花行动钟
static func steps_given(run: RunState) -> int:
	return _left(run, COUNTED)


## 头一家店：价钱写进这家店，回头再来还是这个价
static func on_shop(run: RunState, node: MapNode) -> void:
	if node == null or not _has(run, KNOCKED):
		return
	node.content[ShopSession.PRICE_KEY] = float(node.content.get(ShopSession.PRICE_KEY, 1.0)) * (1.0 - SHOP_CUT)
	BuffModule.of(run).remove(KNOCKED)


## 下一场的对手生命少一成。战前敌情和开战都问它；只改这一场的副本
static func soften(run: RunState, content: Dictionary) -> Dictionary:
	if content.is_empty() or not _has(run, EASY):
		return content
	var out := content.duplicate(true)
	out[EnemyKit.HP_MULT] = float(out.get(EnemyKit.HP_MULT, 1.0)) * (1.0 - FOE_CUT)
	return out
#endregion


static func _fight_xp(run: RunState) -> int:
	var lv := LevelModule.of(run)
	return lv.rules().battle_xp(&"battle") if lv != null else 0


## 事件里的占位符
static func words(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	var jar := spare(run, JARS)
	var patch := spare(run, PATCHES)
	return {
		"sky_lamp": LAMP_REACH, "sky_clock": CLOCK, "sky_shop": roundi(SHOP_CUT * 100.0), "sky_foe": roundi(FOE_CUT * 100.0),
		"sky_steps": (run.buff_defs[COUNTED] as RunBuffDef).duration_steps if run.buff_defs.has(COUNTED) else 0,
		"sky_lamp_steps": (run.buff_defs[HIGH_LAMP] as RunBuffDef).duration_steps if run.buff_defs.has(HIGH_LAMP) else 0,
		"sky_xp": roundi(_fight_xp(run) * XP_FIGHTS * lv.mult()) if lv != null else 0,
		"sky_fog": FOG_REACH, "sky_list": LIST_CUT, "sky_coins": RainBuckets.COINS, "sky_remedies": REMEDIES,
		"sky_jar": Names.of(jar.def) if jar != null else UiText.t("sky.jar"),
		"sky_patch": Names.of(patch.def) if patch != null else UiText.t("sky.patch"),
	}
