## MOD-44：脱身失败到求饶结账。全部在一个 L2-16 演练 [P07EscapeOddsPractice] 上走：
## 趁乱经 Mod26ChaosHost（preview / submit / settle）取得本遭遇唯一结果；成功离开不能求饶；失败进战斗，只有原服务判负
## （演练 lose）才从当时的余量与钱包建一次求饶账，按遭遇记账；胜利、未选完、重复结果、跨遭遇重放都建不了。
## 关趁乱：普通开战（失手被迫）与败后求饶照原。脱身试算、提交、结清都不动偷取余量。
## 结账经 Mod37Tray.look / deal：本层戳 = 有效键 @ 遭遇 @ 求饶号 @ 托盘实例 @ 讨价开否 @ 持牌 @ 账版本，任一变了拒
## [constant X_STALE]（即使新价更低），附新报价；同一成交号只回原结果。
## 状态 st = {p 演练（就地改）, host MOD-26 宿主, books {遭遇: 求饶账}, fights {遭遇: 起因}, deals [收据]}。
class_name Mod44Flow
extends RefCounted

const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")

const X_STALE := "mod44:stale"
const X_BOOKED := "mod44:booked"
const X_NO_RANSOM := "no_ransom"

const BLOCKED := [
	{"at": "P07EscapeOddsPractice.deal passes cards as held and has no quote stamp",
		"need": "the ransom page deals through Mod44Flow.deal (Mod37Tray with the effective cards, stamp incl. tray and encounter)"},
]


static func open(sd: int = -1) -> Dictionary:
	var p := P07EscapeOddsPractice.open()
	if sd >= 0:
		p.seed_value = sd
		p.try_state = P07EscapeOddsTry.fresh(P.ENEMY, sd)
	return {"p": p, "host": null, "books": {}, "fights": {}, "deals": []}


## 第 1 次遭遇的趁乱取样为 [param roll] 的种子（-1 = 找不到）
static func seed_for(roll: int, enc: int = 1, tries: int = 4000) -> int:
	for i in tries:
		var sd := P.SEED_FROM + i
		if P07EscapeOddsTry.roll_of(P07EscapeOddsTry.fresh(P.ENEMY, sd), enc) == roll:
			return sd
	return -1


static func _host(st: Dictionary, cfg: Mod44Config) -> Variant:
	var H: Variant = Mod44Keys.m26_host()
	if st["host"] == null:
		st["host"] = H.over(st["p"], cfg.res26)
	st["host"].res = cfg.res26
	return st["host"]


static func _enc(st: Dictionary) -> String:
	return str((st["p"] as P07EscapeOddsPractice).enc_no)


#region 脱身
static func escape_look(st: Dictionary, cfg: Mod44Config) -> Dictionary:
	if not cfg.have26:
		return {"why": Mod44Keys.WHY_ABSENT}
	return _host(st, cfg).preview()


## 提交凭据（MOD-26 宿主）：{ok, why, state, res}；新判定为失败时记一场战斗
static func escape(st: Dictionary, cfg: Mod44Config, ticket: Dictionary) -> Dictionary:
	if not cfg.have26:
		return {"ok": false, "why": Mod44Keys.WHY_ABSENT, "res": {}}
	var r: Dictionary = _host(st, cfg).submit(ticket)
	if bool(r["ok"]) and not bool(r["res"].get("replay", false)) and not bool(r["res"]["ok"]):
		st["fights"][_enc(st)] = "chaos"
	return r


static func settle(st: Dictionary, cfg: Mod44Config) -> Dictionary:
	if not cfg.have26:
		return {"ok": false, "why": Mod44Keys.WHY_ABSENT}
	return _host(st, cfg).settle((st["p"] as P07EscapeOddsPractice).enc_no)


## 偷取失手（原服务）：被迫开战，记一场
static func miss(st: Dictionary) -> Dictionary:
	var r := (st["p"] as P07EscapeOddsPractice).miss()
	if bool(r["ok"]):
		st["fights"][_enc(st)] = "forced"
	return r
#endregion


