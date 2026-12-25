## CHARM-ID-01：蒙尘的护符（[OldCharm]）在一局里从哪来、什么时候开出来
class_name OldCharmRun
extends RefCounted

## 每次普通搜索多翻出一枚的机会（百分之几）；多半是优良
const SEARCH_PCT := 12
const SEARCH_RARITY := [80, 20]     # 优良、稀有
## 打赢精英多掉一枚稀有的机会；首领必掉一枚史诗
const ELITE_PCT := 35


static func on(run: RunState) -> bool:
	return run != null and run.build_sample and run.chapter != null and run.chapter.charm_share > 0.0 and Pace.on(run, "old_charms")


## 搜完一次：另用自己的随机数，不动搜索本来的那一份。[param found] = 这一次报出去的清单，多的这枚也写进去
static func searched(run: RunState, session: SearchSession, node_id: int, found: Array[StringName] = []) -> void:
	if not on(run) or session.detached or session.last_new.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, "old_charm", node_id, session.searches_done])
	if rng.randf() * 100.0 >= SEARCH_PCT * run.chapter.charm_share:
		return
	var id := OldCharm.DUSTY[OldCharm._pick(rng, SEARCH_RARITY)]
	var inst := _put(session.haul_box, id, run.items, rng.randi())
	if inst != null:
		session.last_new.append(inst)
		session.found.append(id)
		found.append(id)


## 打赢了，掉落摆出来之前
static func looted(run: RunState, corpse: GridInventory, node_id: int) -> void:
	if not on(run) or corpse == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, "old_charm_loot", node_id, run.loot_commits])
	match String(run.events.last_battle.get("type", "")):
		"core":
			_put(corpse, OldCharm.DUSTY[2], run.items, rng.randi())
		"elite":
			if rng.randf() * 100.0 < ELITE_PCT:
				_put(corpse, OldCharm.DUSTY[1], run.items, rng.randi())


## 放得下就按抽到的形状放，放不下缩成一格；一格都没有就算了
static func _put(box: GridInventory, id: StringName, db: ItemDatabase, p_seed: int) -> ItemInstance:
	for shaped: bool in [true, false]:
		var inst := ItemInstance.create(db.get_def(id), 0)
		OldCharm.seed_it(inst, p_seed, shaped)
		if box.try_add(inst, true):
			return inst
	return null


## 打完一场：挨着的武器命中几下、挨着的盾挡下多少。先满哪样按哪样开，两样同时满算命中的
static func on_battle(run: RunState, result: BattleResult) -> void:
	if run == null or run.board == null or result == null or result.log.is_empty() or bool(run.events.last_battle.get("smite", false)):
		return
	var safe := SafeModule.of(run)
	var mine := run.board.items().filter(func(it: ItemInstance) -> bool:
		return OldCharm.is_dusty(it.def) and not it.is_staked() and (safe == null or not safe.is_sealed(it.uid)))
	if mine.is_empty():
		return
	mine.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	var tally := ItemChangeRun._tally(result)
	for inst: ItemInstance in mine:
		OldCharm.seed_it(inst, hash([run.run_seed, inst.uid]), false)
		var hits := 0
		var blocked := 0
		for uid in RuleBreakers.touching(run.board, inst):
			hits += int((tally["hits"] as Dictionary).get(uid, 0))
			blocked += int((tally["blocked"] as Dictionary).get(uid, 0))
		var by_hits := OldCharm.add(inst, OldCharm.ATTACK, hits)
		var by_block := OldCharm.add(inst, OldCharm.GUARD, StatMath.to_int(blocked))
		if not by_hits and not by_block:
			continue
		var group := OldCharm.ATTACK if by_hits else OldCharm.GUARD
		var was := inst.def
		OldCharm.identify(run.board, inst, OldCharm.result(inst, group, group), run.items)
		run.change_news.append({"inst": inst, "was": was, "gifts": [] as Array[ItemInstance], "title": UiText.t("old_charm.title")})
