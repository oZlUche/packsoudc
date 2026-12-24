## GATE-01 营地门口有人（docs/plans/2026-12-24-camp-callers.md）：九位来客，谁来、说什么、选了怎么结，和写给下一趟的变化。
##
## - 来：每次正式出征回来先送走上一位，再按 [constant CHANCE] 掷一次（[method after_run]）；同一位隔 [constant REST] 趟才再来，
##   对应的图没开、那一方没来营地就不来。种子跟着这一位存，读档不换人、不重抽结果。
## - 选：[method choices] 列出选项，[method answer] 当场结清。要东西的先让玩家挑一件（[method givable]）。
## - 下一趟：记在 "next" 里，出发时 [method depart] 写进那一局的地图（`layout_meta` 的 [constant IN_RUN]、两处节点内容）并划掉，只生效一次。
##
## 状态全在 [member MetaState.callers]：{"n": 回来过几趟, "last": {谁: 哪一趟来的}, "now": {"id", "seed", …}, "next": {…}, "songs": 听过几段, "cat": 欠着一件}
class_name GateCallers
extends RefCounted

const LOST := &"caller_lost"
const TWINS := &"caller_twins"
const WIDOW := &"caller_widow"
const SMITH := &"caller_smith"
const HUNTER := &"caller_old_hunter"
const CLERK := &"caller_clerk"
const SINGER := &"caller_singer"
const CAT := &"caller_cat"
const SELF := &"caller_self"

const CHANCE := 0.3
const REST := 8
const MINE := &"sunken_mine"
const CORPS := &"legion"

const LOT := 4
const LOT_PRICE := 0.8
const BET := 20
const TRIES := 3
const HITS := 2
const SMITH_LUCK := 0.8
const TIP_COST := 30
const OVER_PAY := 40
const REDO_REP := 3
const SONG_COST := 10
const WARMTH := 20

## 给东西的选项要哪一种
const FOOD := &"food"
const MEAT := &"meat"
const GEAR := &"gear"

## 局内：地图上记着这一局带进来的；两处节点内容
const IN_RUN := "gate"
const KIT_KEY := "gate_kit"
const MORE_KEY := "gate_more"
## 他的工具包：一只工具卷和里面剩的
const KIT: Array[StringName] = [&"tool_roll", &"brass_gear", &"rope_coil"]

## says：他说；opts：选项（[method choices] 里的键同序）
const ROWS := {
	LOST: {"names": {"zh": "走错路的行商", "en": "A Peddler Who Took the Wrong Road"},
		"says": {"zh": "「这儿不是北门？那我货白拉了。」", "en": "“This isn't the north gate? Then I hauled all this for nothing.”"},
		"opts": {"lot": {"zh": "买下他一整板货", "en": "Buy the whole board of goods"}, "way": {"zh": "给他指路", "en": "Show him the way"}}},
	TWINS: {"names": {"zh": "两个一样的孩子", "en": "Two Identical Children"},
		"says": {"zh": "「我们打赌，你分不出来。」", "en": "“We bet you can't tell us apart.”"},
		"opts": {"bet": {"zh": "赌 20 金", "en": "Bet 20 gold"}, "feed": {"zh": "给他们 1 件食物", "en": "Give them 1 food item"}}},
	WIDOW: {"names": {"zh": "找东西的人", "en": "Someone Looking for Something"},
		"says": {"zh": "「他最后一趟，是往矿井去的。」", "en": "“His last run was to the mine.”"},
		"opts": {"yes": {"zh": "答应", "en": "Say yes"}, "no": {"zh": "不答应", "en": "Say no"}}},
	SMITH: {"names": {"zh": "学徒", "en": "The Apprentice"},
		"says": {"zh": "「师傅让我自己收一单。便宜的，坏了我赔。」", "en": "“The master says I can take a job of my own. Something cheap. If I break it, I'll pay.”"},
		"opts": {"give": {"zh": "给他一件装备", "en": "Hand over a piece of gear"}, "no": {"zh": "不用了", "en": "No, thanks"}}},
	HUNTER: {"names": {"zh": "老猎人", "en": "The Old Hunter"},
		"says": {"zh": "「那边有大的。我是走不动了。」", "en": "“There's a big one out there. I can't walk that far anymore.”"},
		"opts": {"tip": {"zh": "买下消息", "en": "Buy the tip"}, "no": {"zh": "听听就好", "en": "Just listen"}}},
	CLERK: {"names": {"zh": "抄账的", "en": "The Copy Clerk"},
		"says": {"zh": "「你这个月的，对不上。多了。」", "en": "“Your numbers for this month don't match. There's too much.”"},
		"opts": {"keep": {"zh": "把多出来的收下", "en": "Keep the extra"}, "redo": {"zh": "让他重算", "en": "Have it counted again"}}},
	SINGER: {"names": {"zh": "唱曲的", "en": "The Singer"},
		"says": {"zh": "「会一首关于你们这儿的。不好听。」", "en": "“I know one about this place. It isn't pretty.”"},
		"opts": {"hear": {"zh": "给 10 金，听一段", "en": "Pay 10 gold and hear a verse"}, "stay": {"zh": "请他住一晚", "en": "Let him stay the night"}}},
	CAT: {"names": {"zh": "猫", "en": "A Cat"},
		"says": {"zh": "（它坐在门口。）", "en": "(It is sitting at the gate.)"},
		"opts": {"meat": {"zh": "给它 1 件肉类食材", "en": "Give it 1 meat ingredient"}, "pet": {"zh": "摸摸它", "en": "Pet it"}}},
	SELF: {"names": {"zh": "长得像你的人", "en": "Someone Who Looks Like You"},
		"says": {"zh": "「没事，我就是来看看。」", "en": "“It's nothing. I just came to have a look.”"},
		"opts": {"sit": {"zh": "请他坐", "en": "Offer him a seat"}, "ask": {"zh": "问他是谁", "en": "Ask who he is"}}},
}

