## MOD-51：偷袭从选单到首击自动结算。行动选单与扣费全是 L2-13 演练（经 MOD-30 的 intent / check / submit），开战后的
## 偷袭削血、先后手与乘机全是 MOD-41（Mod41Fight.fight，经 T26 的数与事件）。本层只把两段接成一次：
## - 显示：Mod30Choice.intent_of 发意图凭据（敌、遭遇、阶段、手序、费用、概率、页版本），另附本层戳（存档、趟）；
## - 确认：同一请求已开战 = 同敌同遭遇按首次回执重放（不扣、不开战），换敌或跨遭遇拒 [constant X_STALE]；
##   否则交 Mod30Choice.submit 一次：关偷袭、已取、余量零、过期都在这里拒，不伤不扣；
##   只有原服务确认的偷袭（act = ambush，outcome = battle）才进 Mod41Fight.fight；
##   普通迎战（act = fight）另走 [method plain_fight]：同一场景的双方出手，没有偷袭削血，不借 T26 的 plain 偷袭；
## - 开战按确认时的乘机开关定快照，战中自动结算，无需输入。
## 状态 {v, save, trip, prac（演练原状态）, rec41, fights}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod51Start
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")

const V := 1
const X_STALE := "mod51:stale"
const A_AMBUSH := "ambush"
const A_FIGHT := "fight"

