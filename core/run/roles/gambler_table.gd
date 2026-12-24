## ROLE-GAMBLER-01 赌徒的赌桌（docs/plans/2026-12-15-gambler.md「选择循环」「猜大小」「赌输赢」）：始终一手，押定后由下一次合格行为判定，结完再选下一手。
##
## 账记在 `map.layout_meta[KEY]`（跟着图存读）：
## `{"seq": 押过几手, "base10": 本图猜大小的线 ×10, "hand": 桌上这一手, "last": 上一手怎么押的, "result": 上一手的结果,
## "road": 这一手的目的地, "road_used": 押过的目的地}`。GAMBLER-02 加了赌赶路（gambler_road.gd）与押体力：
## 体力押上时不扣，猜错才扣，至少留 1 点；猜中只给金币，不回体力。
## 一手分两步：**判定**（[method on_search] / [method on_battle]，当场锁进 hand）→ **兑付**（[method pay]，搜索与回放给玩家看完、
## 该扣的体力扣完再发）。兑付时先清 hand 再动钱包，两样在同一份存档里，读档不会再结一次。
extends RefCounted

const Bet := preload("res://core/run/gambler_search_bet.gd")
const Road := preload("res://core/run/roles/gambler_road.gd")
const Items := preload("res://core/run/roles/gambler_items.gd")
const Cards := preload("res://core/run/roles/gambler_cards.gd")
const More := preload("res://core/run/roles/gambler_more.gd")
const CHARACTER := &"gambler"
const KEY := "gambler"
## 三种赌局
const SEARCH := "search"
const FIGHT := "fight"
const ROAD := "road"
## 赌赶路只有一个方向：走到
const GO := "go"
## 押什么
const COIN := "coin"
const HEART := "heart"
const ITEM := "item"
## 附近几步之内的危险算进体力的报价，最多算几处
const DANGER_STEPS := 2
const DANGER_MOST := 3
const DANGER_TYPES: Array[StringName] = [&"battle", &"elite", &"core"]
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
## 押上的道具被剧情拿走了，这一手不算
const VOID := "void"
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
	return node.type == &"search" and not PuzzleSpot.on(node)     # SEARCH-01：架子、枯井、兽窝不开搜索的赌局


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
## 扣着底牌的一手（【看牌的眼睛】）按剩下的可能算，不多赔也不少赔，也没有平时多给的那一成
## [param raw] ≥ 0 = 押的是体力：[method heart_quote] 的数 × 猜错 ÷ 猜中，不超过它本身
static func quote(run: RunState, node: MapNode, k: int, side: String, stake: int, raw: float = -1.0) -> Dictionary:
	var rows := odds(run, node, k)
	if rows.is_empty():
		return {}
	var base := line10(run)
	var p := 0.0
	var q := 0.0
	var cards := More.eye_cards(run)
	for row in rows:
		for by in cards:
			match _search_status(maxi(0, int(row[0]) + by), side, base):
				WON:
					p += float(row[1]) / cards.size()
				LOST:
					q += float(row[1]) / cards.size()
	var net := 0
	if p > 0.0:
		net = floori((stake * (_edge(run) if cards.size() == 1 else 1.0) * q / p if raw < 0.0 else raw * minf(1.0, q / p)) + EPS)
	return {"p": p, "q": q, "net": net}


static func _edge(run: RunState) -> float:
	return run.economy.gambler_search_edge if run.economy != null else 1.0


static func _search_status(count: int, side: String, base10: int) -> String:
	return String(Bet.resolve({"stake": 1, "baseline_tenths": base10, "direction": side}, count, &"search").get("status", TIED))


## 下注窗列的几类搜索点：`[{"advanced": 高危, "p", "q", "net"}…]`，还没去过、已标明的点里有哪几类就列哪几类
static func quotes(run: RunState, side: String, stake: int, raw: float = -1.0) -> Array[Dictionary]:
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
		var row := quote(run, node, 0, side, stake, raw)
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
	return int(Bet.make_offer(run.wallet.balance, scale, clampi(level, 0, 12), maxi(0, line10(run)), int(Items.limits(run)["coin"])).get("cap", 0))


## 这一手最多押几点体力：至少留 1 点
static func heart_cap(run: RunState) -> int:
	return clampi(run.vitality.current - 1, 0, int(Items.limits(run)["heart"])) if run.vitality != null else 0


