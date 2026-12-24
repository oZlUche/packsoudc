## GAMBLER-04 赌徒的八张无信者牌（docs/plans/2026-12-15-gambler.md「仅无信者 · 八张独立牌」）：五张被动、三种手法。谁都能选的六张在 [code]gambler_more.gd[/code]。
## 账记在 [GamblerTable] 的 `state["book"]`：`{"streak": 连着猜中几手, "won": 猜中几手, "lost": 猜错几手, "alt": 本图交替几次, "prev": 上一手}`。
## 从开局就记，选到牌时直接按已有的数算，只有【赌桌见识】的经验要在选下那一刻补发。
## 每一手押定时把当时的牌锁进去（`boost` / `alt` / `tricks`），之后选的牌不改桌上这一手。
extends RefCounted

const T := preload("res://core/run/roles/gambler_table.gd")
const Roles := preload("res://core/run/role_rules.gd")
const Bet := preload("res://core/run/gambler_search_bet.gd")
const STREAK := "streak"
const GRIT := "grit"
const LEARN := "learn"
const ALTERNATE := "alternate"
const BOOST := "boost"
const SWAP := "swap"
const STEP := "step"
const FLIP := "flip"
## 手法 → 用在哪种玩法
const TRICKS := {SWAP: T.SEARCH, STEP: T.ROAD, FLIP: T.FIGHT}
const STREAK_PCT := 4
const GRIT_ARMOR := 6
const GRIT_MOST := 5
const LEARN_XP := 2
const LEARN_WIN := 2
const ALT_PCT := 5
const ALT_MOST := 3
const BOOST_MULT := 1.25
const FLIP_MULT := 0.5
const SWAP_MOST := 0.5
## 押几件白的才算数（绿的一件就算）
const WHITE_LEAST := 2
const XP_SOURCE := &"bet"


static func has(run: RunState, key: String) -> bool:
	return Roles.rank(run, key) > 0


## 现在是无信者、牌没停：这一手算进牌里
static func counting(run: RunState) -> bool:
	var lv := LevelModule.of(run)
	return lv != null and not lv.paused and run.active_faith_id() == &""


static func book(st: Dictionary) -> Dictionary:
	return st.get_or_add("book", {"streak": 0, "won": 0, "lost": 0, "alt": 0, "prev": {}})


#region 押多少才算数
## 金币至少押几金：没有加注时本图上限的三分之一，向上取整（和钱包里有多少无关）
static func least_coin(run: RunState) -> int:
	return ceili(map_cap(run, 30) / 3.0)


static func map_cap(run: RunState, base: int) -> int:
	var scale := run.scale_id()
	if scale not in [&"small", &"medium", &"large"]:
		scale = &"medium"
	var level := run.difficulty.level if run.difficulty != null else 0
	return int(Bet.make_offer(Bet.MAX_SAFE_INT, scale, clampi(level, 0, 12), 0, base).get("cap", 0))


## 押这么多算不算数；[param rows] = 押的道具 `[[编号, 稀有度]…]`
static func enough(run: RunState, kind: String, stake: int, rows: Array = []) -> bool:
	match kind:
		T.HEART:
			return stake >= 1
		T.ITEM:
			return rows.size() >= WHITE_LEAST or rows.any(func(r: Array) -> bool: return int(r[1]) >= 1)
	return stake >= least_coin(run)
#endregion


#region 押定
## 把当时的牌锁进这一手
static func lock(run: RunState, h: Dictionary) -> void:
	if int(h["stake"]) <= 0:
		return
	var pure := counting(run)
	h["pure"] = pure
	h["ok"] = pure and enough(run, String(h.get("kind", T.COIN)), int(h["stake"]), h.get("items", []))
	h["cap"] = map_cap(run, int(T.Items.limits(run)["coin"]))
	h["boost"] = has(run, BOOST)
	h["alt"] = has(run, ALTERNATE)
	var tricks: Array[String] = []
	for key: String in TRICKS:
		if TRICKS[key] == String(h["game"]) and has(run, key) and not (key != STEP and T.is_item(h)):
			tricks.append(key)
	h["tricks"] = tricks


## 桌上这一手的净奖：[param net] 是按赔率算好的整数，几个系数乘在一起，最后取整一次
static func net_of(h: Dictionary, net: int) -> int:
	return _net(net, bool(h.get("boost", false)), bool(h.get("flipped", false)))


## 还没押的下一手的净奖；[param flipped] = 反押之后
static func next_net(run: RunState, net: int, flipped: bool = false) -> int:
	return _net(net, has(run, BOOST), flipped)


