## MOD-40：08P1 开场盾 / 08P3 武器直伤两个开关，套在 L2-12 原预查演练上。原 plan_of / play 原样调用，
## 关着只把那张牌从递进去的持牌里拿掉：单关只去对应的一项，双关时物品、预查历史、装备属性与其他伤害照原。
## 换装带看过的戳（关着的键 + 演练动作数）：戳变了 = 拒 stale，附新看板。
## 开战带开战号：第一次按当时的开关与布局打完并锁定，之后同号只回锁定的结果，开关再变不重算。
## 每次开战都用同一布局、不持牌的一场作对照，换武器本身的差值不算成加成。
class_name Mod40Gear
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const F := preload("res://core/run/faith/p07_appraiser_check_fight.gd")

const X_STALE := "stale"

const BLOCKED := [
	{"at": "P07AppraiserCheckFight.plan_of / play read 08P1 / 08P3 from the held cards; no switch",
		"need": "the fight host passes held without 08P1 / 08P3 while gear.shield / gear.hit is off (Mod40Gear.held_of)"},
]


static func fresh_rec() -> Dictionary:
	return {"fights": {}}


## 递给原服务的持牌：关着的那张拿掉
static func held_of(p: P07AppraiserCheckPractice, cfg: Mod40Config) -> Array[String]:
	var out: Array[String] = []
	for c in p.held():
		if c == R.P1 and not cfg.on(Mod40Keys.SHIELD):
			continue
		if c == R.P3 and not cfg.on(Mod40Keys.HIT):
			continue
		out.append(c)
	return out


static func stamp(p: P07AppraiserCheckPractice, cfg: Mod40Config) -> String:
	return "%s@%d" % [",".join(cfg.off_keys()), p.acts.size()]


## 看板（只读）：{shield, pct, p1 {rows, over}, p3 {rows, over}, inst (演练 uid → 实例 uid), off {卡 → 原因}, stamp}
static func look(p: P07AppraiserCheckPractice, cfg: Mod40Config) -> Dictionary:
	var built := p.built()
	var pl := F.plan_of(built, p.pieces, p.record, held_of(p, cfg), String(p.record["p1_cat"]))
	var inst := {}
	var uids: Dictionary = built["uids"]
	for u in uids:
		inst[int(u)] = int(uids[u])
	var off := {}
	if p.holds(R.P1) and not cfg.on(Mod40Keys.SHIELD):
		off[R.P1] = cfg.why_off(Mod40Keys.SHIELD)
	if p.holds(R.P3) and not cfg.on(Mod40Keys.HIT):
		off[R.P3] = cfg.why_off(Mod40Keys.HIT)
	return {"shield": int(pl["shield"]), "pct": int(pl["pct"]),
		"p1": {"rows": (pl["p1"]["rows"] as Array).duplicate(), "over": (pl["p1"]["over"] as Array).duplicate()},
		"p3": {"rows": (pl["p3"]["rows"] as Array).duplicate(), "over": (pl["p3"]["over"] as Array).duplicate()},
		"inst": inst, "off": off, "stamp": stamp(p, cfg)}


## 换装（原 equip / unequip）。[param seen] 换装所依据的看板（可空）
static func wear(p: P07AppraiserCheckPractice, cfg: Mod40Config, uid: int, on: bool, seen: Dictionary = {}) -> Dictionary:
	if not seen.is_empty() and String(seen.get("stamp", "")) != stamp(p, cfg):
		return {"why": X_STALE, "fresh": look(p, cfg)}
	var why := p.equip(uid) if on else p.unequip(uid)
	return {"why": why, "fresh": {}}


## 开战（同一布局：按有效持牌打一场 + 不持牌对照一场）。[param id] 开战号：同号只回锁定的结果
static func fight(p: P07AppraiserCheckPractice, cfg: Mod40Config, rec: Dictionary, id: String, row: Dictionary = {}) -> Dictionary:
	var done: Dictionary = rec["fights"]
	if done.has(id):
		var again: Dictionary = (done[id] as Dictionary).duplicate(true)
		again["replay"] = true
		return again
	var cat := String(p.record["p1_cat"])
	var eff := held_of(p, cfg)
	var a := F.play(p.pieces, p.layout(), p.record, eff, cat, row)
	var b := F.play(p.pieces, p.layout(), p.record, [] as Array[String], cat, row)
	var pl: Dictionary = a["plan"]
	var res := {"id": id, "held": eff.duplicate(), "off": cfg.off_keys(), "layout": p.layout(),
		"p1_rows": (pl["p1"]["rows"] as Array).duplicate(), "p1_over": (pl["p1"]["over"] as Array).duplicate(),
		"p3_rows": (pl["p3"]["rows"] as Array).duplicate(), "p3_over": (pl["p3"]["over"] as Array).duplicate(),
		"granted": int(pl["shield"]), "absorbed": int(a["shield"]), "pct": int(pl["pct"]), "boosted": int(a["boosted"]),
		"dealt_with": int(a["dealt"]), "dealt_plain": int(b["dealt"]), "hits": int(a["hits"]), "replay": false}
	done[id] = res.duplicate(true)
	return res
