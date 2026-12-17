## MOD-56：偷袭与迎战按实际乘机份数开战。背包里的牌全走 MOD-53（Mod53Seize.offer / pick，经 MOD-31 与共享账本），
## 选单、扣行动与开战全走 MOD-51（Mod51Start.look / go，经 MOD-30 与 MOD-41）。本层只把两段接上：
## - 显示：[method look] = Mod51Start.look + 这一刻账本里的乘机份数、份数来源、抢先方案（想抢先而 rush_ok 不成立 = 普通）；
## - 确认：[method go] 在确认这一刻重读份数，与显示时不同（换牌）或抢先资格已失 = 拒 [constant X_STALE]，带新方案，
##   不扣、不开战；否则把份数显式交 Mod51Start.go 的 q.wait（零份也交 0），由 51 扣一次行动、开一次战。
##   主机不得自报份数（q 里带 wait = 拒 [constant X_SELF]）。Mod53Seize.fight 只作独立对照，不入账、不开战。
## - 开战即锁：自确认起到 [method end] 之前，背包供选与选牌拒 [constant X_BATTLE]，不改账本；新到的升级留到回背包再开。
## - 同一请求再发 = 首次回执（不再读账本、不扣、不开战，之后改键或换牌都不重算）；换敌或跨遭遇拒。
## - MOD-53 不在：背包拒 [constant Mod56Keys.WHY_NO53]，开战显式交 0 份（不虚构一份），普通迎战照走。
## 状态 {v, save, trip, s51, s53, fights, battle}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod56Start
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")

const V := 1
const X_STALE := "mod56:stale"
const X_SELF := "mod56:self_report"
const X_BATTLE := "mod56:in_battle"
const X_NOT_OPEN := "mod56:no_battle"
const SRC_LEDGER := "ledger"
const SRC_ABSENT := "absent"

