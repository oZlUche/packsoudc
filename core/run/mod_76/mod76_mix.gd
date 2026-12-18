## MOD-76：06P1 首笔有效治疗加成的独立效果查询与开战（套在 L2-11 原演练 + MOD-36 上）。
##
## 一场的开场由三块组成，各查各的（[method effects]）：基础种类盾（种类 × 3，不归本键）、06P1 加成（种类档 0 / 4 / 8 / 12，
## 本键关 = 0，原因另记）、06S1 汤（只看这一场熬没熬，归 MOD-36）。种类取真实百草囊（[method P07GardenerSeedPractice.pouch]，
## 带汤时是扣料之后的那一份），生成本场 plan 交原 [method P07GardenerSeedFight.play_plan]，治疗、汤、加成都由原战斗事件结算，
## 战斗里不弹窗。
## 本键开 = 原样交 [method Mod36Soup.fight]（与 MOD-36 逐字一致）。本键关：原 fight 在算开场与开打之间没有入口，本层用同一组
## 原件（soup_why、_soup_into、_use、pouch、play_plan）按原顺序走一遍，只把 plan.p1 置 0；MOD-36 的熬汤关、留籽关、
## 确认号去重照旧（[constant BLOCKED]）。
class_name Mod76Mix
extends RefCounted

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")

const X_STALE := "stale"

const BLOCKED := [
	{"at": "P07GardenerSeedPractice.fight builds plan.p1 from pouch() and plays at once (core/run/faith/p07_gardener_seed_practice.gd)",
		"need": "fight(opts) takes mix: false → plan.p1 = 0 (the shield, the soup, the pieces used and the seeds kept stay as they are)"},
]


## 一场开场三块：{kinds, shield, p1, p1_tier（原档，不看开关）, p1_why（"" = 生效；no_card / 本键原因）, soup}
static func effects(kinds: int, held: Array, soup: bool, cfg: Mod76Config) -> Dictionary:
	var k := clampi(kinds, 0, int(R.NUMBERS["max_kinds"]))
	var tier := R.mix_extra(k)
	var why := ""
	if not held.has(Mod76Keys.CARD):
		why = "no_card"
	elif not cfg.on(Mod76Keys.MIX):
		why = cfg.why_off(Mod76Keys.MIX)
	return {"kinds": k, "shield": k * int(R.NUMBERS["per_kind"]), "p1": tier if why == "" else 0, "p1_tier": tier, "p1_why": why,
		"soup": int(R.NUMBERS["s1_heal"]) if soup and held.has("06S1") else 0}


## 交原战斗的 plan（只这四个字段）
static func plan_of(fx: Dictionary) -> Dictionary:
	return {"kinds": int(fx["kinds"]), "shield": int(fx["shield"]), "p1": int(fx["p1"]), "soup": int(fx["soup"])}


## 版本戳：本键 + MOD-36 的戳
static func stamp(p: P07GardenerSeedPractice, cfg: Mod76Config) -> String:
	return "%s|%s" % [cfg.why_off(Mod76Keys.MIX), Mod36Soup.stamp(p, cfg.c36)]


## 开战前预览（什么都不变）：真实百草囊（带汤 = 扣料后那一份，经 MOD-36 预览）→ 三块效果
static func look(p: P07GardenerSeedPractice, cfg: Mod76Config, soup: Array = []) -> Dictionary:
	var bag := p.pouch()
	var why := R.X_OK
	if soup.size() == 2:
		var lk := Mod36Soup.look(p, cfg.c36, int(soup[0]), int(soup[1]))
		why = String(lk["why"])
		if why == R.X_OK:
			bag = lk["after"]
	var fx := effects(int(bag["kinds"]), p.held(), soup.size() == 2 and why == R.X_OK, cfg)
	return {"why": why, "effects": fx, "plan": plan_of(fx), "stamp": stamp(p, cfg), "soup": soup.duplicate()}


## 场景版（不走演练，原战斗的场景行）：plan 按开关只改 p1，交原 play_plan
static func play_scene(scene: String, cfg: Mod76Config, tune: Dictionary = {}) -> Dictionary:
	var row := F.row_of(scene).duplicate()
	for k in tune:
		row[k] = tune[k]
	var fx := effects(int(row.get("kinds", 0)), row.get("held", []), bool(row.get("soup", false)), cfg)
	var out := F.play_plan(plan_of(fx), row)
	out["scene"] = scene
	out["effects"] = fx
	return out


