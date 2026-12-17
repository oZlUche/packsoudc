## MOD-26：把 [Mod26ChaosRules] 接到 L2-16 演练 [P07EscapeOddsPractice] 上的最小宿主（演练替身，不伪造实局支付；
## 实局宿主由一线按 MOD-26-evidence/calls.md 接）。偷取、探头、离开、开战、求饶都照演练原样走，不经这里。
class_name Mod26ChaosHost
extends RefCounted

const R := preload("res://core/run/mod_26/mod26_chaos_rules.gd")

var p: P07EscapeOddsPractice
var res: Dictionary = {}
var ledger: Dictionary = R.fresh_ledger()
var events: Array = []


static func over(practice: P07EscapeOddsPractice, keys: Dictionary) -> Mod26ChaosHost:
	var h := Mod26ChaosHost.new()
	h.p = practice
	h.res = keys
	return h


func req_now() -> String:
	return "c%d:%d" % [p.enc_no, (p.try_state["tries"] as Dictionary).size()]


func odds_now() -> Dictionary:
	if p.stage == "picking" and not p.candidate.is_empty():
		return R.estimate(p.ctx(), p.candidate)
	return R.odds(p.ctx())


func preview() -> Dictionary:
	return R.preview(res, p.try_state, p.ctx(), req_now())


## 提交凭据；成功的新判定把演练推到「脱身」或「开战」（与演练 chaos 相同）
func submit(ticket: Dictionary) -> Dictionary:
	var r := R.submit(res, p.try_state, p.ctx(), ticket)
	p.try_state = r["state"]
	if bool(r["ok"]) and not bool(r["res"].get("replay", false)):
		p.stage = "escaped" if bool(r["res"]["ok"]) else "fight"
		p.last_q = {"req": String(ticket["req"]), "enc": int(ticket["enc"])}
	events.append(["submit", String(ticket.get("req", "")), String(r["why"])])
	return r


func settle(enc: int) -> Dictionary:
	var r := R.settle(ledger, p.try_state, enc)
	ledger = r["ledger"]
	events.append(["settle", enc, String(r["why"])])
	return r
