## MOD-65：先手准备与识破的自动结算。用 T23 样例 [P07TrialHeadstart] 的事件序列与 L2-17 原闪避服务
## [P07AndreusCombosDodge]（fresh / mine / foe / other_loss 原样调用），开战时在背包冻结三项事实：01P1 资格（持牌）、
## 既有识破份数、洞察层数。两个开关分开查询：关着只把递进 fresh 的 head 换成 false 或 see 换成 0，
## 冻结的持牌、份数和洞察原样留在回执里（一项关闭不清另一项）。
## 开战号锁定：开战时定开关快照，事后再改不重算；同号只回首次回执；未打完的一场可存读后接着打，同号不会多开一场。
## 战斗内全自动，不收任何选择；演练的猜题、选样本等操作不进入这里（q 里出现也忽略）。
class_name Mod65Fight
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
const H := preload("res://core/run/faith/p07_trial_headstart.gd")

const X_OK := ""
const X_ID := "no_id"           # 分步结算需要开战号
const X_HELD := "bad_held"      # 冻结事实坏值（持牌非布尔、份数或洞察非整数或为负）
const X_SCENE := "bad_scene"
const X_DONE := "done"          # 这一场已打完
const X_OPEN := "open"          # 同号已开、未打完（不另开一场）
const X_STALE := "stale"        # 拿的是旧副本（已有更新的进度），不再多走一步

## 不持牌时的原因
const NOT_HELD := "not_held"

## 样例持牌事实（首单无外置配件）：持 01P1、一份识破；洞察由开场样本给
const SAMPLE_HELD := {"head": true, "see": 1}

const BLOCKED := [
	{"at": "P07AndreusCombosDodge.fresh reads head / see as held; no switch",
		"need": "the fight host passes head = false / see = 0 while the key is off (Mod65Fight.head_of / see_of); held facts stay"},
]


static func fresh_rec() -> Dictionary:
	return {"fights": {}, "open": {}}


## 开战时冻结的背包事实。[param q]：head（是否持 01P1）、see（识破份数）、insight（洞察层数）；缺项用样例
## （head 开、see 1、insight 1）。返回 {ok, why, held}
static func held_of(q: Dictionary) -> Dictionary:
	var head: Variant = q.get("head", SAMPLE_HELD["head"])
	var see: Variant = q.get("see", SAMPLE_HELD["see"])
	var insight: Variant = q.get("insight", H.ORIGINAL_INSIGHT)
	if not head is bool or not _whole(see) or not _whole(insight):
		return {"ok": false, "why": X_HELD, "held": {}}
	return {"ok": true, "why": X_OK, "held": {"head": head, "see": int(see), "insight": int(insight)}}


static func _whole(v: Variant) -> bool:
	if v is int:
		return int(v) >= 0
	if v is float:
		return float(v) >= 0.0 and is_equal_approx(float(v), roundf(float(v)))
	return false


## 先手准备是否生效：{on, why}（why：""、not_held 或开关原因）
static func head_of(cfg: Mod65Config, held: Dictionary) -> Dictionary:
	if not bool(held.get("head", false)):
		return {"on": false, "why": NOT_HELD}
	return {"on": cfg.on(Mod65Keys.HEAD), "why": cfg.why_off(Mod65Keys.HEAD)}


## 识破生效份数：{n, why}
static func see_of(cfg: Mod65Config, held: Dictionary) -> Dictionary:
	if int(held.get("see", 0)) <= 0:
		return {"n": 0, "why": NOT_HELD}
	return {"n": int(held["see"]) if cfg.on(Mod65Keys.SEE) else 0, "why": cfg.why_off(Mod65Keys.SEE)}