static func _net(net: int, boost: bool, flipped: bool) -> int:
	return floori(net * (BOOST_MULT if boost else 1.0) * (FLIP_MULT if flipped else 1.0) + T.EPS)


## 改信了：桌上这一手不再算数，和上一手也接不上
static func on_faith(run: RunState) -> void:
	if not T.active(run) or run.active_faith_id() == &"" or not run.map.layout_meta.has(T.KEY):
		return
	var st := T.state(run)
	book(st)["prev"] = {}
	if not (st.get("hand", {}) as Dictionary).is_empty():
		st["hand"]["pure"] = false
		st["hand"]["ok"] = false
#endregion


#region 结算
## 一手结了：记账，发【赌桌见识】的经验、【交替下注】的金币（写进 `row["bonus"]`）
static func on_close(run: RunState, st: Dictionary, row: Dictionary) -> void:
	var b := book(st)
	var prev: Dictionary = b["prev"]
	b["prev"] = {}
	if not bool(row.get("pure", false)) or not counting(run):
		return
	var status := String(row["status"])
	var ok := bool(row["ok"])
	if status in [T.LOST, T.FORFEIT]:
		b["streak"] = 0
	if not ok or status not in [T.WON, T.LOST]:
		return
	if status == T.WON:
		b["streak"] = int(b["streak"]) + 1
		b["won"] = int(b["won"]) + 1
	else:
		b["lost"] = int(b["lost"]) + 1
	if has(run, LEARN):
		_study(run, 1, 1 if status == T.WON else 0)
	if not bool(row.get("alt", false)):
		return
	b["prev"] = {"game": row["game"]}
	if status == T.WON and has(run, ALTERNATE) and not prev.is_empty() and String(prev["game"]) != String(row["game"]) and int(b["alt"]) < ALT_MOST:
		b["alt"] = int(b["alt"]) + 1
		row["bonus"] = alt_coin(int(row["cap"]))


static func alt_coin(cap: int) -> int:
	return floori(cap * ALT_PCT / 100.0 + T.EPS)


static func _raw_xp(hands: int, won: int) -> int:
	return hands * LEARN_XP + won * LEARN_WIN


static func _study(run: RunState, hands: int, won: int) -> void:
	LevelModule.of(run).gain(_raw_xp(hands, won), XP_SOURCE)


## 刚选下一张：【赌桌见识】补发之前每一手的经验
static func on_pick(run: RunState, id: StringName) -> void:
	if id == card_id(LEARN) and T.active(run):
		var b := book(T.state(run))
		_study(run, int(b["won"]) + int(b["lost"]), int(b["won"]))
#endregion


#region 开战
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if not T.active(run):
		return
	var pct := streak_pct(run) if has(run, STREAK) else 0
	if pct > 0 and run.board != null:
		var weapons := {}
		for it: ItemInstance in run.board.items():
			if it.def.has_tag(&"weapon"):
				weapons[it.uid] = pct
		if not weapons.is_empty():
			spec.amps.append(DamageAmp.for_items(STREAK, weapons))
	if has(run, GRIT):
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += grit_armor(run) * StatMath.ONE


static func streak_pct(run: RunState) -> int:
	return int(book(T.state(run))["streak"]) * STREAK_PCT


static func grit_armor(run: RunState) -> int:
	return mini(int(book(T.state(run))["lost"]), GRIT_MOST) * GRIT_ARMOR


## 增益栏里的两格
static func notes(run: RunState) -> Array[PassiveNote]:
	var out: Array[PassiveNote] = []
	if not T.active(run):
		return out
	if has(run, STREAK) and streak_pct(run) > 0:
		out.append(_note(run, STREAK, int(book(T.state(run))["streak"]), UiText.t("bet.note_streak") % streak_pct(run)))
	if has(run, GRIT) and grit_armor(run) > 0:
		@warning_ignore("integer_division")
		out.append(_note(run, GRIT, grit_armor(run) / GRIT_ARMOR, UiText.t("bet.note_grit") % grit_armor(run)))
	return out


static func _note(run: RunState, key: String, stacks: int, text: String) -> PassiveNote:
	var id := card_id(key)
	var def: RunBuffDef = run.buff_defs.get(id, null)
	return PassiveNote.make(StringName("run_buff:" + String(id)), Names.of(def) if def != null else String(id), stacks, [], text)
#endregion


#region 牌面
static func card_id(key: String) -> StringName:
	return StringName("card_gambler_" + key)