const SONGS: Array[Dictionary] = [
	{"zh": "「门前一条路，走的人都说远。」", "en": "“A road runs by the gate, and all who walk it call it long.”"},
	{"zh": "「问他装了些什么，他说都是别人的。」", "en": "“Ask him what is in his pack: it all belongs to others.”"},
	{"zh": "「灯油添了三回，锅也热了三回。」", "en": "“Three times they filled the lamp, three times they warmed the pot.”"},
	{"zh": "「不知道他回没回来。反正锅是空了。」", "en": "“Did he come back? Nobody knows. The pot is empty, though.”"},
]


#region 门口是谁
static func now(meta: MetaState) -> Dictionary:
	return meta.callers.get("now", {}) if meta != null else {}


static func who(meta: MetaState) -> StringName:
	return StringName(String(now(meta).get("id", "")))


static func songs(meta: MetaState) -> int:
	return int(meta.callers.get("songs", 0)) if meta != null else 0


## 现在能来的几位。[param maps] = 开着的主图
static func able(meta: MetaState, maps: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	var last: Dictionary = meta.callers.get("last", {})
	var n := int(meta.callers.get("n", 0))
	for id: StringName in ROWS:
		if last.has(String(id)) and (id == SELF or n - int(last[String(id)]) < REST):
			continue
		if (id == WIDOW and not maps.has(MINE)) or (id == HUNTER and maps.is_empty()) or (id == CLERK and not Commissions.here(meta.commissions).has(CORPS)):
			continue
		out.append(id)
	return out


## 一趟正式出征回来：上一位走了，掷下一位；欠着的那只猫把东西放下（返回给了什么，没有 = null）
static func after_run(meta: MetaState, run_id: String, maps: Array[StringName], items: ItemDatabase) -> ItemDef:
	if meta == null or run_id == "":
		return null
	meta.callers["n"] = int(meta.callers.get("n", 0)) + 1
	meta.callers.erase("now")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gate:%s:%d" % [run_id, int(meta.callers["n"])])
	var left: ItemDef = null
	if meta.callers.has("cat"):
		meta.callers.erase("cat")
		var pick := _one_of(trinkets(items), rng)
		if pick != &"":
			left = items.get_def(pick)
			meta.grant_lossless([left])
	if rng.randf() < CHANCE:
		var ids := able(meta, maps)
		if not ids.is_empty():
			come(meta, ids[rng.randi_range(0, ids.size() - 1)], rng.randi(), maps, items)
	return left


## 这一位来了
static func come(meta: MetaState, id: StringName, p_seed: int, maps: Array[StringName], items: ItemDatabase) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var row := {"id": String(id), "seed": p_seed}
	if id == LOST:
		var pool := goods(items)
		var lot: Array[String] = []
		for i in mini(LOT, pool.size()):
			lot.append(String(pool.pop_at(rng.randi_range(0, pool.size() - 1))))
		row["lot"] = lot
	elif id == HUNTER:
		row["map"] = String(maps[rng.randi_range(0, maps.size() - 1)])
	meta.callers["now"] = row
	if not meta.callers.has("last"):
		meta.callers["last"] = {}
	(meta.callers["last"] as Dictionary)[String(id)] = int(meta.callers.get("n", 0))
#endregion


#region 从哪儿抽
static func _one_of(ids: Array[StringName], rng: RandomNumberGenerator) -> StringName:
	return ids[rng.randi_range(0, ids.size() - 1)] if not ids.is_empty() else &""


static func _sorted_ids(items: ItemDatabase, pred: Callable) -> Array[StringName]:
	var out: Array[StringName] = []
	if items != null:
		for id: StringName in items.ids():
			if pred.call(items.get_def(id)):
				out.append(id)
	Ids.sort(out)
	return out


## 行商那板货：随机来源里的稀有，不要包和按面值收的贵重品
static func goods(items: ItemDatabase) -> Array[StringName]:
	return _sorted_ids(items, func(d: ItemDef) -> bool: return d.rarity == 2 and not d.is_bag and not d.is_valuable() and not d.is_bullion() and ItemValue.of(d) > 0)


static func trinkets(items: ItemDatabase) -> Array[StringName]:
	return _sorted_ids(items, func(d: ItemDef) -> bool: return d.rarity == 1 and d.has_tag(&"trinket") and not d.is_bag)


static func seeds(items: ItemDatabase) -> Array[StringName]:
	return _sorted_ids(items, func(d: ItemDef) -> bool: return Nursery.crop_for_seed(d) != &"" and d.rarity <= 1)


static func lot_price(meta: MetaState, items: ItemDatabase) -> int:
	var sum := 0
	for id in now(meta).get("lot", []):
		sum += ItemValue.of(items.get_def(StringName(String(id))))
	return ceili(sum * LOT_PRICE)
#endregion


#region 选项
## 这一位的选项：[{"key", "text", "note": 下面一行小字, "why": 点不了的原因（空 = 能点）, "want": 要先挑一件什么（空 = 不用）}]
static func choices(meta: MetaState, items: ItemDatabase) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var id := who(meta)
	if not ROWS.has(id) or now(meta).has("bet"):
		return out
	for key: String in ROWS[id]["opts"]:
		if key == "hear" and songs(meta) >= SONGS.size():
			continue     # 四段都听过了
		var cost := _cost(meta, key, items)
		var want: StringName = {"feed": FOOD, "meat": MEAT, "give": GEAR}.get(key, &"")
		var why := ""
		if cost > meta.funds:
			why = UiText.t("gate.no_funds")
		elif want != &"" and givable(meta, want, items).is_empty():
			why = UiText.t("gate.none_" + String(want))
		out.append({"key": key, "text": UiText.pick(ROWS[id]["opts"][key]), "note": _note(meta, key, cost), "why": why, "want": want})
	return out


static func _cost(meta: MetaState, key: String, items: ItemDatabase) -> int:
	return lot_price(meta, items) if key == "lot" else int({"bet": BET, "tip": TIP_COST, "hear": SONG_COST}.get(key, 0))


static func _note(meta: MetaState, key: String, cost: int) -> String:
	match key:
		"lot":
			return UiText.t("gate.note_lot") % cost
		"tip":
			var c := map_name(StringName(String(now(meta).get("map", ""))))
			return UiText.t("gate.note_tip") % [cost, c]
		"bet":
			return UiText.t("gate.note_bet") % [TRIES, HITS, BET * 2]
		"keep":
			return UiText.t("gate.note_keep") % OVER_PAY
		"redo":
			return UiText.t("gate.note_redo") % REDO_REP
		"stay":
			return UiText.t("gate.note_stay") % WARMTH
		"give":
			return UiText.t("gate.note_give") % [roundi(SMITH_LUCK * 100), roundi((1.0 - SMITH_LUCK) * 100)]
		"way", "feed", "yes", "meat":
			return UiText.t("gate.note_" + key)
	return ""


static func map_name(id: StringName) -> String:
	for c in GameFlow.load_chapters():
		if c.id == id:
			return Names.of(c)
	return String(id)


## 能给他的几件：仓库里的，食材还看食堂的食材仓库。锁着的不算
static func givable(meta: MetaState, want: StringName, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var from: Array = meta.warehouse.items()
	if want != GEAR and meta.canteen != null and meta.canteen.store != null:
		from = from + meta.canteen.store.items()
	for raw in from:
		var inst := raw as ItemInstance
		if inst == null or inst.def == null or inst.is_locked_by_player() or inst.is_loan() or P07ExpeditionBags.is_loan(inst):
			continue
		if _suits(inst, want, items):
			out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return [ItemValue.of(a.def), String(a.def.id), a.uid] < [ItemValue.of(b.def), String(b.def.id), b.uid])
	return out


static func _suits(inst: ItemInstance, want: StringName, items: ItemDatabase) -> bool:
	match want:
		FOOD:
			return inst.def.has_tag(FoodModule.TAG) or Canteen.is_ingredient(inst.def)
		MEAT:
			return Roast.is_raw_meat(inst.def)
		GEAR:
			return inst.def.rarity <= 1 and AffixFill.can_gift(inst, items)
	return false


## 选了 [param key]（要给东西的带上那件的 uid）。返回 {"ok", "got": 给了哪几件（ItemDef）, "funds": 得的金币, "say": 要念给玩家的一句, "bet": 开赌了}
static func answer(meta: MetaState, items: ItemDatabase, key: String, uid: int = ItemInstance.NONE) -> Dictionary:
	var out := {"ok": false, "got": [] as Array[ItemDef], "funds": 0, "say": "", "bet": false}
	var picked := choices(meta, items).filter(func(c: Dictionary) -> bool: return c["key"] == key and c["why"] == "")
	if picked.is_empty():
		return out
	var want: StringName = picked[0]["want"]
	var mine: ItemInstance = null
	if want != &"":
		for inst in givable(meta, want, items):
			if inst.uid == uid:
				mine = inst
		if mine == null:
			return out
	var row := now(meta)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gate_pick:%d" % int(row["seed"]))
	meta.funds -= _cost(meta, key, items)
	match key:
		"lot":
			for id in row["lot"]:
				(out["got"] as Array[ItemDef]).append(items.get_def(StringName(String(id))))
		"way":
			_next(meta)["shop"] = 1
		"bet":
			row["bet"] = {"tries": 0, "hits": 0}
			out["bet"] = true
		"feed":
			_take(meta, mine)
			var seed_id := _one_of(seeds(items), rng)
			if seed_id != &"":
				(out["got"] as Array[ItemDef]).append(items.get_def(seed_id))
		"yes":
			_next(meta)["kit"] = 1
		"give":
			var lucky := rng.randf() < SMITH_LUCK and AffixFill.gift(mine, rng.randi(), items)
			out["say"] = UiText.t("gate.smith_done" if lucky else "gate.smith_back") % Names.of(mine.def)
		"tip":
			_next(meta)["elite"] = String(row["map"])
		"keep":
			meta.funds += OVER_PAY
			out["funds"] = OVER_PAY
		"redo":
			Commissions.move_rep(meta, CORPS, REDO_REP, items)
		"hear":
			out["say"] = UiText.pick(SONGS[songs(meta)])
			meta.callers["songs"] = songs(meta) + 1
		"stay":
			_next(meta)["warm"] = 1
		"meat":
			_take(meta, mine)
			meta.callers["cat"] = 1
	if not (out["got"] as Array).is_empty():
		meta.grant_lossless(out["got"])
	if key != "bet":
		meta.callers.erase("now")
	out["ok"] = true
	meta.changed.emit()
	return out


static func _next(meta: MetaState) -> Dictionary:
	if not meta.callers.has("next"):
		meta.callers["next"] = {}
	return meta.callers["next"]


static func _take(meta: MetaState, inst: ItemInstance) -> void:
	var one: ItemContainer = meta.warehouse
	if one.get_item(inst.uid) != inst:
		one = meta.canteen.store
	if inst.stack_count() > 1:
		inst.set_stack(inst.stack_count() - 1)
	else:
		one.remove(inst.uid)
#endregion


#region 两个一样的孩子
static func bet(meta: MetaState) -> Dictionary:
	return now(meta).get("bet", {})


## 猜左边（0）还是右边（1）。返回 {"hit", "over", "won"}；赢了当场给钱
static func guess(meta: MetaState, side: int) -> Dictionary:
	var b := bet(meta)
	if b.is_empty() or side < 0 or side > 1:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gate_twin:%d:%d" % [int(now(meta)["seed"]), int(b["tries"])])
	var hit := rng.randi_range(0, 1) == side
	b["tries"] = int(b["tries"]) + 1
	b["hits"] = int(b["hits"]) + int(hit)
	var won := int(b["hits"]) >= HITS
	var over := won or int(b["tries"]) - int(b["hits"]) > TRIES - HITS
	if won:
		meta.funds += BET * 2
	if over:
		meta.callers.erase("now")
	meta.changed.emit()
	return {"hit": hit, "over": over, "won": won}
#endregion


#region 写给下一趟的
## 出发：对得上这张图的几样写进这一局、从局外划掉。返回写了没有
static func depart(run: RunState, meta: MetaState) -> bool:
	if run == null or run.map == null or run.chapter == null or meta == null or not meta.callers.has("next"):
		return false
	var next := _next(meta)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("gate_run:%s:%d" % [run.chapter.id, run.run_seed])
	var on := {}
	if next.erase("shop"):
		on["shop"] = 1
	if next.erase("warm"):
		on["warm"] = 1
	if next.has("kit") and run.chapter.id == MINE and _hide_kit(run, rng):
		next.erase("kit")
	if String(next.get("elite", "")) == String(run.chapter.id) and _raise_elite(run, rng):
		next.erase("elite")
	if next.is_empty():
		meta.callers.erase("next")
	if not on.is_empty():
		run.map.layout_meta[IN_RUN] = on
	return true


## 最深一层的一处搜索点里多放他的工具包
static func _hide_kit(run: RunState, rng: RandomNumberGenerator) -> bool:
	var at := Relics.spots(run)
	if at.is_empty():
		return false
	run.map.get_node(at[rng.randi_range(0, at.size() - 1)]).content[KIT_KEY] = true
	return true


## 一处普通战斗换成精英，打赢多掉一件
static func _raise_elite(run: RunState, rng: RandomNumberGenerator) -> bool:
	var at: Array[int] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and not n.content.has("event"):
			at.append(id)
	if at.is_empty() or run.events == null:
		return false
	var node := run.map.get_node(at[rng.randi_range(0, at.size() - 1)])
	var foe := run.events.enemy_as(node, &"elite", rng)
	if foe.is_empty():
		return false
	for key in EnemyPlacer.CONTENT_KEYS:
		node.content.erase(key)
	node.type = &"elite"
	node.content.merge(foe, true)
	if EnemyPlacer.needs_arrange(node.content):
		EnemyPlacer.arrange(node.content, run.items, rng)
	node.content[MORE_KEY] = true
	return true


## 头一次搜这里翻出来的（拿走就没了）
static func take_kit(node: MapNode, items: ItemDatabase) -> Array[StringName]:
	var out: Array[StringName] = []
	if node != null and node.content.has(KIT_KEY):
		node.content.erase(KIT_KEY)
		out.assign(KIT.filter(func(id: StringName) -> bool: return items.get_def(id) != null))
	return out


static func _has(run: RunState, key: String) -> bool:
	return run != null and run.map != null and (run.map.layout_meta.get(IN_RUN, {}) as Dictionary).has(key)


static func modify(run: RunState, ctx: RunContext) -> void:
	if _has(run, "shop"):
		ctx.fair_stock += 1


## 第一场战斗的耐力上限
static func warmth(run: RunState) -> int:
	return WARMTH if _has(run, "warm") and int(run.tally.get("battles_won", 0)) + int(run.tally.get("battles_lost", 0)) == 0 else 0


## 地图上那两处写着的字
static func labels(run: RunState) -> Dictionary:
	var out := {}
	if run != null and run.map != null:
		for id in run.map.node_ids():
			var c := run.map.get_node(id).content
			if c.has(KIT_KEY):
				out[id] = UiText.t("gate.glow")
			elif c.has(MORE_KEY) and not run.map.get_node(id).is_visited():
				out[id] = UiText.t("gate.big")
	return out
#endregion


static func name_of(id: StringName) -> String:
	return UiText.pick(ROWS[id]["names"]) if ROWS.has(id) else ""


static func says(id: StringName) -> String:
	return UiText.pick(ROWS[id]["says"]) if ROWS.has(id) else ""


## 读档：不认识的人不要，数换回整数
static func from_save(raw: Variant) -> Dictionary:
	if not raw is Dictionary or int((raw as Dictionary).get("n", 0)) <= 0:
		return {}
	var out: Dictionary = Relics.whole(raw)
	if out.has("now") and not (out["now"] is Dictionary and ROWS.has(StringName(String((out["now"] as Dictionary).get("id", ""))))):
		out.erase("now")
	out["songs"] = clampi(int(out.get("songs", 0)), 0, SONGS.size())
	if out["songs"] == 0:
		out.erase("songs")
	return out
