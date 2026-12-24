## LATER-01 后来怎么样了（docs/plans/2026-12-24-what-came-of-it.md）：选的时候不知道结果，撤离那一刻才知道的三件事。
##
## - 新开的一局按章节的份额（[member ChapterDef.later_share]）掷，掷中就把一则普通事件换成其中一则；一趟至多一则，第二张图不再放。
## - 答应了什么记在 [member RunState.later]：{"kind": …, 还有各自的数}，跟着存档，也跟着换图（整趟的）。左上那块石板写一行（[method row]）。
## - 羊：岔口有几条路、哪条最左，照地图上画的位置算（[member RunState.map_spots] 由地图屏给）；没画地图的时候不算。
## - 盒子：打过几场从收下它算起。离开一个点时盒子不在身上（留在地上、卖了、拆了）就算半路打开。
## - 撤离结算（[method settle]）把东西和钱写进 [RunResult]，同一局重算也是同样几件；局外按局号只收一次。
class_name LaterEvents
extends RefCounted

const GOAT := "goat"
const BOX := "box"
const BET := "bet"
const AGAINST := "against"
const EVENTS: Array[StringName] = [&"event_later_goat", &"event_later_sealed_box", &"event_later_bet_on_you"]

const SEALED_BOX := &"sealed_box"
const CANDY := &"box_candy"
const ROPE := &"rope_coil"
const ROPES := 2
const TIE_COINS := 60
const RARE := 2
const EPIC := 3
const GEAR: Array[StringName] = [&"weapon", &"armor", &"shield"]
## 盒子：打满这么多场，里面多一件稀有；再多，换成两件史诗
const FIGHTS_MORE := 5
const FIGHTS_MOST := 8
const BET_MULT := 2
const BOSS_MULT := 3


#region 投放
## 新开的一局，别的事件都放好以后调；用自己的随机数，没换到的点一概不动。返回放在哪个点，没放 -1
static func place(run: RunState) -> int:
	if run == null or run.map == null or run.chapter == null or run.node_rules == null or run.chapter.later_share <= 0.0 or PuzzleSpot._fixed_map(run.chapter):
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("later:%s:%d" % [run.chapter.id, run.run_seed])
	if rng.randf() >= run.chapter.later_share:
		return -1
	var event := EVENTS[rng.randi_range(0, EVENTS.size() - 1)]
	var spots := run.map.node_ids().filter(func(id: int) -> bool: return EventChain._plain_event(run, run.map.get_node(id)))
	if spots.is_empty():
		return -1
	var at: int = spots[rng.randi_range(0, spots.size() - 1)]
	run.map.get_node(at).content["event"] = String(event)
	return at
#endregion


#region 答应
## 事件里选了（后果 [LaterPromise]）
static func promise(run: RunState, what: String, stake: int, prize: int) -> void:
	match what:
		GOAT:
			run.later = {"kind": GOAT, "side": 0}
		BOX:
			run.later = {"kind": BOX, "fights": 0}
		BET:
			run.later = {"kind": BET, "stake": stake}
		AGAINST:
			run.later = {"kind": AGAINST, "stake": stake, "prize": prize}
	run.later_changed.emit()


static func kind(run: RunState) -> String:
	return String(run.later.get("kind", "")) if run != null else ""


## 「现在就开」：一件稀有的武器、护甲或盾
static func open_now(run: RunState, ctx: EventContext) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("later_open:%d" % ctx.node.content_seed)
	var id := _draw(run, rng, RARE, GEAR, ctx.depth)
	if id != &"":
		ctx.items_given.append(id)


## 照搜索的权重抽一件这个稀有度的；[param tags] 空 = 不限种类
static func _draw(run: RunState, rng: RandomNumberGenerator, rarity: int, tags: Array[StringName] = [], depth: float = 0.5) -> StringName:
	var ids: Array[StringName] = []
	for id in SearchSession.candidates(run.node_rules.search, run.items, rarity):
		var def := run.items.get_def(id)
		if def.rarity == rarity and not def.has_tag(&"unique") and (tags.is_empty() or tags.any(func(t: StringName) -> bool: return def.has_tag(t))):
			ids.append(id)
	if ids.is_empty():
		return &""
	return SearchSession._pick(ids, SearchSession.item_weights(ids, run.node_rules.search, run.items, depth, 0, {}), rng)
#endregion


