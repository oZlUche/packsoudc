## MOD-605 野兽战前交谈：资格（按钮该不该出、提交时还算不算）、赠物预测与一局的读数。只读，不改宿主状态。
## 宿主：NatureCyclePerk.prebattle_actions / prebattle_apply，NodeEvents.pending_battle / skip_pending_battle，NatureGifts.pool / roll / rng_for / give。
class_name Mod605Talk
extends RefCounted

const CARD := &"god_nature_talk"
const OPTION := &"talk"
const FAITH := &"nature"

## 资格不成立的原因（按宿主判的先后）
const WHY_TEXT := {
	"no_altar": "没有神坛模块",
	"paused": "信仰效果暂停",
	"not_nature": "奉的不是自然之神",
	"no_level": "没有等级模块",
	"no_card": "没拿「动物交谈」",
	"core": "首领战（核心点）",
	"no_events": "没有节点事件",
	"no_pending": "没有等着开打的一场",
	"no_spec": "对手编不出来",
	"no_enemy": "敌人表里查不到",
	"not_beast": "对手不是野兽",
	"node_gone": "等着的那一场找不到点",
}


## 按宿主同样的判法：这一场现在给不给「交谈」。空串 = 给
static func why_not(run: RunState, type: StringName) -> String:
	if run == null:
		return "no_events"
	var altar := AltarModule.of(run)
	if altar == null:
		return "no_altar"
	if altar.paused:
		return "paused"
	var def := run.active_faith()
	if def == null or def.id != FAITH:
		return "not_nature"
	var lv := LevelModule.of(run)
	if lv == null:
		return "no_level"
	if not lv.has_card(CARD):
		return "no_card"
	if type == &"core":
		return "core"
	if run.events == null:
		return "no_events"
	if run.events.pending_battle.is_empty():
		return "no_pending"
	if run.events.pending_battle_spec() == null:
		return "no_spec"
	var en := enemy_def(run)
	if en == null:
		return "no_enemy"
	if en.species != &"beast":
		return "not_beast"
	return ""


static func enemy_id(run: RunState) -> StringName:
	if run == null or run.events == null or run.events.pending_battle.is_empty():
		return &""
	return StringName(String((run.events.pending_battle.get("content", {}) as Dictionary).get("enemy", "")))


static func enemy_def(run: RunState) -> EnemyDef:
	var id := enemy_id(run)
	if id == &"" or run.events.enemies == null:
		return null
	return run.events.enemies.enemy(id)


static func pending_type(run: RunState) -> StringName:
	if run == null or run.events == null or run.events.pending_battle.is_empty():
		return &""
	return StringName(String(run.events.pending_battle.get("type", "battle")))


## 宿主现在给不给（所有信仰效果的 prebattle_actions 里有没有 talk）
static func host_offers(run: RunState, type: StringName) -> bool:
	var altar := AltarModule.of(run) if run != null else null
	if altar == null:
		return false
	for p in altar.perks():
		for a in (p as FaithPerk).prebattle_actions(run, type):
			if a["option"] == OPTION:
				return true
	return false


## 提交那一刻宿主会怎么走：
## refuse = 什么都不动；roll_only = 抽了赠物（编号 +1）但跳战失败、什么都没给；skip = 跳战，给不给看池子
static func submit_plan(run: RunState) -> Dictionary:
	if run == null or run.events == null or run.events.pending_battle.is_empty():
		return {"path": "refuse", "why": "no_pending"}
	var type := pending_type(run)
	var why := why_not(run, type)
	if why != "":
		return {"path": "refuse", "why": why}
	var pr := predict(run)
	if run.events.pending_battle_node() == null:
		return {"path": "roll_only", "why": "node_gone", "predict": pr}
	return {"path": "skip", "why": "", "predict": pr}


## 下一次交谈抽什么：池子、权重、这一局第几次给、按宿主的种子现算（不动 gift_n）
static func predict(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	var pool := NatureGifts.pool(run, NatureGifts.NATURE)
	var w := NatureGifts.weights_of(lv, CARD, NatureGifts.WEIGHTS_WIDE)
	var n := int(lv.god_state.get("gift_n", 0)) if lv != null else 0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:nature:%s:%d" % [run.run_seed, "talk", n])
	var def := NatureGifts.roll(pool, w, rng)
	var tiers := [0, 0, 0, 0, 0]
	for d in pool:
		tiers[clampi(d.rarity, 0, 4)] += 1
	return {"pool": pool.size(), "tiers": tiers, "weights": Array(w), "n": n, "def": String(def.id) if def != null else ""}


## 一局此刻的读数：赠物编号、上次交谈、地上 / 背包的编号、等着的一场、随机流计数
static func snap(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	var ground: Array[int] = []
	for it in run.storage.items():
		ground.append((it as ItemInstance).uid)
	var board: Array[int] = []
	for it in run.board.items():
		board.append((it as ItemInstance).uid)
	var streams: Dictionary = {}
	if run.rng != null:
		streams = (run.rng.to_dict().get("counters", {}) as Dictionary).duplicate(true)
	return {"gift_n": int(lv.god_state.get("gift_n", 0)) if lv != null else -1, "talk_last": String(lv.god_state.get("talk_last", "")) if lv != null else "",
		"ground": ground, "board": board, "pending": not run.events.pending_battle.is_empty(), "pending_node": int(run.events.pending_battle.get("node", -1)),
		"here": run.current_node().id if run.current_node() != null else -1, "streams": streams, "next_uid": ItemInstance._next_uid}


## 两次读数之间：赠物编号、随机流、地上多了哪些
static func delta(a: Dictionary, b: Dictionary) -> Dictionary:
	var new_ground: Array[int] = []
	for u in b["ground"]:
		if not (a["ground"] as Array).has(u):
			new_ground.append(int(u))
	var new_board: Array[int] = []
	for u in b["board"]:
		if not (a["board"] as Array).has(u):
			new_board.append(int(u))
	var moved: Array[String] = []
	var sa: Dictionary = a["streams"]
	var sb: Dictionary = b["streams"]
	for k in sb:
		if int(sb[k]) != int(sa.get(k, 0)):
			moved.append("%s %d→%d" % [k, int(sa.get(k, 0)), int(sb[k])])
	moved.sort()
	return {"gift_n": int(b["gift_n"]) - int(a["gift_n"]), "talk_last": b["talk_last"] if b["talk_last"] != a["talk_last"] else "",
		"new_ground": new_ground, "new_board": new_board, "pending_cleared": bool(a["pending"]) and not bool(b["pending"]), "streams": moved}


static func text(why: String) -> String:
	return String(WHY_TEXT.get(why, why)) if why != "" else "给"
