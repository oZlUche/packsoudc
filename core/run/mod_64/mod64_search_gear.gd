## MOD-64：预查之后的搜索风险与换装共用一份记录。状态就是 [Mod43Desk] 的 st（唯一一个 P07AppraiserCheckPractice），
## 另加 risk（搜索结算记录）。查槽、鉴定、换装只走 Mod43Desk.intent / submit；搜索遇敌率的预览与结算只读同一份
## practice.record（MOD-35 的 Mod35Risk.preview / settle），本层从不再调一次 check。
## - 本章查过的实例、当前在身的实例、在身且未加工的实例分开列；
## - 关预查（appraiser.check）：新查被 MOD-22 拒，已查的事实照算修正；关修正（search.p4_cut）：只回到基础率；
## - 开场盾（gear.shield）与直伤（gear.hit）各管各的，与修正互不代关；
## - 缺 MOD-35：基础搜索照走（修正为 0），原因 [constant WHY_NO35]；缺 MOD-22：不能新查，也不伪造预查记录。
## 一次搜索按 存档 : 本趟种子 : 章 : 本章搜索号 绑定；预览不耗掷点，重复确认与读档回原结果不补抽；
## 报价带戳（关着的键、存档、章、布局、在身实例、动作数、搜索号），确认前任一变了 = 刷新报价，什么都不写。
## MOD-22（#1857）与 MOD-35（#1864）是临时配测，按路径加载。
class_name Mod64SearchGear
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const M35_CONFIG := "res://core/run/mod_35/mod35_config.gd"
const M35_RISK := "res://core/run/mod_35/mod35_risk.gd"
const CUT_KEY := "search.p4_cut"

const WHY_NO35 := "mod64:mod35_absent"
const X_STALE := "mod64:stale"
const X_ROLL := "mod64:roll"

const V := 1


#region 依赖与配置
static func have35() -> bool:
	return ResourceLoader.exists(M35_CONFIG) and ResourceLoader.exists(M35_RISK)


static func have22() -> bool:
	return Mod43Keys.m22_present()


## 一份原始配置解析成两层：{raw, dev, c43 (Mod43Config), c35 (Mod35Config 或 null)}
static func config(raw: Variant = {}, dev: Variant = {}) -> Dictionary:
	var r: Dictionary = (raw as Dictionary).duplicate(true) if raw is Dictionary else {}
	var d: Dictionary = (dev as Dictionary).duplicate(true) if dev is Dictionary else {}
	var c35: Variant = null
	if have35():
		c35 = load(M35_CONFIG).from(r)
	return {"raw": r, "dev": d, "c43": Mod43Config.from(r, d), "c35": c35}


static func cut_on(cfg: Dictionary) -> bool:
	var c35: Variant = cfg["c35"]
	return c35 != null and bool(c35.on(StringName(CUT_KEY)))


static func cut_why(cfg: Dictionary) -> String:
	var c35: Variant = cfg["c35"]
	return WHY_NO35 if c35 == null else String(c35.why_off(StringName(CUT_KEY)))


static func off_keys(cfg: Dictionary) -> Array[String]:
	var out: Array[String] = (cfg["c43"] as Mod43Config).off_keys()
	if not cut_on(cfg):
		out.append(CUT_KEY)
	return out
#endregion


#region 状态
static func fresh(save: String, cards: Array, opts: Dictionary = {}) -> Dictionary:
	var st := Mod43Desk.fresh(save, cards, opts)
	st["risk"] = {"searches": {}}
	st["v"] = V
	return st


static func practice(st: Dictionary) -> P07AppraiserCheckPractice:
	return st["p"]


## 本章已结算的搜索数（下一次的 k）
static func search_no(st: Dictionary) -> int:
	var ch := practice(st).chapter()
	var n := 0
	for sid in st["risk"]["searches"]:
		if int((st["risk"]["searches"][sid] as Dictionary)["ch"]) == ch:
			n += 1
	return n


static func search_id(st: Dictionary, no: int) -> String:
	var p := practice(st)
	return "%s:%d:%d:%d" % [String(st["save"]), p.trip_seed(), p.chapter(), no]
#endregion


#region 只读
## 三组实例（演练 uid → 实例号）：本章查过（不同件，不含回看）、当前在身、在身且未加工
static func pieces(st: Dictionary) -> Dictionary:
	var p := practice(st)
	var inst := {}
	var uids: Dictionary = p.built()["uids"]
	for u in uids:
		inst[int(u)] = int(uids[u])
	var ch := p.chapter()
	var checked: Array = []
	for c in p.record.get("checks", []):
		var row: Dictionary = c
		if int(row["ch"]) == ch and not bool(row.get("again", false)) and not checked.has(int(row["uid"])):
			checked.append(int(row["uid"]))
	var on_now: Array = []
	var raw: Array = []
	for piece in p.pieces:
		if bool(piece["on"]):
			on_now.append(int(piece["uid"]))
			if int(piece["proc"]) == 0:
				raw.append(int(piece["uid"]))
	return {"checked": checked, "on": on_now, "raw": raw, "inst": inst,
		"keys": {"checked": _keys(p, checked), "on": _keys(p, on_now), "raw": _keys(p, raw)}}


static func _keys(p: P07AppraiserCheckPractice, uids: Array) -> Array:
	var out: Array = []
	for u in uids:
		out.append(String(p.piece(int(u))["key"]))
	return out


