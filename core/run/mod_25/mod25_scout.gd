## MOD-25：暗记（01P4）、探头（01S3）与抢先一步（01S1）分开停用。走路、记层、探头、行动、偷袭比例与首动全是原规则
## （[method P07AndreusCombosScout.walk] / [method P07AndreusCombosScout.probe] / [method P07AndreusCombosScout.at_enemy] /
## [method P07AndreusCombos.raid] / [method P07AndreusCombos.first_strikes]）。
##
## 暗记关着：这一步交给原规则的记录里「持暗记」视为没持，走完原样写回（持牌事实不动）。照常行走、接敌、探头；首达的点照记
## 已访问但不给层；重开后走过的点不再是首达（不补）。已有的层照算（按原事件结清，见问题 1）。
## 探头关着：预览与提交都在调原规则前拒绝（disabled），不扣、不记；旧请求（开着时选好的点数）关后提交同样拒绝；取消（不提交）无消耗。
## 已付的探头留着（原凭据），不补买、不转移；洞察按原记录结清。
## 抢先一步关着：开场快照 [method lock] 按「没持」读，回到基础偷袭与原首动；侦察记录不动，不增加战中输入。
## 一敌一份记录（原规则）：逃跑保留，正式战斗清除。演练只报费用（steps / paid），不声称实局已扣。
## 原规则读记录里的 mark / probe_card，没有开关入口（阻断调用点 [constant BLOCKED]）。
class_name Mod25Scout
extends RefCounted

const S := preload("res://core/run/faith/p07_andreus_combos_scout.gd")
const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const BLOCKED := [
	{"at": "P07AndreusCombosScout.walk reads s.mark; probe_why reads s.probe_card (core/run/faith/p07_andreus_combos_scout.gd)", "need": "walk(s, to, opts) / probe(s, n, opts) take opts.off (01P4 / 01S3); first_strikes / raid already take rush as a plain bool"},
]


## 走一步：暗记关着时这一步按没持算，走完把持牌事实写回
static func walk(s0: Dictionary, to: String, cfg: Mod25Config) -> Dictionary:
	if cfg.on(Mod25Keys.MARK) or not bool(s0.get("mark", false)):
		return S.walk(s0, to)
	var s := s0.duplicate(true)
	s["mark"] = false
	var r := S.walk(s, to)
	(r["state"] as Dictionary)["mark"] = true
	if not bool(r["ok"]):
		r["state"] = s0
	r["off"] = {"01P4": String(cfg.reasons.get(Mod25Keys.MARK, "disabled"))}
	return r


## 探头为什么不行（"" = 行）：关着先回原因，再交原规则
static func probe_why(s: Dictionary, n: int, cfg: Mod25Config) -> String:
	if not cfg.on(Mod25Keys.PROBE):
		return String(cfg.reasons.get(Mod25Keys.PROBE, "disabled"))
	return S.probe_why(s, n)


## 探头（提交时再读一次开关：预览后关掉 = 拒绝，不扣、不记）
static func probe(s0: Dictionary, n: int, cfg: Mod25Config) -> Dictionary:
	if not cfg.on(Mod25Keys.PROBE):
		return {"ok": false, "why": String(cfg.reasons.get(Mod25Keys.PROBE, "disabled")), "state": s0, "res": {}, "off": true}
	return S.probe(s0, n)


static func at_enemy(s0: Dictionary, what: String) -> Dictionary:
	return S.at_enemy(s0, what)


## 开场快照（开打前一次）：{marks, probe, insight, rush (按开关与持牌), off}
static func lock(s: Dictionary, cfg: Mod25Config, rush_held: bool) -> Dictionary:
	var rush := rush_held and cfg.on(Mod25Keys.RUSH)
	var marks := (s["marks"] as Array).size()
	var off := {}
	if rush_held and not rush:
		off["01S1"] = String(cfg.reasons.get(Mod25Keys.RUSH, "disabled"))
	return {"marks": marks, "probe": int(s["probe"]), "insight": C.insight(marks, int(s["probe"])), "rush": rush, "off": off}


## 开场：原 raid 与 first_strikes 只读快照。{pct, left, foe, me, insight, same}
static func opening(snap: Dictionary, foe_hp: int, foe0: int, me0: int) -> Dictionary:
	var raid := C.raid(foe_hp, int(snap["marks"]), bool(snap["rush"]))
	var fs := C.first_strikes(foe0, me0, int(snap["marks"]), int(snap["probe"]), bool(snap["rush"]))
	return {"pct": int(raid["pct"]), "left": int(raid["left"]), "foe": int(fs["foe"]), "me": int(fs["me"]), "insight": int(fs["insight"]),
		"same": int(fs["foe"]) == int(fs["me"])}


## 按路线走（字符串 = 走到的点，整数 = 探头点数，"escape" / "fight" = 在目标处行动）。探头被开关拒绝 = 取消（不扣，接着走）。
## {ok, why, state, at, cancelled}
static func run(map_id: String, cards: Dictionary, route: Array, cfg: Mod25Config) -> Dictionary:
	var s := S.fresh(map_id, cards)
	var cancelled := 0
	for step in route:
		var r: Dictionary
		if step is int:
			r = probe(s, int(step), cfg)
			if bool(r.get("off", false)):
				cancelled += 1
				continue
		elif String(step) == S.AT_ESCAPE or String(step) == S.AT_FIGHT:
			r = at_enemy(s, String(step))
		else:
			r = walk(s, String(step), cfg)
		if not bool(r["ok"]):
			return {"ok": false, "why": String(r["why"]), "state": s, "at": step, "cancelled": cancelled}
		s = r["state"]
	return {"ok": true, "why": "", "state": s, "cancelled": cancelled}
