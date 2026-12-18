## MOD-316：秒杀收尾与实际战斗的结算差异（只读明细）。同一份挂战（NodeEvents.pending_battle）在局上走一条路：
## 秒杀（smite_pending_battle）或真打（start_pending_battle），记下这条路发出的通知与收尾：battle_finished 的胜负标记与
## 战斗结果胜方、last_battle 的 smite / battle_id、战利品交接（loot_ready 几次、尸体里的件）、进账、首领倒下、精英宝箱、
## 搜索会话是接着开还是收掉、点用没用过、局内经验与晶石次数（棋盘上带耐久的那几件）。compare 列出两条路哪些不一样。
## 不改秒杀来源、战斗引擎与胜场统计；只在调用方给的局（通常是同一存档读出来的副本）上走一次原入口。
class_name Mod316Smite
extends RefCounted

const K := preload("res://core/run/mod_316/mod316_keys.gd")
const SMITE := "smite"
const FIGHT := "fight"


## 局此刻的读数：等着的一场、点、会话、钱、经验、晶石次数
static func facts(run: RunState, node_id: int = -1) -> Dictionary:
	var ev := run.events
	var nid := node_id
	if nid < 0 and not ev.pending_battle.is_empty():
		nid = int(ev.pending_battle["node"])
	var node: MapNode = run.map.get_node(nid) if nid >= 0 and run.map.has_node(nid) else null
	var lv := LevelModule.of(run)
	var charges := {}
	if run.board != null:
		for inst in run.board.items():
			var it := inst as ItemInstance
			if it != null and it.def != null and it.def.wear != null:
				charges[str(it.uid)] = int(it.state.get(WearProfile.CHARGES_KEY, it.def.wear.max_charges))
	var session := ev.current_search
	return {"node": nid, "pending": not ev.pending_battle.is_empty(), "kind": String(ev.pending_battle.get("kind", "")),
		"type": String(ev.pending_battle.get("type", "")), "visited": node != null and node.is_visited(),
		"session": session != null, "searches_done": session.searches_done if session != null else -1,
		"wallet": run.wallet.balance if run.wallet != null else 0, "xp": lv.xp if lv != null else 0.0,
		"charges": charges, "vitality": run.vitality.current if run.vitality != null else 0,
		"event": String(ev.pending_event().id) if ev.pending_event() != null else ""}


## 在 [param run] 上走一条路（[constant SMITE] 或 [constant FIGHT]），返回这条路的收尾明细
static func go(run: RunState, mode: String, raw: Variant = {}) -> Dictionary:
	var sw := K.resolve(raw)
	if not sw["on"]:
		return sw
	if run == null or run.events == null:
		return {"on": true, "why": "no_run"}
	if mode != SMITE and mode != FIGHT:
		return {"on": true, "why": "bad_mode"}
	var ev := run.events
	var before := facts(run)
	var seq: Array = []
	var notes := {"finished": [], "loot": [], "reward": [], "boss": 0, "chest": 0, "search_shown": 0, "closed": []}
	var on_fin := func(_n: MapNode, r: BattleResult, won: bool) -> void:
		(notes["finished"] as Array).append({"won": won, "winner": r.winner if r != null else -1})
		seq.append("finished")
	var on_loot := func(_n: MapNode, corpse: GridInventory) -> void:
		var ids: Array = []
		if corpse != null:
			for inst in corpse.items():
				ids.append(String((inst as ItemInstance).def.id))
		ids.sort()
		(notes["loot"] as Array).append(ids)
		seq.append("loot")
	var on_pay := func(_n: MapNode, amount: int) -> void:
		(notes["reward"] as Array).append(amount)
		seq.append("reward")
	var on_boss := func(_n: MapNode) -> void:
		notes["boss"] = int(notes["boss"]) + 1
	var on_chest := func(_n: MapNode) -> void:
		notes["chest"] = int(notes["chest"]) + 1
	var on_shown := func(_n: MapNode, _s: SearchSession) -> void:
		notes["search_shown"] = int(notes["search_shown"]) + 1
	var on_closed := func(_n: MapNode, _h: GridInventory, why: StringName) -> void:
		(notes["closed"] as Array).append(String(why))
	ev.battle_finished.connect(on_fin)
	ev.loot_ready.connect(on_loot)
	ev.rewarded.connect(on_pay)
	ev.boss_defeated.connect(on_boss)
	ev.chest_shown.connect(on_chest)
	ev.search_shown.connect(on_shown)
	ev.search_closed.connect(on_closed)
	var ok := ev.smite_pending_battle() if mode == SMITE else ev.start_pending_battle()
	ev.battle_finished.disconnect(on_fin)
	ev.loot_ready.disconnect(on_loot)
	ev.rewarded.disconnect(on_pay)
	ev.boss_defeated.disconnect(on_boss)
	ev.chest_shown.disconnect(on_chest)
	ev.search_shown.disconnect(on_shown)
	ev.search_closed.disconnect(on_closed)
	var after := facts(run, int(before["node"]))
	var last := ev.last_battle
	var fin: Array = notes["finished"]
	var used := {}
	for uid in before["charges"]:
		var d := int(before["charges"][uid]) - int((after["charges"] as Dictionary).get(uid, before["charges"][uid]))
		if d != 0:
			used[uid] = d
	return {"on": true, "why": "ok" if ok else "no_pending", "mode": mode, "ok": ok, "before": before, "after": after,
		"order": seq, "finished": fin.size(),
		"notice_won": fin.size() > 0 and bool(fin[0]["won"]), "acted_won": fin.size() > 0 and int(fin[0]["winner"]) == 0,
		"smite": bool(last.get("smite", false)) if ok else false,
		"battle_id": String(last.get("battle_id", "")) if ok else "", "battle_keyed": ok and last.has("battle_id"),
		"loot_handed": (notes["loot"] as Array).size(), "loot": (notes["loot"] as Array)[0] if not (notes["loot"] as Array).is_empty() else [],
		"reward": notes["reward"], "wallet_delta": int(after["wallet"]) - int(before["wallet"]),
		"boss": notes["boss"], "chest": notes["chest"], "search_shown": notes["search_shown"], "closed": notes["closed"],
		"visited": after["visited"], "pending_left": after["pending"], "session_after": after["session"],
		"xp_delta": float(after["xp"]) - float(before["xp"]), "charges_used": used,
		"vitality_delta": int(after["vitality"]) - int(before["vitality"]), "event_after": after["event"]}


const COMPARE := ["ok", "finished", "notice_won", "acted_won", "smite", "loot_handed", "loot", "reward", "wallet_delta", "boss", "chest",
	"search_shown", "closed", "visited", "pending_left", "session_after", "xp_delta", "charges_used", "vitality_delta", "event_after", "order"]


## 两条路的差：{same: [键], differ: [{key, smite, fight}], keys}；battle_id 只比 last_battle 里有没有这一格
static func compare(smite: Dictionary, fight: Dictionary) -> Dictionary:
	var same: Array = []
	var differ: Array = []
	for k in COMPARE:
		var a: Variant = smite.get(k)
		var b: Variant = fight.get(k)
		if var_to_str(a) == var_to_str(b):
			same.append(k)
		else:
			differ.append({"key": k, "smite": a, "fight": b})
	var ia := bool(smite.get("battle_keyed", false))
	var ib := bool(fight.get("battle_keyed", false))
	if ia == ib:
		same.append("battle_id")
	else:
		differ.append({"key": "battle_id", "smite": ia, "fight": ib})
	return {"same": same, "differ": differ, "keys": differ.map(func(r: Dictionary) -> String: return String(r["key"]))}
