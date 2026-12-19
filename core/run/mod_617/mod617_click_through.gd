## MOD-617：初种「继续培育」（不弹「获得」）/「采摘」（弹「获得」）之后，同一个选牌窗接着摆下一批牌，
## 旧的一下点击会不会跨批落在下一批的牌上。这里只放逻辑层的只读快照（等级模块、物品实例）；
## 命中判定和副本面板是界面层的，放在 tools/mod_617_guarded_panel.gd（逻辑层不认识界面的类）。
class_name Mod617ClickThrough
extends RefCounted

const KEEP := "god_nature_seed_keep"
const PICK := "god_nature_seed_pick"


## 这一刻选牌相关的读数
static func snap(lv: LevelModule) -> Dictionary:
	if lv == null:
		return {}
	var cur := lv.current_pick()
	return {"level": lv.level(), "pending": lv.pending(), "picks_done": lv.picks_done, "offer": lv.offer_ids.duplicate(), "draws": lv.draws,
		"seed_offer": lv.seed_offer(), "due": NatureCyclePerk.choice_due(lv), "stage": NatureCyclePerk.seed_stage(lv),
		"pts": int(lv.god_state.get(NatureCyclePerk.SEED_PTS, 0)),
		"current": "seed" if bool(cur.get("seed", false)) else ("qual" if bool(cur.get("qual", false)) else ("normal" if not cur.is_empty() else "")),
		"taken": lv.taken.duplicate()}


static func is_seed_batch(ids: Array) -> bool:
	return ids.size() == 2 and String(ids[0]) == KEEP and String(ids[1]) == PICK


## 棋盘和地上的全部物品实例 uid → [容器, def id]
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


static func gained(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for uid in after.keys():
		if not before.has(uid):
			out[uid] = after[uid]
	return out