const BLOCKED := [
	{"at": "the action page confirm and the fight start are two hosts (P07ActionChoicePractice.request, then a fight)",
		"need": "one call: Mod51Start.go (submit through Mod30Choice, then Mod41Fight.fight for a confirmed ambush only)"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _absent(s: Dictionary, cfg: Mod51Config) -> bool:
	return not Mod51Keys.present() or cfg.c30 == null or (s.get("prac", {}) as Dictionary).is_empty()


## 演练对象（原状态的副本）
static func prac(s: Dictionary) -> Object:
	var P: Variant = Mod51Keys.get_script_at(Mod51Keys.PRACTICE)
	var p: Object = P.open({})
	p.set("st", (s["prac"] as Dictionary).duplicate(true))
	return p


## 新的一处战点：[param opts] 交 L2-13 演练（left、cards、seed 等）
static func open(save: String, trip: String, cfg: Mod51Config, opts: Dictionary = {}) -> Dictionary:
	var s := {"v": V, "save": save, "trip": trip, "prac": {}, "rec41": Mod41Fight.fresh_rec(), "fights": {}}
	if not Mod51Keys.present() or cfg.c30 == null:
		return _no(s, Mod51Keys.WHY_ABSENT)
	var P: Variant = Mod51Keys.get_script_at(Mod51Keys.PRACTICE)
	var p: Object = P.open(opts)
	s["prac"] = (p.get("st") as Dictionary).duplicate(true)
	return _ok(s, {"left": int(s["prac"]["left"]), "enc": int(s["prac"]["enc"]["no"])})


static func _where(s: Dictionary) -> String:
	var ps: Dictionary = s["prac"]
	return "%s@%s@%d@%d" % [String(s["save"]), String(s["trip"]), int(ps["enemy"]["inst"]), int(ps["enc"]["no"])]


## 显示时的意图凭据（不能选 = {"why": 原因}）：原 intent_of + 本层戳
static func look(s: Dictionary, cfg: Mod51Config, act: String) -> Dictionary:
	if _absent(s, cfg):
		return {"why": Mod51Keys.WHY_ABSENT}
	var C: Variant = Mod51Keys.get_script_at(Mod51Keys.M30_CHOICE)
	var p := prac(s)
	var it: Dictionary = C.intent_of(p, cfg.c30, act)
	if it.is_empty():
		return {"why": String(C.why(C.snapshot_of(p), cfg.c30, act)), "id": act}
	it["why"] = ""
	it["save"] = String(s["save"])
	it["trip"] = String(s["trip"])
	it["where"] = _where(s)
	it["wait_on"] = cfg.c41.on(Mod41Keys.WAIT)
	return it


## 确认 [param it]（显示时的凭据），请求号 [param req]；[param q] 开战输入 {scene, want_rush, rush_ok, wait}
static func go(s0: Dictionary, cfg: Mod51Config, it: Dictionary, req: String, q: Dictionary = {}) -> Dictionary:
	if _absent(s0, cfg):
		return _no(s0, Mod51Keys.WHY_ABSENT, {"cost": 0})
	var fights: Dictionary = s0["fights"]
	if fights.has(req):
		var seen: Dictionary = fights[req]
		if String(seen["where"]) != _where(s0):
			return _no(s0, X_STALE, {"cost": 0})     # 换敌或跨遭遇：旧请求不借原回执
		var again := seen.duplicate(true)
		again["replay"] = true
		return _ok(s0, again)
	if String(it.get("where", "")) != "" and String(it["where"]) != _where(s0):
		return _no(s0, X_STALE, {"cost": 0})
	var C: Variant = Mod51Keys.get_script_at(Mod51Keys.M30_CHOICE)
	var p := prac(s0)
	var where := _where(s0)
	var left0 := int(s0["prac"]["left"])
	var sub: Dictionary = C.submit(p, cfg.c30, it, req)
	if not bool(sub.get("ok", false)):
		return _no(s0, String(sub.get("why", "")), {"cost": 0, "sub": sub})
	if bool(sub.get("replay", false)):
		return _no(s0, X_STALE, {"cost": 0, "sub": sub})     # 演练已答过而本层没有开战回执：不补开战
	var act := String(sub["act"])
	var s := s0.duplicate(true)
	s["prac"] = (p.get("st") as Dictionary).duplicate(true)
	var fid := "m51:%s:%s" % [where, req]
	var fq := {"id": fid, "scene": String(q.get("scene", T.SC_MAIN)), "want_rush": bool(q.get("want_rush", false)),
		"rush_ok": bool(q.get("rush_ok", true)), "wait": int(q.get("wait", 1)), "resend": q.get("resend", [])}
	var fight := {}
	if act == A_AMBUSH and String(sub["outcome"]) == "battle":
		fight = Mod41Fight.fight(cfg.c41, s["rec41"], fq)
	elif String(sub["outcome"]) == "battle":
		fight = plain_fight(cfg, fq)
	var rec := {"req": req, "act": act, "where": where, "cost": int(sub["cost"]), "left_before": left0,
		"left": int(s["prac"]["left"]), "outcome": String(sub["outcome"]), "fight": fight, "replay": false}
	(s["fights"] as Dictionary)[req] = rec
	return _ok(s, rec)


## 普通迎战：同一场景的双方出手（T26 的事件去掉偷袭那一行），敌人满血，先后手取原始起手时间；乘机照开关
static func plain_fight(cfg: Mod51Config, q: Dictionary) -> Dictionary:
	var scene := String(q.get("scene", T.SC_MAIN))
	var copies := int(q.get("wait", 1))
	var eff := Mod41Fight.wait_of(copies, cfg.c41)
	var st := D.fresh({"wait": eff})
	var lines: Array = []
	var waits: Array = []
	var first_me := -1
	var first_foe := -1
	var actual := ""
	for ev in T.events(scene, T.PICK_PLAIN):
		var e: Dictionary = ev
		if String(e["side"]) == "raid":
			continue
		var r := T.send(st, e)
		st = r["state"]
		var res: Dictionary = r["res"]
		var sd := String(e["side"])
		var kind := String(e.get("kind", ""))
		lines.append({"id": String(e["id"]), "side": sd, "kind": kind, "t": int(e["t"]), "hit": bool(e.get("hit", false)),
			"wait": int(res.get("wait", 0)), "dodged": bool(res.get("dodged", false)), "replay": false})
		if sd == "me" and kind == D.M_OWN:
			if first_me < 0:
				first_me = int(e["t"])
			if actual == "":
				actual = T.GUESS_ME
			if bool(e.get("hit", false)):
				waits.append({"id": String(e["id"]), "t": int(e["t"]), "wait": int(res.get("wait", 0))})
		elif sd == "foe" and kind in [D.F_HIT, D.F_UNDODGEABLE]:
			if first_foe < 0:
				first_foe = int(e["t"])
			if actual == "":
				actual = T.GUESS_FOE
	var total := 0
	for w in waits:
		total += int(w["wait"])
	return {"id": String(q.get("id", "")), "scene": scene, "pick": "fight", "copies": copies, "eff": eff, "left": T.FOE_HP, "cut": 0,
		"actual": actual, "first_me": first_me, "first_foe": first_foe, "waits": waits,
		"first_wait": int(waits[0]["wait"]) if not waits.is_empty() else -1, "wait_total": total, "lines": lines, "replay": false}


## 可比事实
static func facts(s: Dictionary) -> Dictionary:
	var ps: Dictionary = s["prac"]
	var rows: Dictionary = {}
	for k in s["fights"]:
		var r: Dictionary = s["fights"][k]
		var f: Dictionary = r["fight"]
		rows[String(k)] = [String(r["act"]), int(r["cost"]), int(r["left"]), int(f.get("left", -1)), String(f.get("actual", "")),
			int(f.get("first_wait", -1)), int(f.get("wait_total", 0))]
	return {"left": int(ps["left"]), "enc": int(ps["enc"]["no"]), "enemy": int(ps["enemy"]["inst"]), "stage": String(ps["enc"]["stage"]),
		"ver": int(ps["ver"]), "fights": rows, "rec41": (s["rec41"]["fights"] as Dictionary).size()}
