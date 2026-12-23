## ROLE-GAMBLER-01 赌徒的赌桌（docs/plans/2026-12-15-gambler.md「选择循环」「猜大小」「赌输赢」）：始终一手，押定后由下一次合格行为判定，结完再选下一手。
##
## 账记在 `map.layout_meta[KEY]`（跟着图存读）：
## `{"seq": 押过几手, "base10": 本图猜大小的线 ×10, "hand": 桌上这一手, "last": 上一手怎么押的, "result": 上一手的结果}`。
## 一手分两步：**判定**（[method on_search] / [method on_battle]，当场锁进 hand）→ **兑付**（[method pay]，搜索与回放给玩家看完、
## 该扣的体力扣完再发）。兑付时先清 hand 再动钱包，两样在同一份存档里，读档不会再结一次。
extends RefCounted

const Bet := preload("res://core/run/gambler_search_bet.gd")
const CHARACTER := &"gambler"
const KEY := "gambler"
## 两种赌局
const SEARCH := "search"
const FIGHT := "fight"
## 猜大小的两个方向；赌输赢的两个方向
const HIGH := "high"
const LOW := "low"
const WIN := "win"
const LOSE := "lose"
## 一手的结果
const WON := "won"
const LOST := "lost"
const TIED := "tied"
const FORFEIT := "forfeit"
## 战败扣体力的缘由（[NodeEvents] 写的）
const LOSS_REASON := &"battle_lost"
## 取整前补这么多，免得 22 算成 21.999…
const EPS := 0.000001
## 还能发生战斗的点
const FIGHT_TYPES: Array[StringName] = [&"battle", &"elite", &"core", &"search", &"random"]
const SEARCH_TYPES: Array[StringName] = [&"search", &"random"]


