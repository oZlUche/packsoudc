## ITEM-STORY-01：一局里替每件装备记账，结算时才写到东西身上（[ItemStory]）。
## 账在 [member RunState.item_story]：uid → {"from": 宝箱 / 发掘 / 事件, "best": [哪种数, 多少, 对手 id], "sold": true}。局内不动物品状态。
class_name StoryLedger
extends RefCounted

const FROM := "from"
const BEST := "best"
const SOLD := "sold"


## 宝箱、发掘、事件给的一件：来历记在这里。[member RunState.item_sources] 里它们照旧没有名目（别的规则按那本账认东西）
static func note_from(run: RunState, inst: ItemInstance, from: String) -> void:
	if inst == null or not ItemStory.tracks(inst.def):
		return
	var row: Dictionary = run.item_story.get(str(inst.uid), {})
	row[FROM] = from
	run.item_story[str(inst.uid)] = row


## 一次翻找：宝箱和发掘的新东西各记来历，普通搜索另有账
static func note_haul(run: RunState, session: SearchSession) -> void:
	var from: String = {SearchSession.KIND_CHEST: ItemStory.CHEST, SearchSession.KIND_DIG: ItemStory.DIG}.get(session.kind, "")
	if from == "":
		return
	for inst in session.last_new:
		note_from(run, inst, from)


## 一场打完：每件拿自己这一场的数和本局最高的比。没有对手 id 的不记（写不出对手）
static func note_battle(run: RunState, result: BattleResult) -> void:
	var foe := String((run.events.last_battle.get("content", {}) as Dictionary).get("enemy", ""))
	var me := run.events.last_battle.get("player", null) as CombatantSpec
	if result == null or me == null or foe == "" or bool(run.events.last_battle.get("smite", false)):
		return
	var totals := totals_of(result, me)
	for it in me.items:
		var inst := run.board.get_item(it.source_uid)
		if inst == null:
			continue
		var kind := ItemStory.measure(inst.def)
		if kind == "":
			continue
		var value := StatMath.to_int(int((totals[kind] as Dictionary).get(it.source_uid, 0)))
		if value <= 0:
			continue
		var row: Dictionary = run.item_story.get(str(inst.uid), {})
		var best := [kind, value, foe]
		if ItemStory.higher(row.get(BEST, []), best):
			row[BEST] = best
			run.item_story[str(inst.uid)] = row


## 我方每件这一场的数（定点）：{哪种数: {uid: 多少}}。算不清是哪一件的功劳就没有那一项
static func totals_of(result: BattleResult, me: CombatantSpec) -> Dictionary:
	var out := {ItemStory.DAMAGE: {}, ItemStory.BLOCK: {}, ItemStory.ARMOR: {}}
	var absorbed := 0
	var armor_added := false
	for e in result.log:
		var ev := e as BattleEvent
		if ev.name == BattleEvent.RESOURCE_CHANGED:
			if ev.side == 0 and String(ev.payload.get("key", "")) == String(BattleStats.RES_ARMOR) and ev.get_int(&"delta") > 0:
				armor_added = true
			continue
		if ev.name != BattleEvent.DAMAGE:
			continue
		var key := DamageMeter.classify(ev, 0)
		if not key.is_empty() and key[0] == DamageMeter.ITEM:
			_add(out[ItemStory.DAMAGE], int(key[1]), maxi(0, ev.get_int(&"amount")) + maxi(0, ev.get_int(&"absorbed")))
		if ev.side == 0:
			if ev.get_int(&"block") > 0 and ev.get_int(DamageResolver.BLOCK_UID, 0) > 0:
				_add(out[ItemStory.BLOCK], ev.get_int(DamageResolver.BLOCK_UID), ev.get_int(&"block"))
			absorbed += maxi(0, ev.get_int(&"absorbed"))
	var wearer := sole_armor(me)
	if not armor_added and wearer > 0 and absorbed <= me.item_of(wearer).stats.total_of(BattleStats.MAX_ARMOR):
		_add(out[ItemStory.ARMOR], wearer, absorbed)
	if shields_combined(me):
		out[ItemStory.BLOCK] = {}
	return out