## 开战。[param opts] 同 [method Mod36Soup.fight]（soup [a, b]、row、id、look）。返回它的形状 + effects
static func fight(p: P07GardenerSeedPractice, cfg: Mod76Config, rec: Dictionary, opts: Dictionary = {}) -> Dictionary:
	var id := String(opts.get("id", ""))
	var done: Dictionary = rec["confirms"]
	if id != "" and done.has(id):
		var first: Dictionary = (done[id] as Dictionary).duplicate(true)
		first["replay"] = true
		return first
	var lk: Dictionary = opts.get("look", {})
	if not lk.is_empty() and String(lk.get("stamp", "")) != stamp(p, cfg):
		var r := Mod36Soup._no(X_STALE)
		r["fresh"] = look(p, cfg, opts.get("soup", []))
		return r
	var o := opts.duplicate(true)
	o.erase("look")
	o.erase("id")
	var res: Dictionary
	if cfg.on(Mod76Keys.MIX) or not p.holds(Mod76Keys.CARD):
		res = Mod36Soup.fight(p, cfg.c36, rec, o)
	else:
		res = _fight_mix_off(p, cfg, rec, o)
	if String(res["why"]) != R.X_OK:
		return res
	var pl: Dictionary = res["plan"]
	res["effects"] = effects(int(pl["kinds"]), p.held(), int(pl["soup"]) > 0, cfg)
	if id != "":
		var keep := res.duplicate(true)
		keep.erase("out")
		done[id] = keep
	return res


## 本键关：原 fight 同一顺序（soup_why → 关事件 → 扣料 → 用牌 → 百草囊 → 开场 → 战斗 → 记一场），只 plan.p1 = 0
static func _fight_mix_off(p: P07GardenerSeedPractice, cfg: Mod76Config, rec: Dictionary, o: Dictionary) -> Dictionary:
	var soup: Array = o.get("soup", [])
	var row: Dictionary = o.get("row", {})
	if not soup.is_empty() and not cfg.c36.on(Mod36Keys.SOUP):
		return Mod36Soup._no(Mod36Soup.X_SOUP_OFF)
	if not soup.is_empty():
		var why := R.soup_why(p.record, p.held(), int(soup[0]), int(soup[1]))
		if why != R.X_OK:
			return Mod36Soup._no(why)
	p._close_event()
	var kept: Array = []
	var gone: Array = []
	if not soup.is_empty():
		var key := str(p.chapter())
		var had: Variant = Mod36Soup._kept_now(p)
		kept = P._soup_into(p.record, int(soup[0]), int(soup[1]), p.held())
		if not p.holds("06P2"):
			kept = []
		if not cfg.c36.on(Mod36Keys.SEED):
			gone = Mod36Soup._put_back(p.record, key, had)
			kept = []
			for g in gone:
				(rec["dropped"] as Array).append({"ch": int(key), "id": g, "by": "soup", "uid": 0})
		p._use("06S1", {"uids": soup.duplicate()})
	var bag := p.pouch()
	var fx := effects(int(bag["kinds"]), p.held(), not soup.is_empty(), cfg)
	var plan := plan_of(fx)
	var out := F.play_plan(plan, row)
	var n := (p.record["fights"] as Array).size() + 1
	(p.record["fights"] as Array).append({"n": n, "ch": p.chapter(), "kinds": plan["kinds"], "shield": plan["shield"],
		"p1": plan["p1"], "soup": plan["soup"], "hp": int(out["my_hp"]), "max": int(out["my_max"]),
		"mix": int((out["mix"] as Dictionary).get("got", 0)), "souped": int((out["soup"] as Dictionary).get("got", 0)),
		"kept": kept})
	p.acts.append(["fight", soup.duplicate(), row.duplicate(true)])
	p._log({"act": "fight", "n": n, "kinds": plan["kinds"], "shield": plan["shield"], "p1": plan["p1"],
		"soup": soup.duplicate(), "kept": kept, "hp": int(out["my_hp"]), "max": int(out["my_max"]), "mod76": "p1_off"})
	var res := {"why": R.X_OK, "plan": plan, "out": out, "kept": kept, "dropped": gone, "replay": false, "fresh": {}}
	res["brief"] = Mod36Soup.brief(res)
	return res


## 一场的治疗来源：{full_skip（满血时的治疗未触发加成）, first (第一笔实回 {t, amount, by}), mix (加成实回), soup (汤实回),
## item (物品实回合计), after (加成之后的其它治疗笔数), max, end}
static func heals(out: Dictionary) -> Dictionary:
	var hs: Array = out["heals"]
	var first := {}
	for h in hs:
		if String(h["by"]) != "mix":
			first = (h as Dictionary).duplicate()
			break
	var mx: Dictionary = out["mix"]
	var after := 0
	if not mx.is_empty():
		for h in hs:
			if int(h["t"]) > int(mx["t"]) and String(h["by"]) != "mix":
				after += 1
	return {"first": first, "mix": F.healed(out, "mix"), "soup": F.healed(out, "soup"), "item": F.healed(out, "item"),
		"mix_want": int(mx.get("want", 0)), "after": after, "max": int(out["my_max"]), "end": int(out["my_hp"])}
