## TRANSFORM-01：会变样的东西（[ItemChange]）在一局里什么时候记数、什么时候变。
## 只算放在背包里、没封进托付格、没押出去的；变了的写进 [member RunState.change_news]，地图空下来弹一张
class_name ItemChangeRun
extends RefCounted


## 背包里还没变的那些，按编号
static func _mine(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if run == null or run.board == null:
		return out
	var safe := SafeModule.of(run)
	for it: ItemInstance in run.board.items():
		if not ItemChange.row_of(it).is_empty() and not it.is_staked() and (safe == null or not safe.is_sealed(it.uid)):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


static func waiting(run: RunState) -> bool:
	return run != null and not run.is_over() and _mine(run).any(func(it: ItemInstance) -> bool: return ItemChange.done(it))


## 打完一场
static func on_battle(run: RunState, result: BattleResult, won: bool) -> void:
	var foe := String((run.events.last_battle.get("content", {}) as Dictionary).get("enemy", ""))
	var fought := result != null and not result.log.is_empty() and not bool(run.events.last_battle.get("smite", false))
	var tally := _tally(result) if fought else {}
	for it in _mine(run):
		match String(ItemChange.row_of(it)["by"]):
			ItemChange.HITS:
				ItemChange.add(it, int((tally.get("hits", {}) as Dictionary).get(it.uid, 0)))
			ItemChange.BLOCKED:
				ItemChange.add(it, StatMath.to_int(int((tally.get("blocked", {}) as Dictionary).get(it.uid, 0))))
			ItemChange.ALONE:
				if fought and ItemChange.alone(run.board, it):
					ItemChange.add(it, 1)
			ItemChange.FED:
				if fought and won and ItemChange.fed(run.board, it):
					ItemChange.add(it, 1)
			ItemChange.FOES:
				ItemChange.meet(it, foe)
	settle(run)


## 我方每件命中几下、每面盾挡下多少（定点）
static func _tally(result: BattleResult) -> Dictionary:
	var hits := {}
	var blocked := {}
	for e: BattleEvent in result.log:
		if e.name != BattleEvent.DAMAGE or e.get_bool(&"cancelled", false):
			continue
		if e.side == 1 and e.get_int(&"source_side", -1) == 0 and DamagePacket.event_is_attack(e):
			hits[e.get_int(&"uid")] = int(hits.get(e.get_int(&"uid"), 0)) + 1
		elif e.side == 0 and e.get_int(&"block") > 0:
			var by := e.get_int(DamageResolver.BLOCK_UID)
			blocked[by] = int(blocked.get(by, 0)) + e.get_int(&"block")
	return {"hits": hits, "blocked": blocked}


## 走了一步：路上穿过的点也算
static func on_moved(run: RunState, intent: MoveIntent) -> void:
	for it in _mine(run):
		if String(ItemChange.row_of(it)["by"]) == ItemChange.STEPS:
			ItemChange.add(it, 1 + intent.passes_through.size())


## 够了数的都变；放不下的留着等。回这次有没有东西变了
static func settle(run: RunState) -> bool:
	if run == null or run.items == null or run.is_over():
		return false
	var news := false
	for it in _mine(run):
		if not ItemChange.done(it):
			continue
		var was := it.def
		if it.def.id == ItemChange.SACK:
			var gifts := _open(run, it)
			if not gifts.is_empty():
				run.change_news.append({"inst": null, "was": was, "gifts": gifts})
				news = true
		elif ItemChange.change(run.board, it, run.items.get_def(ItemChange.row_of(it)["to"])):
			run.change_news.append({"inst": it, "was": was, "gifts": [] as Array[ItemInstance]})
			news = true
	return news


## 解开口袋：三件稀有掉在脚下，口袋没了。里面是什么只看这一局的种子和这只口袋，读档重来一样
static func _open(run: RunState, sack: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if run.storage == null:
		return out
	var pool: Array[ItemDef] = []
	for d in NatureGifts._base(run):
		if d.rarity == ItemChange.SACK_RARITY:
			pool.append(d)
	if pool.is_empty():
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, sack.uid, "sack"])
	for _i in ItemChange.SACK_COUNT:
		var got := ItemInstance.create(pool[rng.randi_range(0, pool.size() - 1)])
		if run.storage.insert(got):
			out.append(got)
	if not out.is_empty():
		run.board.remove(sack.uid)
	return out


## 册子认得眼前这个对手：编译我方时加一条
static func read_books(run: RunState, spec: CombatantSpec) -> void:
	if run.events == null:
		return
	var foe := run.events.fight_foe
	if foe == "":
		foe = String((run.events.pending_battle.get("content", {}) as Dictionary).get("enemy", ""))
	var pct := ItemChange.book_pct(run.board, foe)
	if pct > 0:
		spec.amps.append(DamageAmp.make(&"item_book", float(pct)))