## 押 [param stake] 点体力的报价：`{"raw": 没取整的金币, "net": 猜中得几金, "lack": 缺体力多给几成, "danger": 附近几处危险, "danger_mult"}`。
## 只看玩家看得到的东西：缺多少体力、附近标明的敌人、看得见的猎手、已经侵蚀的点
static func heart_quote(run: RunState, stake: int) -> Dictionary:
	var level := run.difficulty.level if run.difficulty != null else 0
	var per := run.economy.gambler_heart_coin if run.economy != null else 10.0
	return heart_offer(run.scale_id(), level, run.vitality.current, run.vitality.maximum, dangers(run).size(), stake, per)


static func heart_offer(scale: StringName, level: int, current: int, maximum: int, danger: int, stake: int, per: float) -> Dictionary:
	var size_: float = {&"small": 0.8, &"large": 1.3}.get(scale, 1.0)
	var lack := float(maximum - current) / maxf(1.0, maximum)
	var near := mini(danger, DANGER_MOST)
	var raw := per * size_ * (1.0 + 0.2 * clampi(level, 0, 12)) * (1.0 + lack) * (1.0 + 0.15 * near) * stake
	return {"raw": raw, "net": floori(raw + EPS), "lack": lack, "danger": near, "danger_mult": 0.15 * near}


## 脚下 [constant DANGER_STEPS] 步之内的危险点
static func dangers(run: RunState) -> Array[int]:
	var hunted := {}
	if run.hunters != null:
		for h in run.hunters.visible_hunters():
			hunted[h.node_id] = true
	var out: Array[int] = []
	for id: int in MapNavigator.within_steps(run.map, run.travel.current_id, DANGER_STEPS):
		var node := run.map.get_node(id)
		if id != run.travel.current_id and ((node.type in DANGER_TYPES and not node.is_visited()) or hunted.has(id) \
				or (run.travel.erosion != null and run.travel.erosion.is_eroded(node))):
			out.append(id)
	return out


## 这一手的目的地 `{"id", "steps", "limit"}`；没有合适的 = 空
static func road(run: RunState) -> Dictionary:
	return Road.offer(run, state(run))


## 赌赶路这一手猜中净赚几金；[param net] = 不论远近时的净赚
static func road_net(run: RunState, net: int) -> int:
	return Road.net_for(int(road(run).get("steps", Road.FARTHEST)), net)


## 赶路这一手还剩几步；桌上不是赶路 = -1
static func steps_left(run: RunState) -> int:
	var h := hand(run)
	return Road.left(run, h) if String(h.get("game", "")) == ROAD else -1