static func active(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER and run.map != null


static func state(run: RunState) -> Dictionary:
	var meta := run.map.layout_meta
	if not (meta.get(KEY) is Dictionary):
		meta[KEY] = {"seq": 0, "hand": {}, "last": {}, "result": {}}
	return meta[KEY]


static func hand(run: RunState) -> Dictionary:
	return state(run).get("hand", {}) if active(run) else {}


static func result(run: RunState) -> Dictionary:
	return state(run).get("result", {}) if active(run) else {}


#region 猜大小：线与赔率（只读公开配置）
## 在 [param node] 上第 [param k] 次（0 起）搜，各种件数的机会 `[[件数, 机会]…]`。遇敌空手 = 0 件
static func odds(run: RunState, node: MapNode, k: int) -> Array:
	var rules: SearchRules = run.node_rules.search if run.node_rules != null else null
	if rules == null or node == null:
		return []
	var met := rules.encounter_chance(k)
	if node.content.has("search_curve"):
		var curve: Array = node.content["search_curve"]
		met = clampf(float(curve[mini(k, curve.size() - 1)]), 0.0, 1.0) if not curve.is_empty() else 0.0
	if run.pool == null and not node.content.has("encounter"):
		met = 0.0
	var by_count := {0: met}
	var least := SearchSession.floor_for(node, rules, run.events.difficulty_def).size()
	var lo := rules.items_per_search.x
	var hi := maxi(lo, rules.items_per_search.y)
	for n in range(lo, hi + 1):
		var got := maxi(n, least)
		by_count[got] = float(by_count.get(got, 0.0)) + (1.0 - met) / float(hi - lo + 1)
	var out: Array = []
	for n in by_count:
		if float(by_count[n]) > 0.0:
			out.append([int(n), float(by_count[n])])
	return out


static func _is_search(node: MapNode) -> bool:
	return node.type == &"search"


## 本图猜大小的线 ×10：已标明的搜索点首次搜索的平均件数，四舍五入到一位小数。第一次问时定下，不跟着搜过的点变。没有搜索规则 = -1
static func line10(run: RunState) -> int:
	var st := state(run)
	if st.has("base10"):
		return int(st["base10"])
	var sum := 0.0
	var n := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not _is_search(node):
			continue
		var rows := odds(run, node, 0)
		if rows.is_empty():
			continue
		n += 1
		for row in rows:
			sum += float(row[0]) * float(row[1])
	st["base10"] = roundi(sum / n * 10.0) if n > 0 else -1
	return int(st["base10"])


## 押大至少要几件、押小至多几件
static func high_from(base10: int) -> int:
	@warning_ignore("integer_division")
	return base10 / 10 + 1


static func low_to(base10: int) -> int:
	@warning_ignore("integer_division")
	return (base10 + 9) / 10 - 1


## 正好几件算和局；-1 = 不会和
static func tie_at(base10: int) -> int:
	@warning_ignore("integer_division")
	return base10 / 10 if base10 % 10 == 0 else -1


## 在这个点上第 [param k] 次搜，押 [param side] 的赔率：`{"p": 猜中, "q": 猜错, "net": 猜中净赚}`。
## 净赚 = 押金 × [member EconomyRules.gambler_search_edge] × 猜错 ÷ 猜中，向下取整（越稳赚得越少）。没有规则 = 空
static func quote(run: RunState, node: MapNode, k: int, side: String, stake: int) -> Dictionary:
	var rows := odds(run, node, k)
	if rows.is_empty():
		return {}
	var base := line10(run)
	var p := 0.0
	var q := 0.0
	for row in rows:
		match _search_status(int(row[0]), side, base):
			WON:
				p += float(row[1])
			LOST:
				q += float(row[1])
	var net := 0
	if p > 0.0:
		net = floori(stake * _edge(run) * q / p + EPS)
	return {"p": p, "q": q, "net": net}


static func _edge(run: RunState) -> float:
	return run.economy.gambler_search_edge if run.economy != null else 1.0


static func _search_status(count: int, side: String, base10: int) -> String:
	return String(Bet.resolve({"stake": 1, "baseline_tenths": base10, "direction": side}, count, &"search").get("status", TIED))


## 下注窗列的几类搜索点：`[{"advanced": 高危, "p", "q", "net"}…]`，还没去过、已标明的点里有哪几类就列哪几类
static func quotes(run: RunState, side: String, stake: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen := {}
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not _is_search(node) or node.is_visited():
			continue
		var adv := SearchSession.is_advanced(node)
		if seen.has(adv):
			continue
		seen[adv] = true
		var row := quote(run, node, 0, side, stake)
		if row.is_empty():
			continue
		row["advanced"] = adv
		out.append(row)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return not a["advanced"] and b["advanced"])
	return out


## 站在 [param node] 上要接着搜时，这个方向是不是必中（不会猜错，只可能中或和，不开局）；[param node] 空 = 看全图标明的几类是不是都必中
static func certain(run: RunState, side: String, node: MapNode = null) -> bool:
	var rows: Array[Dictionary] = quotes(run, side, 1) if node == null else ([quote(run, node, searched(node), side, 1)] as Array[Dictionary])
	return not rows.is_empty() and rows.all(func(r: Dictionary) -> bool: return float(r.get("p", 0.0)) > EPS and float(r.get("q", 0.0)) <= EPS)


static func searched(node: MapNode) -> int:
	return int(node.content.get("searches", 0))


## 这个点还能不能接着搜（开着的会话说了算）
static func searching(run: RunState) -> MapNode:
	var s := run.events.current_search
	return s.node if s != null and s.kind == SearchSession.KIND_SEARCH and not s.detached and s.can_search() else null
#endregion


#region 下注
## 这一手最多押多少（本图上限与钱包取小；地图规模、难度在规则稿里算）
static func cap(run: RunState) -> int:
	var scale := run.scale_id()
	if scale not in [&"small", &"medium", &"large"]:
		scale = &"medium"
	var level := run.difficulty.level if run.difficulty != null else 0
	return int(Bet.make_offer(run.wallet.balance, scale, clampi(level, 0, 12), maxi(0, line10(run))).get("cap", 0))


## 现在能开哪几种局。一种都没有 = 不逼着选
static func games(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if not active(run):
		return out
	if line10(run) >= 0 and (searching(run) != null or _any_left(run, SEARCH_TYPES)) and not (certain(run, HIGH, searching(run)) and certain(run, LOW, searching(run))):
		out.append(SEARCH)
	if run.hunters != null or searching(run) != null or _any_left(run, FIGHT_TYPES):
		out.append(FIGHT)
	return out


static func _any_left(run: RunState, types: Array[StringName]) -> bool:
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not node.is_visited() and node.type in types:
			return true
	return false


## 该选下一手了：桌上没有押着的，也还有局可开
static func due(run: RunState) -> bool:
	return active(run) and run.phase == RunState.Phase.ON_MAP and hand(run).is_empty() and not games(run).is_empty()


## 押定。[param stake] 只有身无分文时才能是 0（空押：照常判定，不赚不赔）。返回空串 = 押上了，否则是哪里不对（代码用）
static func place(run: RunState, game: String, side: String, stake: int) -> String:
	if not due(run):
		return "not_due"
	if game not in games(run):
		return "no_game"
	if side not in ([HIGH, LOW] if game == SEARCH else [WIN, LOSE]):
		return "bad_side"
	if game == SEARCH and certain(run, side, searching(run)):
		return "certain"
	var most := cap(run)
	if stake < mini(1, most) or stake > most:
		return "bad_stake"
	if stake > 0 and not run.wallet.spend(stake, &"bet"):
		return "bad_stake"
	var st := state(run)
	st["seq"] = int(st.get("seq", 0)) + 1
	st["hand"] = {"id": st["seq"], "game": game, "side": side, "stake": stake}
	st["last"] = {"game": game, "side": side, "stake": stake}
	return ""
#endregion


#region 判定
static func _open_hand(run: RunState, game: String) -> Dictionary:
	var h := hand(run)
	return h if not h.is_empty() and String(h["game"]) == game and not h.has("status") else {}


## 一次普通搜索有了结果：锁进这一手。神明多给的几件（[member SearchSession.bonus_items]）不算进件数
static func on_search(run: RunState, session: SearchSession, found: Array[StringName], met: Dictionary) -> void:
	var h := _open_hand(run, SEARCH)
	if h.is_empty() or session == null or session.kind != SearchSession.KIND_SEARCH or session.detached:
		return
	var count := 0
	if met.is_empty():
		count = found.size() - (session.bonus_items if not session.only_tags.is_empty() else 0)
	count = maxi(0, count)
	h["count"] = count
	h["status"] = _search_status(count, String(h["side"]), line10(run))
	h["net"] = int(quote(run, session.node, session.searches_done - 1, String(h["side"]), int(h["stake"])).get("net", 0))


## 一场战斗有了胜负：锁进这一手。押输的先记猜中，扣没扣体力等 [method on_spent]
static func on_battle(run: RunState, r: BattleResult) -> void:
	var h := _open_hand(run, FIGHT)
	if h.is_empty() or r == null:
		return
	h["net"] = int(h["stake"])
	if r.is_draw():
		h["fought"] = TIED
		h["status"] = TIED
		return
	var fought := WIN if r.winner == 0 else LOSE
	h["fought"] = fought
	h["status"] = WON if fought == String(h["side"]) else LOST


static func on_spent(run: RunState, delta: int, reason: StringName) -> void:
	var h := hand(run)
	if delta < 0 and reason == LOSS_REASON and String(h.get("fought", "")) == LOSE:
		h["hurt"] = true
#endregion


#region 兑付
## 判定过了，而且后面没有等着的一场、没答复的天平：可以兑付
static func ready(run: RunState) -> bool:
	return active(run) and not run.is_over() and hand(run).has("status") and run.events.pending_battle.is_empty() \
		and run.events.pending_ransom.is_empty() and not run.events.pending.has("search_encounter")


## 兑付。押输猜中但没为这一场扣体力（免罚、求饶、搜索里输的）只退本金。返回结果；没到时候返回空
static func pay(run: RunState) -> Dictionary:
	if not ready(run):
		return {}
	var h := hand(run)
	var status := String(h["status"])
	if status == WON and String(h["side"]) == LOSE and not bool(h.get("hurt", false)):
		status = TIED
	var stake := int(h["stake"])
	var back := 0
	match status:
		WON:
			back = stake + int(h.get("net", 0))
		TIED:
			back = stake
	return _close_hand(run, status, back)


## 一局结束：主动离开时判定过的照付、没判定的算输；战败一律不发
static func close(run: RunState, extracted: bool) -> void:
	if not active(run) or hand(run).is_empty():
		return
	if extracted and not pay(run).is_empty():
		return
	_close_hand(run, FORFEIT, 0)


static func _close_hand(run: RunState, status: String, back: int) -> Dictionary:
	var st := state(run)
	var row := (st["hand"] as Dictionary).duplicate()
	row["status"] = status
	row["back"] = back
	st["hand"] = {}
	st["result"] = row
	if back > 0:
		run.wallet.earn(back, &"bet")
	return row
#endregion