const BLOCKED := [
	{"at": "Mod51Start.go defaults q.wait to one copy when the host leaves it out",
		"need": "one call: Mod56Start.go reads the held copies (Mod53Seize.copies) at confirm time and passes them, 0 included"},
	{"at": "the pack upgrade offer / pick stays open while a fight runs",
		"need": "the pack host asks Mod56Start.offer / pick, refused until Mod56Start.end(req) closes the fight"},
]


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func _ok(s: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": s, "res": res}


static func _s53() -> Variant:
	return Mod56Keys.get_script_at(Mod56Keys.M53_SEIZE)


static func _with53(s: Dictionary, cfg: Mod56Config) -> bool:
	return Mod56Keys.has53() and cfg.c53 != null and not (s.get("s53", {}) as Dictionary).is_empty()


static func open(save: String, trip: String, cfg: Mod56Config, opts: Dictionary = {}) -> Dictionary:
	var o := Mod51Start.open(save, trip, cfg.c51, opts)
	var s := {"v": V, "save": save, "trip": trip, "s51": o["state"], "s53": {}, "fights": {}, "battle": ""}
	if not bool(o["ok"]):
		return _no(s, String(o["why"]))
	if Mod56Keys.has53() and cfg.c53 != null:
		s["s53"] = (_s53().open(save, trip, cfg.c53) as Dictionary)["state"]
	return _ok(s, {"left": int(o["res"]["left"]), "held": held(s), "src": src(s)})


## 现在持有的乘机份数（账本不在 = 0）
static func held(s: Dictionary) -> int:
	if not Mod56Keys.has53() or (s.get("s53", {}) as Dictionary).is_empty():
		return 0
	return int(_s53().copies(s["s53"]))


static func src(s: Dictionary) -> String:
	return SRC_LEDGER if Mod56Keys.has53() and not (s.get("s53", {}) as Dictionary).is_empty() else SRC_ABSENT


static func _pack(s0: Dictionary, cfg: Mod56Config, op: String, args: Array) -> Dictionary:
	if String(s0.get("battle", "")) != "":
		return _no(s0, X_BATTLE, {"battle": String(s0["battle"])})
	if not _with53(s0, cfg):
		return _no(s0, Mod56Keys.WHY_NO53)
	var r: Dictionary = _s53().callv(op, [s0["s53"], cfg.c53] + args)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	var s := s0.duplicate(true)
	s["s53"] = r["state"]
	return _ok(s, r["res"])


## 背包：开一次普通升级（交 Mod53Seize.offer）
static func offer(s0: Dictionary, cfg: Mod56Config, up_id: String) -> Dictionary:
	return _pack(s0, cfg, "offer", [up_id])


## 背包：选牌（交 Mod53Seize.pick）
static func pick(s0: Dictionary, cfg: Mod56Config, up_id: String, card: String, req: String) -> Dictionary:
	return _pack(s0, cfg, "pick", [up_id, card, req])


## 显示方案：[param q] {rush_ok, want_rush}。不能选 = {"why": 原因}
static func look(s: Dictionary, cfg: Mod56Config, act: String, q: Dictionary = {}) -> Dictionary:
	if String(s.get("battle", "")) != "":
		return {"why": X_BATTLE, "id": act}
	var it := Mod51Start.look(s["s51"], cfg.c51, act)
	if String(it.get("why", "")) != "":
		return it
	var ok := bool(q.get("rush_ok", true))
	var n := held(s)
	it["held"] = n
	it["src"] = src(s)
	it["rush_ok"] = ok
	it["rush"] = act == Mod51Start.A_AMBUSH and bool(q.get("want_rush", false)) and ok
	it["plan"] = (T.PICK_RUSH if bool(it["rush"]) else T.PICK_PLAIN) if act == Mod51Start.A_AMBUSH else "fight"
	it["eff"] = Mod41Fight.wait_of(n, cfg.c51.c41)
	return it


## 确认 [param it]（显示时的方案），请求号 [param req]；[param q] {scene, rush_ok, resend}（不收 wait）
static func go(s0: Dictionary, cfg: Mod56Config, it: Dictionary, req: String, q: Dictionary = {}) -> Dictionary:
	if not Mod56Keys.present():
		return _no(s0, Mod51Keys.WHY_ABSENT, {"cost": 0})
	if q.has("wait"):
		return _no(s0, X_SELF, {"cost": 0})
	var fights: Dictionary = s0["fights"]
	if fights.has(req):
		var seen: Dictionary = fights[req]
		if String(seen["where"]) != Mod51Start._where(s0["s51"]):
			return _no(s0, X_STALE, {"cost": 0})
		var again := seen.duplicate(true)
		again["replay"] = true
		return _ok(s0, again)
	if String(s0.get("battle", "")) != "":
		return _no(s0, X_BATTLE, {"cost": 0, "battle": String(s0["battle"])})
	var n := held(s0)
	var ok_now := bool(q.get("rush_ok", true))
	var act := String(it.get("id", ""))
	if it.has("held") and (int(it["held"]) != n or (bool(it.get("rush", false)) and not ok_now)):
		var fresh := look(s0, cfg, act, {"rush_ok": ok_now, "want_rush": bool(it.get("rush", false))})
		return _no(s0, X_STALE, {"cost": 0, "fresh": fresh})
	var rush := bool(it.get("rush", false)) and ok_now
	var fq := {"scene": String(q.get("scene", T.SC_MAIN)), "want_rush": rush, "rush_ok": ok_now, "wait": n,
		"resend": q.get("resend", [])}
	var r := Mod51Start.go(s0["s51"], cfg.c51, it, req, fq)
	if not bool(r["ok"]):
		var res0: Dictionary = (r["res"] as Dictionary).duplicate(true)
		res0["cost"] = 0
		return _no(s0, String(r["why"]), res0)
	var s := s0.duplicate(true)
	s["s51"] = r["state"]
	var rec: Dictionary = (r["res"] as Dictionary).duplicate(true)
	rec["held"] = n
	rec["src"] = src(s0)
	rec["contrast"] = _contrast(s0, cfg, rec, fq)
	(s["fights"] as Dictionary)[req] = rec
	if not (rec["fight"] as Dictionary).is_empty():
		s["battle"] = req
	return _ok(s, rec)


## MOD-53 的独立对照（只读一份副本，不入账）：同场景、同抢先、同份数
static func _contrast(s: Dictionary, cfg: Mod56Config, rec: Dictionary, fq: Dictionary) -> Dictionary:
	if String(rec["act"]) != Mod51Start.A_AMBUSH or (rec["fight"] as Dictionary).is_empty() or not _with53(s, cfg):
		return {}
	var c: Dictionary = (_s53().fight((s["s53"] as Dictionary).duplicate(true), cfg.c53, {"enemy": "c", "scene": fq["scene"],
		"req": "contrast", "want_rush": fq["want_rush"], "rush_ok": fq["rush_ok"]}) as Dictionary)["res"]
	var f: Dictionary = rec["fight"]
	var same: bool = c["lines"] == f["lines"] and c["waits"] == f["waits"] and int(c["left"]) == int(f["left"])
	return {"left": int(c["left"]), "actual": String(c["actual"]), "first_wait": int(c["first_wait"]),
		"wait_total": int(c["wait_total"]), "held": int(c["held"]), "same": same}


## 战斗结束、回到背包：解锁
static func end(s0: Dictionary, req: String) -> Dictionary:
	if String(s0.get("battle", "")) == "" or String(s0["battle"]) != req:
		return _no(s0, X_NOT_OPEN)
	var s := s0.duplicate(true)
	s["battle"] = ""
	return _ok(s, {"req": req})


## 可比事实
static func facts(s: Dictionary) -> Dictionary:
	var rows := {}
	for k in s["fights"]:
		var r: Dictionary = s["fights"][k]
		var f: Dictionary = r["fight"]
		rows[String(k)] = [String(r["act"]), int(r["held"]), String(r["src"]), int(r["cost"]), int(r["left"]), String(f.get("pick", "")),
			int(f.get("left", -1)), String(f.get("actual", "")), int(f.get("first_wait", -1)), int(f.get("wait_total", 0))]
	var f51 := Mod51Start.facts(s["s51"]) if not (s["s51"]["prac"] as Dictionary).is_empty() else {}
	var ups: Array = []
	if not (s.get("s53", {}) as Dictionary).is_empty():
		ups = (_s53().facts(s["s53"]) as Dictionary)["ups"]
	return {"left": int(f51.get("left", -1)), "enc": int(f51.get("enc", -1)), "rec41": int(f51.get("rec41", 0)), "held": held(s),
		"ups": ups, "battle": String(s["battle"]), "fights": rows}