#region 羊
## 从 [param at] 走到 [param to]，羊离家近一步（+1）、远一步（−1）、不算（0）。[param prev] 是来的那个点，回头不算岔路
static func lean(run: RunState, at: int, to: int, prev: int) -> int:
	if not run.map_spots.is_valid():
		return 0
	var roads: Array[int] = []
	for id in MapNavigator.available_moves(run.map, at):
		if id != prev and MapNavigator.resolve_step(run.map, at, id).kind == MoveIntent.STEP:
			roads.append(id)
	if roads.size() < 2 or not roads.has(to):
		return 0
	var spots: Dictionary = run.map_spots.call()
	if not roads.all(func(id: int) -> bool: return spots.has(id)):
		return 0
	var xs := roads.map(func(id: int) -> float: return (spots[id] as Vector2).x)
	var left: float = xs.min()
	var right: float = xs.max()
	var x := (spots[to] as Vector2).x
	if right - left < 1.0:
		return 0     # 上下排着，分不出左右
	return 1 if x - left < 0.5 else (-1 if right - x < 0.5 else 0)


static func _came_from(run: RunState) -> int:
	var h := run.travel.history
	return h[-2] if h.size() >= 2 else -1


## 动身之前按此刻的路算好；真走到了才记（[method arrived]）
static func depart(run: RunState, to: int) -> void:
	if kind(run) != GOAT:
		return
	run.later.erase("turn")
	var by := lean(run, run.travel.current_id, to, _came_from(run))
	if by != 0:
		run.later["turn"] = by


static func arrived(run: RunState, entered: bool) -> void:
	if not run.later.has("turn"):
		return
	if entered:
		run.later["side"] = int(run.later["side"]) + int(run.later["turn"])
	run.later.erase("turn")
	run.later_changed.emit()


## 走完这一串，羊一共近了几步（负 = 远了）
static func forecast(run: RunState, intents: Array[MoveIntent]) -> int:
	if kind(run) != GOAT:
		return 0
	var out := 0
	var prev := _came_from(run)
	for i in intents:
		out += lean(run, i.from_id, i.to_id, prev)
		prev = i.from_id
	return out
#endregion


#region 盒子
static func fought(run: RunState) -> void:
	if kind(run) == BOX:
		run.later["fights"] = int(run.later["fights"]) + 1
		run.later_changed.emit()


static func can_open(run: RunState, inst: ItemInstance) -> bool:
	return run != null and inst != null and inst.def != null and inst.def.id == SEALED_BOX and run.board != null and run.board.has_item(inst.uid) \
		and run.phase == RunState.Phase.ON_MAP and not ShopSession.blocks(run, inst.uid)


## 半路打开：一张纸条和一颗糖，糖掉在脚下，地图空下来弹一张
static func open_box(run: RunState, inst: ItemInstance) -> bool:
	if not can_open(run, inst):
		return false
	run.board.remove(inst.uid)
	_opened(run)
	return true


static func _opened(run: RunState) -> void:
	if kind(run) == BOX:
		run.later = {}
		run.later_changed.emit()
	var candy := ItemInstance.create(run.items.get_def(CANDY), 0)
	run.storage.admit(candy)
	run.change_news.append({"inst": null, "was": run.items.get_def(SEALED_BOX), "gifts": [candy] as Array[ItemInstance],
		"title": UiText.t("later.opened"), "said": UiText.t("later.note")})
	run.item_changed.emit()


## 走开了一步：盒子没跟着，算半路打开；留在后面的那只也开了
static func stepped(run: RunState) -> void:
	if kind(run) != BOX or _held(run):
		return
	var ns := NodeStorageModule.of(run)
	if ns == null:
		ns = run.ground_kept
	if ns != null:
		for id in ns.nodes:
			ns.nodes[id] = (ns.nodes[id] as Array).filter(func(i: ItemInstance) -> bool: return i.def.id != SEALED_BOX)
	_opened(run)


static func _held(run: RunState) -> bool:
	if EventChain.carries(run, [SEALED_BOX]):
		return true
	var safe := run.modules.get(SafeModule.ID) as SafeModule
	return safe != null and safe.inventory != null and safe.inventory.items().any(func(i: ItemInstance) -> bool: return i.def.id == SEALED_BOX)
#endregion


#region 写在石板和悬浮窗上的字
## 左上石板的一行：{name, side, def}；没答应什么 = 空
static func row(run: RunState) -> Dictionary:
	var k := kind(run)
	if k == "":
		return {}
	var side := ""
	match k:
		GOAT:
			var n := int(run.later["side"])
			side = UiText.t("later.goat_even") if n == 0 else UiText.t("later.goat_near" if n > 0 else "later.goat_far") % absi(n)
		BOX:
			side = UiText.t("later.box_fights") % int(run.later["fights"])
		_:
			side = UiText.t("later.stake") % int(run.later["stake"])
	var title := UiText.t("later.%s" % k)
	return {"name": title, "side": side, "def": "%s\n%s" % [title, UiText.t("later.%s_tip" % k)]}


