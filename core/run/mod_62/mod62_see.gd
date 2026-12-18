## MOD-62：识破从普通升级到首次受击减伤。升级照走 MOD-54（Mod54Growth.offer / pick / skip → MOD-31 → 共享账本）；
## 开战时本层用 P07ActionLedgerCards.copies(ledger, "see_through") 读实持份数，按 combat.see_through 定生效份数
## （开 = 实持，关或坏值 = 0），作为 see 交 Mod54Growth.start（经 MOD-38 进 P07AndreusCombosDodge.fresh）。
## 主机在开局选项里自报 see = 拒 [constant Mod62Keys.WHY_SELF]。开战这一刻定快照（实持、生效、键、洞察），战中再改键或
## 再拿牌都不改这一场；事件只走 Mod54Growth.send，首个未闪过且有正伤的普通命中 / 不可闪攻击按每份 4 + 2 × 洞察抵扣一次。
## 状态 {v, s54, snaps}。每个操作 {ok, why, state, res}，不改传入状态。
class_name Mod62See
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const V := 1

const BLOCKED := [
	{"at": "Mod54Growth.start passes see from the host's options as given",
		"need": "the fight host starts through Mod62See.start, which reads the held see_through copies from the ledger and refuses a self-reported see"},
	{"at": "P07AndreusCombosDodge applies see with no switch",
		"need": "Mod62See.start passes see 0 while combat.see_through is off or invalid (the card stays held)"},
]


static func _no(st: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": st, "res": res}


static func _ok(st: Dictionary, res: Dictionary) -> Dictionary:
	return {"ok": true, "why": "", "state": st, "res": res}


static func _wrap(st: Dictionary, r: Dictionary) -> Dictionary:
	if not bool(r["ok"]):
		return _no(st, String(r["why"]), r["res"])
	var out := st.duplicate(true)
	out["s54"] = r["state"]
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["see_now"] = held(out)
	return _ok(out, res)


static func open(save: String, trip: String, cfg: Mod62Config) -> Dictionary:
	var r := Mod54Growth.open(save, trip, cfg.c54)
	var st := {"v": V, "s54": r["state"], "snaps": {}}
	if not bool(r["ok"]):
		return _no(st, String(r["why"]))
	return _ok(st, {"see": 0})


## 实持识破份数（账本不在 = 0）
static func held(st: Dictionary) -> int:
	var C: Variant = Mod54Keys.get_script_at(Mod54Keys.CARDS)
	var led: Dictionary = (st.get("s54", {}) as Dictionary).get("ledger", {})
	if C == null or led.is_empty():
		return 0
	return int(C.copies(led, Mod62Keys.CARD))


static func offer(st: Dictionary, cfg: Mod62Config, up_id: String) -> Dictionary:
	return _wrap(st, Mod54Growth.offer(st["s54"], cfg.c54, up_id))


static func pick(st: Dictionary, cfg: Mod62Config, up_id: String, card: String, req: String) -> Dictionary:
	return _wrap(st, Mod54Growth.pick(st["s54"], cfg.c54, up_id, card, req))


static func skip(st: Dictionary, cfg: Mod62Config, up_id: String) -> Dictionary:
	return _wrap(st, Mod54Growth.skip(st["s54"], cfg.c54, up_id))


## 背包里的预览：实持、按当前键会生效几份、每份抵多少（[param insight]）
static func look(st: Dictionary, cfg: Mod62Config, insight: int = 0) -> Dictionary:
	var n := held(st)
	var eff := n if cfg.see_on() else 0
	return {"held": n, "eff": eff, "why": cfg.see_why(), "per": D.SEE_BASE + D.SEE_PER_INSIGHT * insight,
		"block": eff * (D.SEE_BASE + D.SEE_PER_INSIGHT * insight)}


## 开一场 [param id]：[param o] 其余开局选项（insight、light、feint、head、seed 等；不收 see）。同号已开 = 原开局与原快照
static func start(st: Dictionary, cfg: Mod62Config, id: String, o: Dictionary = {}) -> Dictionary:
	if o.has("see"):
		return _no(st, Mod62Keys.WHY_SELF)
	if (st["snaps"] as Dictionary).has(id):
		var again := Mod54Growth.start(st["s54"], cfg.c54, id, o)
		var res0: Dictionary = (again["res"] as Dictionary).duplicate(true)
		res0["see"] = (st["snaps"][id] as Dictionary).duplicate(true)
		return {"ok": again["ok"], "why": again["why"], "state": st, "res": res0}
	var n := held(st)
	var eff := n if cfg.see_on() else 0
	var p := o.duplicate(true)
	p["see"] = eff
	var r := Mod54Growth.start(st["s54"], cfg.c54, id, p)
	if not bool(r["ok"]):
		return _no(st, String(r["why"]), r["res"])
	var out := st.duplicate(true)
	out["s54"] = r["state"]
	var snap := {"held": n, "eff": eff, "on": cfg.see_on(), "why": cfg.see_why(), "insight": int(o.get("insight", 0)),
		"per": D.SEE_BASE + D.SEE_PER_INSIGHT * int(o.get("insight", 0))}
	(out["snaps"] as Dictionary)[id] = snap
	var res: Dictionary = (r["res"] as Dictionary).duplicate(true)
	res["see"] = snap.duplicate(true)
	return _ok(out, res)


## 送一个事件（Mod54Growth.send；同一出手重送 = 原服务重放）
static func send(st: Dictionary, id: String, ev: Dictionary) -> Dictionary:
	if not (st["snaps"] as Dictionary).has(id):
		return _no(st, Mod54Growth.X_NO_FIGHT)
	var r := Mod54Growth.send(st["s54"], id, ev)
	if not bool(r["ok"]):
		return _no(st, String(r["why"]), r["res"])
	var out := st.duplicate(true)
	out["s54"] = r["state"]
	return _ok(out, r["res"])


## 一场的可比事实：快照 + 识破是否已用、抵了多少 + MOD-54 的层数 / 计数 / 实损
static func fight_facts(st: Dictionary, id: String) -> Dictionary:
	var f := Mod54Growth.fight_facts(st["s54"], id)
	if f.is_empty():
		return {}
	var fs: Dictionary = st["s54"]["fights"][id]
	var ds: Dictionary = fs["state"]
	var absorbed := 0
	var at := ""
	var rolls: Array = []
	for r in fs["rows"]:
		var row: Dictionary = r
		if bool(row.get("replay", false)):
			continue
		if int(row.get("absorbed", 0)) > 0:
			absorbed += int(row["absorbed"])
			at = String(row["id"])
		if row.has("roll"):
			rolls.append(int(row["roll"]))
	f["see"] = (st["snaps"][id] as Dictionary).duplicate(true)
	f["see_left"] = int(ds["see"])
	f["see_used"] = bool(ds["see_used"])
	f["absorbed"] = absorbed
	f["absorbed_at"] = at
	f["lost"] = int(ds["lost"])
	f["head_over"] = bool(ds["head_over"])
	f["rolls"] = rolls
	return f