## 现在能开哪几种局。一种都没有 = 不逼着选
static func games(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if not active(run):
		return out
	if line10(run) >= 0 and (searching(run) != null or _any_left(run, SEARCH_TYPES)) and not (certain(run, HIGH, searching(run)) and certain(run, LOW, searching(run))):
		out.append(SEARCH)
	if run.hunters != null or searching(run) != null or _any_left(run, FIGHT_TYPES):
		out.append(FIGHT)
	if not road(run).is_empty():
		out.append(ROAD)
	return out


static func _any_left(run: RunState, types: Array[StringName]) -> bool:
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not node.is_visited() and node.type in types:
			return true
	return false


static func sides(game: String) -> Array[String]:
	match game:
		SEARCH:
			return [HIGH, LOW]
		FIGHT:
			return [WIN, LOSE]
	return [GO]


static func is_heart(h: Dictionary) -> bool:
	return String(h.get("kind", COIN)) == HEART


static func is_item(h: Dictionary) -> bool:
	return String(h.get("kind", COIN)) == ITEM


## 这个方向收不收道具。赶路只收中、远处的；猜大小只收猜中不比猜错容易的（还没定去哪搜时，图上标明的几类都得是）
static func takes_items(run: RunState, game: String, side: String) -> bool:
	match game:
		ROAD:
			return int(road(run).get("steps", 0)) > Road.NEAR
		SEARCH:
			var here := searching(run)
			var rows: Array[Dictionary] = quotes(run, side, 1) if here == null else ([quote(run, here, searched(here), side, 1)] as Array[Dictionary])
			return not rows.is_empty() and rows.all(func(r: Dictionary) -> bool: return not too_easy(r))
	return true


## 猜中比猜错还容易：押道具不算数，免得越押越多
static func too_easy(q: Dictionary) -> bool:
	return float(q.get("p", 0.0)) > float(q.get("q", 0.0)) + EPS


## 这一局现在有没有道具可押（方向不论）
static func items_open(run: RunState, game: String) -> bool:
	return sides(game).any(func(s: String) -> bool: return takes_items(run, game, s)) and not Items.open_items(run, state(run)).is_empty()


## 猜中得几金（猜大小另按搜的点算，见 [method quote]）
static func _even_net(h: Dictionary) -> int:
	return floori(float(h["raw"]) + EPS) if is_heart(h) else int(h["stake"])


## 该选下一手了：桌上没有押着的，也还有局可开
static func due(run: RunState) -> bool:
	return active(run) and run.phase == RunState.Phase.ON_MAP and hand(run).is_empty() and not games(run).is_empty()


## 押定。押道具时 [param stake] 是件数，[param uids] 是哪几件。[param stake] 只有什么都没得押时才能是 0（空押：照常判定，不赚不赔）。返回空串 = 押上了，否则是哪里不对（代码用）
static func place(run: RunState, game: String, side: String, stake: int, kind: String = COIN, uids: Array = []) -> String:
	if not due(run):
		return "not_due"
	if game not in games(run):
		return "no_game"
	if side not in sides(game):
		return "bad_side"
	if game == SEARCH and certain(run, side, searching(run)):
		return "certain"
	if kind == ITEM:
		if stake != uids.size() or not takes_items(run, game, side) or Items.check(run, state(run), uids) != "":
			return "bad_stake"
	else:
		var most := heart_cap(run) if kind == HEART else cap(run)
		var least := 0 if kind == COIN and most == 0 and heart_cap(run) == 0 and not items_open(run, game) else 1
		if kind not in [COIN, HEART] or stake < least or stake > most:
			return "bad_stake"
	var h := {"game": game, "side": side, "stake": stake}
	if kind != COIN:
		h["kind"] = kind
	var st := state(run)
	st["last"] = h.duplicate()
	if kind == HEART:
		h["raw"] = heart_quote(run, stake)["raw"]
	elif kind == ITEM:
		h["items"] = Items.lock(run, uids)
		st["last"]["items"] = h["items"].duplicate(true)
	elif stake > 0:
		More.lock_refund(run, h)
		if not run.wallet.spend(stake, &"bet"):
			return "bad_stake"
	if game == ROAD:
		var to := road(run)
		h.merge({"target": int(to["id"]), "steps": int(to["steps"]), "limit": int(to["limit"]), "origin": run.travel.current_id, "start": run.travel.distance})
		st["road_used"] = (st.get("road_used", []) as Array) + [int(to["id"])]
	st["seq"] = int(st.get("seq", 0)) + 1
	h["id"] = st["seq"]
	Cards.lock(run, h)
	More.lock_eye(run, h)
	st["hand"] = h
	return ""
#endregion


#region 判定
static func _open_hand(run: RunState, game: String) -> Dictionary:
	var h := hand(run)
	return h if not h.is_empty() and String(h["game"]) == game and not h.has("status") else {}


## 一次普通搜索有了结果：锁进这一手。神明多给的几件（[member SearchSession.bonus_items]）不算进件数
static func on_search(run: RunState, session: SearchSession, found: Array[StringName], met: Dictionary) -> void:
	var h := _open_hand(run, SEARCH)
	if h.is_empty() or session == null or session.kind != SearchSession.KIND_SEARCH or session.detached or PuzzleSpot.on(session.node):
		return
	var count := 0
	if met.is_empty():
		count = found.size() - (session.bonus_items if not session.only_tags.is_empty() else 0)
	count = maxi(0, count + More.opened(h))
	h["count"] = count
	h["status"] = _search_status(count, String(h["side"]), line10(run))
	var q := quote(run, session.node, session.searches_done - 1, String(h["side"]), int(h["stake"]), float(h.get("raw", -1.0)))
	h["net"] = int(h["stake"]) if is_item(h) else Cards.net_of(h, int(q.get("net", 0)))
	if is_item(h) and too_easy(q):
		h["status"] = TIED     # 押的时候还没定去哪搜，走到了胜算太高的点：退还


## 一场战斗有了胜负：锁进这一手。押输的先记猜中，扣没扣体力等 [method on_spent]
static func on_battle(run: RunState, r: BattleResult) -> void:
	var h := _open_hand(run, FIGHT)
	if h.is_empty() or r == null:
		return
	h["fought"] = TIED if r.is_draw() else (WIN if r.winner == 0 else LOSE)
	_judge_fight(h)


## 按打出来的胜负和现在押的那一边算
static func _judge_fight(h: Dictionary) -> void:
	h["net"] = Cards.net_of(h, _even_net(h))
	if h.has("fought"):
		h["status"] = TIED if h["fought"] == TIED else (WON if h["fought"] == h["side"] else LOST)


## 走了一步（[param arrived] = false：走了但没进得去）：赶路的一手看到没到、步数还剩没剩
static func on_moved(run: RunState, intent: MoveIntent, arrived: bool) -> void:
	var h := _open_hand(run, ROAD)
	if h.is_empty():
		return
	var status := Road.judge(run, h, intent, arrived)
	if status == LOST and arrived and Cards.can_step(run):
		return     # 只差一步，手里还有【袖里藏步】：等玩家决定
	if status != "":
		h["status"] = status
		h["net"] = int(h["stake"]) if is_item(h) else Cards.net_of(h, Road.net_for(int(h["steps"]), _even_net(h)))


static func on_spent(run: RunState, delta: int, reason: StringName) -> void:
	var h := hand(run)
	if delta < 0 and reason == LOSS_REASON and String(h.get("fought", "")) == LOSE:
		h["hurt"] = true
#endregion


#region 兑付
## 判定过了，而且后面没有等着的一场、没答复的天平：可以兑付
static func ready(run: RunState) -> bool:
	return active(run) and not run.is_over() and (hand(run).has("status") or Items.missing(run, hand(run))) and run.events.pending_battle.is_empty() \
		and run.events.pending_ransom.is_empty() and not run.events.pending.has("search_encounter") and int(run.events.pending.get("hunter", -1)) < 0


## 兑付。押输猜中但没为这一场扣体力（免罚、求饶、搜索里输的）只退本金。返回结果；没到时候返回空
static func pay(run: RunState, last: bool = false) -> Dictionary:
	if not ready(run):
		return {}
	var h := hand(run)
	var status := VOID if Items.missing(run, h) else String(h["status"])
	if status == WON and String(h["side"]) == LOSE and not bool(h.get("hurt", false)):
		status = TIED
	var stake := int(h["stake"]) if String(h.get("kind", COIN)) == COIN else 0
	var back := 0
	match status:
		WON:
			back = stake + (int(h.get("net", 0)) if int(h["stake"]) > 0 and not is_item(h) else 0)
		TIED:
			back = stake
	return _close_hand(run, status, back, last)


## 一局结束：主动离开时判定过的照付、没判定的算输；战败一律不发
static func close(run: RunState, extracted: bool) -> void:
	if not active(run) or hand(run).is_empty():
		return
	if extracted and not pay(run, true).is_empty():
		return
	_close_hand(run, FORFEIT, 0)


## 押体力的这一手现在猜错会扣几点：不管途中伤了多少，至少留 1 点
static func hearts_lost(run: RunState, h: Dictionary) -> int:
	return clampi(run.vitality.current - 1, 0, int(h["stake"])) if is_heart(h) and run.vitality != null else 0


static func _close_hand(run: RunState, status: String, back: int, last: bool = false) -> Dictionary:
	var st := state(run)
	var row := (st["hand"] as Dictionary).duplicate()
	row["status"] = status
	row["back"] = back
	if is_heart(row) and status in [LOST, FORFEIT]:
		row["hearts"] = hearts_lost(run, row)
	if status in [WON, LOST] and int(row["stake"]) > 0:
		var done: Dictionary = st.get_or_add("done", {})
		done[row["game"]] = int(done.get(row["game"], 0)) + 1
	st["hand"] = {}
	st["result"] = row
	if is_item(row):
		if status in [LOST, FORFEIT]:
			Items.take(run, row)
		else:
			Items.unlock(run, row)
			if status == WON:
				row["prizes"] = Items.award(run, st, row, last)
	Cards.on_close(run, st, row)
	More.on_close(run, row)
	back += int(row.get("bonus", 0)) + int(row.get("refund", 0))
	if back > 0:
		run.wallet.earn(back, &"bet")
	if int(row.get("hearts", 0)) > 0:
		run.vitality.spend(int(row["hearts"]), &"bet")
	return row
#endregion


#region 专属牌
## 图上有哪几种玩法（只看地图本身，玩家自己走掉、搜掉的照样算有）
static func kinds(run: RunState) -> Array[String]:
	var out: Array[String] = []
	var types := {}
	for id in run.map.node_ids():
		types[run.map.get_node(id).type] = true
	if line10(run) >= 0 and types.has(&"search"):
		out.append(SEARCH)
	if run.hunters != null or FIGHT_TYPES.any(func(x: StringName) -> bool: return types.has(x)):
		out.append(FIGHT)
	if types.keys().any(func(x: StringName) -> bool: return not MapNodeTypes.STRUCTURAL.has(x)):
		out.append(ROAD)
	return out


## 【加注】（[param high] = 【大赌局】）的条件到了没有
static func card_ready(run: RunState, high: bool) -> bool:
	if not active(run):
		return false
	var done: Dictionary = state(run).get("done", {})
	if not high:
		return Items.raise_ready(done)
	var lv := LevelModule.of(run)
	return Items.high_ready(done, kinds(run), lv != null and lv.count_of(Items.RAISE) > 0)
#endregion