#region 战斗结果
## 原服务判负：只在战斗中、本遭遇还没建过账时建一次
static func lose(st: Dictionary) -> Dictionary:
	var p: P07EscapeOddsPractice = st["p"]
	if (st["books"] as Dictionary).has(_enc(st)):
		return {"ok": false, "why": X_BOOKED, "res": {}}
	var r := p.lose()
	if bool(r["ok"]):
		st["books"][_enc(st)] = {"no": p.ransom_no, "left": int(p.ransom["left"]), "coins": int(p.ransom["coins"]), "price": int(r["res"]["price"])}
	return r


static func win(st: Dictionary) -> Dictionary:
	return (st["p"] as P07EscapeOddsPractice).win()
#endregion


#region 结账
static func q_of(st: Dictionary) -> Dictionary:
	var p: P07EscapeOddsPractice = st["p"]
	return {"req": "d%d" % p.ransom_no, "price": P.PRICE, "tray": p.tray_rows(), "cards": p.cards.duplicate(), "haggle_on": p.haggle_on}


static func stamp(st: Dictionary, cfg: Mod44Config) -> String:
	var p: P07EscapeOddsPractice = st["p"]
	var keys: Array[String] = []
	for k in p.tray:
		keys.append(String(k))
	return "%s@%d@%d@%s@%s@%s,%s@%d" % [",".join(cfg.off_keys()), p.enc_no, p.ransom_no, ",".join(keys), str(p.haggle_on),
		str(bool(p.cards["neg"])), str(bool(p.cards["haggle"])), int(p.ransom.get("ver", -1))]


## 报价（只读）：Mod37Tray.look 的全部字段，stamp 换成本层戳（原戳在 stamp37）
static func look(st: Dictionary, cfg: Mod44Config) -> Dictionary:
	var p: P07EscapeOddsPractice = st["p"]
	if p.stage != "ransom":
		return {"why": X_NO_RANSOM}
	var l := Mod37Tray.look(p.ransom, cfg.tray, q_of(st))
	l["stamp37"] = String(l["stamp"])
	l["stamp"] = stamp(st, cfg)
	return l


## 成交。[param quote] 玩家确认时看到的报价（空 = 按当前）
static func deal(st: Dictionary, cfg: Mod44Config, quote: Dictionary = {}) -> Dictionary:
	var p: P07EscapeOddsPractice = st["p"]
	var q := q_of(st)
	var replay := not p.ransom.is_empty() and (p.ransom["deals"] as Dictionary).has(String(q["req"]))
	if replay:
		for rc in st["deals"]:
			if String((rc as Dictionary)["req"]) == String(q["req"]) and int((rc as Dictionary)["enc"]) != p.enc_no:
				return {"ok": false, "why": X_STALE, "res": {}, "fresh": {}}     # 换了遭遇：旧成交号不回放
	else:
		if p.stage != "ransom":
			return {"ok": false, "why": X_NO_RANSOM, "res": {}, "fresh": {}}
		if not quote.is_empty() and String(quote.get("stamp", "")) != stamp(st, cfg):
			return {"ok": false, "why": X_STALE, "res": {}, "fresh": look(st, cfg)}
	var s0: Dictionary = p.ransom.duplicate(true)
	var q37 := {} if quote.is_empty() else {"stamp": String(quote.get("stamp37", "")), "coins": int(quote.get("coins", 0))}
	var out := Mod37Tray.deal(p.ransom, cfg.tray, q, q37)
	if not bool(out["ok"]) or bool(out["res"].get("replay", false)):
		return out
	p.ransom = out["state"]
	p.left = int(p.ransom["left"])
	p.coins = int(p.ransom["coins"])
	p.stage = "paid"
	var keys: Array = []
	for row in P.TRAY:
		keys.append(String(row[1]))
	var rc := Mod37Tray.receipt(s0, out, q, keys)
	rc["enc"] = p.enc_no
	rc["no"] = p.ransom_no
	(st["deals"] as Array).append(rc)
	out["receipt"] = rc
	return out
#endregion


## 可比事实：钱、余次、阶段、触发战斗数、求饶账、成交号
static func facts(st: Dictionary) -> Dictionary:
	var p: P07EscapeOddsPractice = st["p"]
	var nos: Array = []
	for d in st["deals"]:
		nos.append(String((d as Dictionary)["req"]))
	return {"coins": p.coins, "left": p.left, "stage": p.stage, "enc": p.enc_no, "fights": (st["fights"] as Dictionary).size(),
		"books": (st["books"] as Dictionary).duplicate(true), "deals": nos, "ransom_no": p.ransom_no}