## 开一场。[param q]：id、scene（T23 场景）、head / see / insight（冻结事实）、resend（再送一次的事件 id 列表）。
## 返回 {ok, why, fight}；同号已打完 = ok 且 fight 为首次回执（replay）；同号未打完 = 拒绝 open（不另开）
static func open(cfg: Mod65Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var id := String(q.get("id", ""))
	if id != "" and (rec["fights"] as Dictionary).has(id):
		var again: Dictionary = (rec["fights"][id] as Dictionary).duplicate(true)
		again["replay"] = true
		return {"ok": true, "why": X_OK, "fight": again}
	if id != "" and (rec["open"] as Dictionary).has(id):
		return {"ok": false, "why": X_OPEN, "fight": {}}
	var scene := String(q.get("scene", H.SC_MAIN))
	if not H.SCENES.has(scene):
		return {"ok": false, "why": X_SCENE, "fight": {}}
	var h := held_of(q)
	if not bool(h["ok"]):
		return {"ok": false, "why": String(h["why"]), "fight": {}}
	var held: Dictionary = h["held"]
	var hd := head_of(cfg, held)
	var se := see_of(cfg, held)
	var resend: Array = []
	for x in q.get("resend", []):
		resend.append(String(x))
	var f := {"id": id, "scene": scene, "held": held, "head_on": bool(hd["on"]), "head_why": String(hd["why"]),
		"see_n": int(se["n"]), "see_why": String(se["why"]), "off": cfg.off_keys(), "resend": resend, "next": 0,
		"count": H.events(scene).size(), "s": D.fresh({"head": bool(hd["on"]), "see": int(se["n"]), "insight": int(held["insight"])}),
		"lines": [], "done": false, "replay": false}
	if id != "":
		(rec["open"] as Dictionary)[id] = f.duplicate(true)
	return {"ok": true, "why": X_OK, "fight": f}


## 下一事件（连同它的重发）。[param rec] 里有同号未完的一场就以那份为准；拿着旧副本（进度落后）= 拒绝 stale，不多走一步
static func next(rec: Dictionary, f0: Dictionary) -> Dictionary:
	var id := String(f0.get("id", ""))
	var f: Dictionary = f0
	if id != "":
		if (rec["fights"] as Dictionary).has(id):
			return {"ok": false, "why": X_DONE, "fight": (rec["fights"][id] as Dictionary).duplicate(true)}
		if (rec["open"] as Dictionary).has(id):
			f = rec["open"][id]
			if int(f0.get("next", -1)) != int(f["next"]):
				return {"ok": false, "why": X_STALE, "fight": f.duplicate(true)}
	f = f.duplicate(true)
	if bool(f["done"]) or int(f["next"]) >= int(f["count"]):
		return {"ok": false, "why": X_DONE, "fight": f}
	var ev: Dictionary = H.events(String(f["scene"]))[int(f["next"])]
	var sends := 1 + (f["resend"] as Array).count(String(ev["id"]))
	for k in sends:
		var r := H.send(f["s"], ev)
		f["s"] = r["state"]
		(f["lines"] as Array).append(_line(int(f["next"]), ev, r["res"], k > 0))
	f["next"] = int(f["next"]) + 1
	if id != "":
		(rec["open"] as Dictionary)[id] = f.duplicate(true)
	return {"ok": true, "why": X_OK, "fight": f}


## 结束：未送完的事件全部送完，出回执并锁定
static func finish(rec: Dictionary, f0: Dictionary) -> Dictionary:
	var id := String(f0.get("id", ""))
	if id != "" and (rec["fights"] as Dictionary).has(id):
		var again: Dictionary = (rec["fights"][id] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var f := f0
	if id != "" and (rec["open"] as Dictionary).has(id):
		f = rec["open"][id]
	while int(f["next"]) < int(f["count"]):
		f = next(rec, f)["fight"]
	var out := receipt(f)
	if id != "":
		(rec["open"] as Dictionary).erase(id)
		(rec["fights"] as Dictionary)[id] = out.duplicate(true)
	return out


## 一次打完（open + finish）
static func fight(cfg: Mod65Config, rec: Dictionary, q: Dictionary) -> Dictionary:
	var o := open(cfg, rec, q)
	if not bool(o["ok"]):
		return {"ok": false, "why": String(o["why"])}
	if bool(o["fight"].get("replay", false)):
		return o["fight"]
	return finish(rec, o["fight"])


## 一行逐次账：抵扣、实损与来源
static func _line(n: int, ev: Dictionary, res: Dictionary, again: bool) -> Dictionary:
	var side := String(ev["side"])
	var from: Array = []
	if int(res.get("absorbed", 0)) > 0:
		from.append("see")
	if int(res.get("head", 0)) > 0:
		from.append("head")
	var loss_in := int(res.get("loss_in", 0)) if side == "foe" else (int(res.get("loss", 0)) if side == "loss" else 0)
	return {"n": n, "id": String(ev["id"]), "side": side, "kind": String(ev.get("kind", "self" if side == "loss" else "")),
		"t": int(ev.get("t", 0)), "hit": bool(ev.get("hit", false)), "segments": int(ev.get("segments", 1)),
		"replay": again or bool(res.get("replay", false)), "loss_in": loss_in, "absorbed": int(res.get("absorbed", 0)),
		"loss": int(res.get("loss", 0)), "src": String(res.get("src", "")), "roll": int(res.get("roll", -1)),
		"head": int(res.get("head", 0)), "head_n": int(res.get("head_n", 0)), "from": from}


## 回执（只看事件回执，不看按键或总伤）
static func receipt(f: Dictionary) -> Dictionary:
	var s: Dictionary = f["s"]
	var gains: Array = []
	var absorbed := 0
	for line in f["lines"]:
		var l: Dictionary = line
		if bool(l["replay"]):
			continue
		absorbed += int(l["absorbed"])
		if String(l["side"]) == "me" and String(l["kind"]) == D.M_OWN and bool(l["hit"]):
			gains.append(int(l["head"]))
	return {"ok": true, "id": String(f["id"]), "scene": String(f["scene"]), "held": (f["held"] as Dictionary).duplicate(true),
		"head_on": bool(f["head_on"]), "head_why": String(f["head_why"]), "see_n": int(f["see_n"]), "see_why": String(f["see_why"]),
		"off": (f["off"] as Array).duplicate(), "gains": gains, "head_total": D.head_total(s), "absorbed": absorbed,
		"lost": int(s["lost"]), "see_used": bool(s["see_used"]), "head_over": bool(s["head_over"]),
		"insight_after": int(s["insight"]), "see_cap": int(f["see_n"]) * (D.SEE_BASE + D.SEE_PER_INSIGHT * int(f["held"]["insight"])),
		"lines": (f["lines"] as Array).duplicate(true), "shown": int(f["next"]), "count": int(f["count"]), "replay": false}