## 牌面后面接一句现在有多少；没有可写的 = 空
static func now_line(run: RunState, id: StringName) -> String:
	if not T.active(run):
		return ""
	var b := book(T.state(run))
	match String(id).trim_prefix("card_gambler_"):
		STREAK:
			return UiText.t("bet.now_streak") % [int(b["streak"]), streak_pct(run)]
		GRIT:
			return UiText.t("bet.now_grit") % [int(b["lost"]), grit_armor(run)]
		LEARN:
			var lv := LevelModule.of(run)
			var raw := _raw_xp(int(b["won"]) + int(b["lost"]), int(b["won"]))
			return "" if has(run, LEARN) or raw == 0 else UiText.t("bet.now_learn") % roundi(raw * lv.mult())
		ALTERNATE:
			return UiText.t("bet.now_alternate") % alt_coin(map_cap(run, int(T.Items.limits(run)["coin"])))
	return ""
#endregion


#region 三种手法
## 桌上这一手还能不能用 [param key]（用过、押的时候没有、现在奉着神 = 不能）
static func can_use(run: RunState, key: String) -> bool:
	var h := T.hand(run)
	return key in (h.get("tricks", []) as Array) and not bool(h.get("used", false)) and has(run, key)


## 偷换底牌：搜索有了件数、还没结
static func can_swap(run: RunState) -> bool:
	var h := T.hand(run)
	return can_use(run, SWAP) and h.has("count")


## 件数改 [param by]（+1 / −1）之后怎么算：`{"count", "status", "net"}`；改不了 = 空。
## 换出来的猜中不吃冷门赔率：净奖先封顶到押金（押体力是原报价）的 [constant SWAP_MOST]，再乘小搏大
static func swap_preview(run: RunState, by: int) -> Dictionary:
	var h := T.hand(run)
	if not h.has("count") or absi(by) > 1 or int(h["count"]) + by < 0:
		return {}
	var count := int(h["count"]) + by
	var status := T._search_status(count, String(h["side"]), T.line10(run))
	var net := int(h.get("net", 0))
	if String(h["status"]) != T.WON:
		net = mini(net, floori(T._even_net(h) * SWAP_MOST * (BOOST_MULT if h["boost"] else 1.0) + T.EPS))
	return {"count": count, "status": status, "net": net}


static func swap(run: RunState, by: int) -> bool:
	var to := swap_preview(run, by) if can_swap(run) and by != 0 else {}
	if to.is_empty():
		return false
	var h := T.hand(run)
	h["count"] = to["count"]
	h["status"] = to["status"]
	h["net"] = to["net"]
	h["used"] = true
	return true


## 袖里藏步：步数用完了，目的地就在隔壁，人还在地图上
static func can_step(run: RunState) -> bool:
	var h := T.hand(run)
	return can_use(run, STEP) and not h.has("status") and run.phase == RunState.Phase.ON_MAP and T.Road.over(run, h) == 0 \
		and T.Road.one_off(run, int(h["target"]))


static func step(run: RunState) -> bool:
	if not can_step(run):
		return false
	var h := T.hand(run)
	h["limit"] = int(h["limit"]) + 1
	h["used"] = true
	return true


## 不用袖里藏步：这一手就输了
static func give_up_step(run: RunState) -> void:
	if can_step(run):
		T.hand(run)["status"] = T.LOST


## 这一场能不能反押：`{"id", "side", "to": 改成哪边, "net", "to_net": 改押后净赚}`；没有这一手法 = 空。
## 牌面有而净奖不够 1 金时 `to_net` 是 0（按钮灰着）
static func flip_offer(run: RunState) -> Dictionary:
	var h := T.hand(run)
	if h.is_empty() or FLIP not in (h.get("tricks", []) as Array) or not has(run, FLIP):
		return {}
	var base := T._even_net(h)
	var boost := bool(h["boost"])
	return {"id": int(h["id"]), "side": String(h["side"]), "to": other(String(h["side"])), "net": net_of(h, base),
		"to_net": _net(base, boost, true), "used": bool(h.get("used", false)), "shut": bool(h.get("shut", false))}


static func other(side: String) -> String:
	return T.LOSE if side == T.WIN else T.WIN


static func flip(run: RunState) -> bool:
	var offer := flip_offer(run) if can_use(run, FLIP) else {}
	if offer.is_empty() or bool(offer["shut"]) or int(offer["to_net"]) < 1:
		return false
	var h := T.hand(run)
	h["side"] = offer["to"]
	h["flipped"] = true
	h["used"] = true
	T._judge_fight(h)
	return true


## 回放看过了一半：这一手不能再反押
static func shut_flip(run: RunState) -> void:
	if can_use(run, FLIP):
		T.hand(run)["shut"] = true
#endregion