## 几面盾合起来挡的（马库斯协防，`CombatantSpec.block_rule`；那一项随马库斯的盾牌改动进来，没有时读到 null）：分不清是哪面的功劳
static func shields_combined(me: CombatantSpec) -> bool:
	var rule: Variant = me.get("block_rule")
	if not (rule is Callable) or not (rule as Callable).is_valid():
		return false
	return me.items.filter(func(it: CompiledItem) -> bool: return it.stats != null and it.stats.total_of(BattleStats.BLOCK) > 0).size() > 1


## 护甲全来自哪一件（uid）；两件都给、或身上另有护甲 = 0
static func sole_armor(me: CombatantSpec) -> int:
	if me.baseline != null and me.baseline.total_of(BattleStats.MAX_ARMOR) != 0:
		return 0
	var found := 0
	for it in me.items:
		if it.stats == null or it.stats.total_of(BattleStats.MAX_ARMOR) == 0:
			continue
		if found != 0:
			return 0
		found = it.source_uid
	return found


## 卖出成交：旧经历到此为止，买回来是新的一件
static func on_sold(run: RunState, inst: ItemInstance) -> void:
	if not ItemStory.tracks(inst.def):
		return
	ItemStory.forget(inst)
	run.item_story[str(inst.uid)] = {SOLD: true}


## 结算：把这一局的事写到每件身上。重复结算结果一样
static func settle(run: RunState, r: RunResult) -> void:
	var map := String(run.chapter.id) if run.chapter != null else ""
	for inst in r.carried:
		_write(run, inst, map, ItemStory.EXTRACTED)
	for inst in r.safe_items:
		_write(run, inst, map, ItemStory.EXTRACTED if r.is_extracted() else ItemStory.ENTRUSTED)
	for inst in r.sacrifice_items:
		_write(run, inst, map, ItemStory.TUCKED if String(r.destinations.get(inst.uid, {}).get("by", "")) == FalseBottom.KEY else ItemStory.SACRIFICED)
	for inst in r.lost_items:
		_write(run, inst, map, "")


## LINK-01：接着走之前送回营的一件，照带出写
static func sent_home(run: RunState, inst: ItemInstance) -> void:
	_write(run, inst, String(run.chapter.id), ItemStory.EXTRACTED)


static func _write(run: RunState, inst: ItemInstance, map: String, back: String) -> void:
	if not ItemStory.tracks(inst.def):
		return
	var row: Dictionary = run.item_story.get(str(inst.uid), {})
	var source := String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))
	if bool(row.get(SOLD, false)):
		source = ItemStory.SHOP
	elif not ItemStory.FROM_RUN.has(source):
		source = String(row.get(FROM, source))
	if ItemStory.FROM_RUN.has(source) and map != "":
		ItemStory.begin(inst, source, map)
	ItemStory.offer_best(inst, row.get(BEST, []))
	ItemStory.set_back(inst, back)


## 存档读回来：坏的行丢掉，数字还原成整数
static func read(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for key in raw:
		if not (raw[key] is Dictionary):
			continue
		var row := {}
		if raw[key].get(FROM) is String and ItemStory.LEDGER.has(raw[key][FROM]):
			row[FROM] = raw[key][FROM]
		if (raw[key] as Dictionary).get(SOLD, null) is bool and raw[key][SOLD]:
			row[SOLD] = true
		var best := ItemStory.clean_best((raw[key] as Dictionary).get(BEST, null))
		if not best.is_empty():
			row[BEST] = best
		if not row.is_empty():
			out[String(key)] = row
	return out


static func _add(into: Dictionary, uid: int, amount: int) -> void:
	into[uid] = int(into.get(uid, 0)) + amount