## 第 k 次搜索的遇敌率（只读，不动记录与随机流）：{k, base, cut, now, held, counted, off}
static func risk(st: Dictionary, cfg: Dictionary, k: int = -1) -> Dictionary:
	var p := practice(st)
	var kk := k if k >= 0 else search_no(st)
	if cfg["c35"] == null:
		var b := R.chance(kk, 0)
		return {"k": kk, "base": b, "cut": 0, "now": b, "held": p.holds(R.P4), "counted": 0, "off": WHY_NO35}
	var pv: Dictionary = load(M35_RISK).preview(p, cfg["c35"], kk)
	return {"k": kk, "base": float(pv["base"]), "cut": int(pv["cut"]), "now": float(pv["now"]), "held": bool(pv["held"]),
		"counted": int(pv["counted"]), "off": String(pv["off"])}


## 看板：Mod43Desk.look + 遇敌率 + 三组实例 + 修正键原因
static func look(st: Dictionary, cfg: Dictionary) -> Dictionary:
	var l := Mod43Desk.look(st, cfg["c43"])
	l["risk"] = risk(st, cfg)
	l["pieces"] = pieces(st)
	if not cut_on(cfg):
		(l["keys_off"] as Dictionary)[CUT_KEY] = cut_why(cfg)
	l["quote_stamp"] = stamp(st, cfg)
	return l
#endregion


#region 换装与预查（原意图与提交）
static func intent(st: Dictionary, cfg: Dictionary, kind: String, args: Array = []) -> Dictionary:
	return Mod43Desk.intent(st, cfg["c43"], kind, args)


static func submit(st: Dictionary, cfg: Dictionary, it: Dictionary) -> Dictionary:
	return Mod43Desk.submit(st, cfg["c43"], it)


static func act(st: Dictionary, cfg: Dictionary, kind: String, args: Array = []) -> String:
	return Mod43Desk.act(st, cfg["c43"], kind, args)


static func fight(st: Dictionary, cfg: Dictionary, scene: int = 0) -> Dictionary:
	return Mod43Desk.fight(st, cfg["c43"], scene)
#endregion


#region 搜索
static func stamp(st: Dictionary, cfg: Dictionary) -> String:
	var p := practice(st)
	var ons: Array[String] = []
	for u in Mod43Desk.on_uids(p):
		ons.append(str(u))
	return "%s@%s@%d@%s@%s@%d@%d" % [",".join(off_keys(cfg)), String(st["save"]), p.chapter(), p.layout(), ",".join(ons),
		p.acts.size(), search_no(st)]


## 本次搜索的掷点（0..99）：只由存档、趟、章、搜索号决定；预览不取
static func roll_of(sid: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("mod64|" + sid).hash()
	return rng.randi_range(0, 99)


## 报价（只读）：{sid, k, pct, base, cut, stamp}
static func quote(st: Dictionary, cfg: Dictionary) -> Dictionary:
	var no := search_no(st)
	var r := risk(st, cfg, no)
	return {"sid": search_id(st, no), "k": no, "pct": float(r["now"]), "base": float(r["base"]), "cut": int(r["cut"]),
		"stamp": stamp(st, cfg)}


## 确认一次搜索：{ok, why, replay, fresh (戳变了时的新报价), res {k, ch, pct, roll, met, cut}}。
## [param roll] 由宿主给（-1 = 按搜索号取）；同号已结算 = 原结果
static func confirm(st: Dictionary, cfg: Dictionary, q: Dictionary, roll: int = -1) -> Dictionary:
	var sid := String(q.get("sid", ""))
	var done: Dictionary = st["risk"]["searches"]
	if done.has(sid):
		return {"ok": true, "why": "", "replay": true, "fresh": {}, "res": (done[sid] as Dictionary).duplicate(true)}
	if String(q.get("stamp", "")) != stamp(st, cfg) or sid != search_id(st, search_no(st)):
		return {"ok": false, "why": X_STALE, "replay": false, "fresh": quote(st, cfg), "res": {}}
	var rl := roll if roll >= 0 else roll_of(sid)
	if rl > 99:
		return {"ok": false, "why": X_ROLL, "replay": false, "fresh": {}, "res": {}}
	var k := int(q["k"])
	var res: Dictionary
	if cfg["c35"] != null:
		var out: Dictionary = load(M35_RISK).settle(st["risk"], practice(st), cfg["c35"], sid, k, rl)
		st["risk"] = out["rec"]
		res = (out["res"] as Dictionary).duplicate(true)
	else:
		var pct := R.chance(k, 0)
		res = {"k": k, "ch": practice(st).chapter(), "pct": pct, "roll": rl, "met": float(rl) < pct, "cut": 0}
		(st["risk"]["searches"] as Dictionary)[sid] = res.duplicate(true)
	return {"ok": true, "why": "", "replay": false, "fresh": {}, "res": res}
#endregion


#region 存读
static func to_dict(st: Dictionary) -> Dictionary:
	return {"v": V, "save": String(st["save"]), "p": practice(st).to_dict(), "rec": (st["rec"] as Dictionary).duplicate(true),
		"scene": int(st["scene"]), "risk": (st["risk"] as Dictionary).duplicate(true)}


static func from_dict(d: Dictionary) -> Dictionary:
	var st := {"save": String(d["save"]), "p": P07AppraiserCheckPractice.from_dict(d["p"]), "rec": (d["rec"] as Dictionary).duplicate(true),
		"scene": int(d["scene"]), "risk": {"searches": {}}, "v": V}
	for sid in d["risk"]["searches"]:
		var r0: Dictionary = (d["risk"]["searches"][sid] as Dictionary).duplicate(true)
		for f in ["k", "ch", "roll", "cut"]:
			r0[f] = int(r0[f])
		r0["pct"] = float(r0["pct"])
		r0["met"] = bool(r0["met"])
		st["risk"]["searches"][String(sid)] = r0
	return st


static func round_trip(st: Dictionary) -> Dictionary:
	return from_dict(JSON.parse_string(JSON.stringify(to_dict(st))))
#endregion
