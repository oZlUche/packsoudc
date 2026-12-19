## MOD-604：自然之神【初种】的「继续培育 / 采摘」与普通升级同时欠着、共用一个选牌窗时的交接 —— 只读快照与对照。
##
## 不改优先级、不改宿主：只读 [LevelModule] 的 offer_ids / offer_qual / picks_done / pending / current_pick、
## [NatureCyclePerk] 的阶段、点数、待选标记，和这一局棋盘 + 地上的物品实例（看采摘给的那一件在哪、有没有重复给）。
class_name Mod604SeedQueue
extends RefCounted

const KEEP := "god_nature_seed_keep"
const PICK := "god_nature_seed_pick"


## 这一刻选牌相关的读数
static func snap(lv: LevelModule) -> Dictionary:
	if lv == null:
		return {}
	var cur := lv.current_pick()
	return {"level": lv.level(), "pending": lv.pending(), "picks_done": lv.picks_done, "qual_done": lv.qual_done,
		"offer": lv.offer_ids.duplicate(), "offer_qual": lv.offer_qual, "seed_offer": lv.seed_offer(),
		"due": NatureCyclePerk.choice_due(lv), "stage": NatureCyclePerk.seed_stage(lv), "pts": int(lv.god_state.get(NatureCyclePerk.SEED_PTS, 0)),
		"current": "seed" if bool(cur.get("seed", false)) else ("qual" if bool(cur.get("qual", false)) else ("normal" if not cur.is_empty() else "")),
		"rerolls": [lv.rerolls_used, lv.rerolls_left()], "skips": [lv.skips_used, lv.skips_left()], "removals": [lv.removals_used, lv.removals_left()],
		"draws": lv.draws, "seed_last": String(lv.god_state.get("seed_last", "")), "taken": lv.taken.duplicate()}


## 这一批是不是初种那两张
static func is_seed_batch(ids: Array) -> bool:
	return ids.size() == 2 and String(ids[0]) == KEEP and String(ids[1]) == PICK


## 前后两份快照里变了的键：{键: [前, 后]}
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k in b.keys():
		if str(a.get(k)) != str(b.get(k)):
			out[k] = [a.get(k), b.get(k)]
	return out


## 棋盘和地上的全部物品实例 uid → [容器, def id]（看采摘给的那一件落在哪）
static func items(run: RunState) -> Dictionary:
	var out := {}
	if run == null:
		return out
	for pair in [["board", run.board], ["ground", run.storage]]:
		var c: ItemContainer = pair[1]
		if c == null:
			continue
		for inst in c.items():
			out[(inst as ItemInstance).uid] = [pair[0], String((inst as ItemInstance).def.id)]
	return out


## 新多出来的实例（后 − 前）
static func gained(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for uid in after.keys():
		if not before.has(uid):
			out[uid] = after[uid]
	return out


## 两条路径各自的先后：一串快照里依次摆出来的批次（去掉连续重复）。返回 ["normal" | "seed" | "qual", ...]
static func order(snaps: Array) -> Array[String]:
	var out: Array[String] = []
	var last := ""
	for s in snaps:
		var d := s as Dictionary
		var ids: Array = d.get("offer", [])
		if ids.is_empty():
			last = ""
			continue
		var kind := "seed" if is_seed_batch(ids) else ("qual" if bool(d.get("offer_qual", false)) else "normal")
		var key := kind + str(ids)
		if key != last:
			out.append(kind)
			last = key
	return out