static func tip_lines(inst: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	if inst != null and inst.def != null and inst.def.id == SEALED_BOX:
		out.append(UiText.t("later.box_tip"))
	return out
#endregion


#region 结算
## 真结算时调一次：东西、钱和那一行字写进 [param r]
static func settle(run: RunState, r: RunResult) -> void:
	_take_box(r)
	var k := kind(run)
	if k == "":
		return
	var won := r.is_extracted()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("later_end:%d" % run.run_seed)
	match k:
		GOAT:
			var side := int(run.later["side"])
			if not won:
				r.later = UiText.t("later.end_goat_home")
			elif side == 0:
				r.balance += TIE_COINS
				r.later = UiText.t("later.end_goat_tie") % TIE_COINS
			elif side > 0:
				r.later = UiText.t("later.end_goat_near") % _give(run, r, [_draw(run, rng, EPIC)])
			else:
				var rope: Array[StringName] = []
				rope.resize(ROPES)
				rope.fill(ROPE)
				r.later = UiText.t("later.end_goat_far") % _give(run, r, rope)
		BOX:
			if not won or not _held(run):
				r.later = UiText.t("later.end_box_gone")
				return
			var fights := int(run.later["fights"])
			var got: Array[StringName] = [_draw(run, rng, EPIC)]
			if fights >= FIGHTS_MOST:
				got.append(_draw(run, rng, EPIC))
			elif fights >= FIGHTS_MORE:
				got.append(_draw(run, rng, RARE))
			r.later = UiText.t("later.end_box") % [fights, _give(run, r, got)]
		BET:
			if won:
				var back := int(run.later["stake"]) * (BOSS_MULT if beat_boss(run) else BET_MULT)
				r.balance += back
				r.later = UiText.t("later.end_bet_won") % back
			else:
				r.later = UiText.t("later.end_bet_lost") % int(run.later["stake"])
		AGAINST:
			if won:
				r.later = UiText.t("later.end_against_lost") % int(run.later["stake"])
			else:
				r.camp_coins = int(run.later["prize"])
				r.later = UiText.t("later.end_against_won") % r.camp_coins


## 这一趟打赢过首领（谈判过关的不算）
static func beat_boss(run: RunState) -> bool:
	return LinkedTrip.second(run) or run.boss_cleared and not run.core_negotiated


## 盒子本身不回营地：到了门口就开了，战败就没了
static func _take_box(r: RunResult) -> void:
	for list: Array[ItemInstance] in [r.carried, r.safe_items, r.sacrifice_items]:
		for inst: ItemInstance in list.filter(func(i: ItemInstance) -> bool: return i.def.id == SEALED_BOX):
			list.erase(inst)
			r.destinations.erase(inst.uid)
			if list == r.carried:
				r.value -= ItemValue.of(inst.def)
				r.loot_net -= ItemValue.net_in(inst, null)
			elif list == r.safe_items:
				r.safe_value -= ItemValue.of(inst.def)
				r.safe_net -= ItemValue.net_in(inst, null)
	r.safe_layout = r.safe_layout.filter(func(d: Dictionary) -> bool: return (d["def"] as ItemDef).id != SEALED_BOX)


## 和带出来的东西一起回营地。返回写在那一行里的名字
static func _give(run: RunState, r: RunResult, ids: Array[StringName]) -> String:
	var names: Array[String] = []
	var count := {}
	for id in ids:
		var def := run.items.get_def(id)
		if def == null:
			continue
		var inst := ItemInstance.create(def)
		r.carried.append(inst)
		r.destinations[inst.uid] = {"source": "event", "def": String(id), "target": "carried"}
		r.value += ItemValue.of(def)
		r.loot_net += ItemValue.net_in(inst, null)
		count[def] = int(count.get(def, 0)) + 1
	for def: ItemDef in count:
		names.append(Names.of(def) + (" ×%d" % count[def] if count[def] > 1 else ""))
	return UiText.t("setup.list_sep").join(names)
#endregion


static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary or not String((raw as Dictionary).get("kind", "")) in [GOAT, BOX, BET, AGAINST]:
		return {}
	var d := raw as Dictionary
	var out := {"kind": String(d["kind"])}
	for key: String in {GOAT: ["side"], BOX: ["fights"], BET: ["stake"], AGAINST: ["stake", "prize"]}[out["kind"]]:
		out[key] = int(d.get(key, 0))
	if out["kind"] == GOAT and d.has("turn"):
		out["turn"] = int(d["turn"])
	return out
