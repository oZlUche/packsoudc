## MOD-71：改星的持牌、当次有效资格、已揭晓的待选权益分开。MOD-24 的 [method Mod24Star._with] 在调原演练时把关着的牌
## 临时从真实持牌槽 picks 里拿掉、走完再放回；本层不再碰真实槽位：
## - [method view] / [method rights] / [method query]（只读）：完整持牌、有效持牌、真实余次；已揭晓待选（双选 / 单结果反悔）
##   的种类、原候选顺序与可结清的动作（已得权益，不看开关）；某目标的开关闸门 + 原预览（在有效持牌的替身上算）；
## - 动作：替身对象 = 同一份世界与记录、持牌换成有效持牌，原演练在替身上走，写入直接落到真实世界与记录；真实 picks 自始至终
##   不动，过程中读存档的回调看到完整槽位与真实余次（[param opts] probe）；换章时原演练重建世界，替身的新世界交回；
## - 确认与预览共用 [method query] 的闸门：闸门拒 = 不调原服务（不扣、不揭晓、不写记录、不动抽取流）；闸门过 = 原服务自己再核；
## - 结清（choose / adopt / keep）只看已揭晓的待选，不看发起与卡牌开关；同一请求号只结一次，重发回首次回执。
## 开关、原因、牌号沿用 MOD-24（Mod24Keys / Mod24Config），不新建键；不做 MOD-67 路线报价，不套 #1921 新观星设计。
class_name Mod71Star
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const R := preload("res://core/run/faith/p07_star_reroll.gd")
const G24 := preload("res://core/run/mod_24/mod24_star.gd")

const X_NO_REQ := "mod71:no_req"

const BLOCKED := [
	{"at": "P07StarRerollPractice.holds() reads picks directly in preview / confirm / step_to / _apply / _arrive (core/run/faith/p07_star_reroll_practice.gd)",
		"need": "an effective-card argument (or held filter); until then Mod71Star runs the act on a stand-in sharing world + record with the effective cards only"},
]


static func new_state() -> Dictionary:
	return {"done": {}}


#region read-only
## 替身：同一份世界与记录（引用），持牌换成有效持牌
static func _stand_in(p: P07StarRerollPractice, cfg: Mod24Config) -> P07StarRerollPractice:
	var off := cfg.off_cards()
	var sh := P07StarRerollPractice.new()
	sh.map_key = p.map_key
	sh.seed_base = p.seed_base
	sh.world = p.world
	sh.record = p.record
	sh.faithless = p.faithless
	sh.picking = p.picking
	sh.no_enemies = p.no_enemies
	sh.picks = p.picks.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	return sh


## {cards 完整, effective, off, slots 原样, left 真实余次, allowed {key: {enabled, reason}}, pending 已揭晓待选}
static func view(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	var cards := p.held()
	var eff := cfg.filter(cards)
	var allowed := {}
	for key in Mod24Keys.ORDER:
		allowed[String(key)] = cfg.allowed(p, key)
	return {"cards": Array(cards), "effective": eff, "off": Array(cards).filter(func(c: Variant) -> bool: return not eff.has(c)),
		"slots": p.picks.duplicate(true), "left": p.left(), "allowed": allowed, "pending": rights(p)}


## 已揭晓的待选权益（不看开关）：{kind two / single / "", node, from, types（原候选顺序）, acts（可结清的动作）}
static func rights(p: P07StarRerollPractice) -> Dictionary:
	var w := p.pending()
	if w.is_empty():
		return {"kind": "", "node": -1, "from": "", "types": [], "acts": []}
	var two := bool(w.get("two", false))
	return {"kind": "two" if two else "single", "node": int(w["node"]), "from": String(w["from"]),
		"types": (w["types"] as Array).duplicate(), "acts": ["choose"] if two else ["adopt", "keep"]}


## 某目标：{gate（开关挡下的原因，"" = 过）, why（gate 或原预览原因）, preview（原预览，闸门拒时空）, wait（确认后会不会进待选）}
static func query(p: P07StarRerollPractice, cfg: Mod24Config, id: int, opts: Dictionary = {}) -> Dictionary:
	var gate := G24.gate(cfg, opts)
	if gate != "":
		return {"gate": gate, "why": gate, "preview": {}, "wait": false, "left": p.left(), "pending": rights(p)}
	var sh := _stand_in(p, cfg)
	var pv := sh.preview(id, opts)
	return {"gate": "", "why": String(pv["why"]), "preview": pv, "wait": bool(opts.get("two", false)) or sh.holds(P.S_REGRET),
		"left": p.left(), "pending": rights(p)}


static func skill_why(p: P07StarRerollPractice, cfg: Mod24Config) -> String:
	var gate := G24.gate(cfg, {})
	return gate if gate != "" else _stand_in(p, cfg).skill_why()


## 抵达数（同 Mod24Star.reads，在替身上读）
static func reads(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	var sh := _stand_in(p, cfg)
	return {"hit": sh.hit_bonus(), "shield_first": sh.shield_now(true), "shield_later": sh.shield_now(false),
		"markers": sh.markers().size(), "exp": sh.exp_of(sh.chapter())}
#endregion


#region acts
static func _run(p: P07StarRerollPractice, cfg: Mod24Config, f: Callable, opts: Dictionary) -> Dictionary:
	var sh := _stand_in(p, cfg)
	var out: Dictionary = f.call(sh)
	p.world = sh.world
	p.record = sh.record
	var probe: Variant = opts.get("probe", null)
	if probe is Callable:
		(probe as Callable).call(p)
	return out


static func _once(st: Dictionary, req: String, f: Callable) -> Dictionary:
	if req == "":
		return {"why": X_NO_REQ, "req": req}
	var done: Dictionary = st["done"]
	if done.has(req):
		var first: Dictionary = (done[req] as Dictionary).duplicate(true)
		first["replay"] = true
		return first
	var out: Dictionary = f.call()
	out["req"] = req
	out["replay"] = false
	if String(out.get("why", "")) == R.W_OK:
		done[req] = out.duplicate(true)
	return out


## 确认：闸门同 query；过闸交原服务（原服务再核）。同号成交后只结一次
static func confirm(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, id: int, opts: Dictionary = {}) -> Dictionary:
	return _once(st, req, func() -> Dictionary:
		var gate := G24.gate(cfg, opts)
		if gate != "":
			return {"why": gate, "id": id, "types": [], "applied": false, "off": true}
		return _plain(_run(p, cfg, func(sh: P07StarRerollPractice) -> Dictionary: return sh.confirm(id, opts), opts)))


## 双选结清（已得权益，不看开关）
static func choose(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, i: int, opts: Dictionary = {}) -> Dictionary:
	return _once(st, req, func() -> Dictionary:
		return _run(p, cfg, func(sh: P07StarRerollPractice) -> Dictionary: return sh.choose(i), opts))


static func adopt(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, opts: Dictionary = {}) -> Dictionary:
	return _once(st, req, func() -> Dictionary:
		return _run(p, cfg, func(sh: P07StarRerollPractice) -> Dictionary: return sh.adopt(), opts))


static func keep(p: P07StarRerollPractice, cfg: Mod24Config, st: Dictionary, req: String, opts: Dictionary = {}) -> Dictionary:
	return _once(st, req, func() -> Dictionary:
		return _run(p, cfg, func(sh: P07StarRerollPractice) -> Dictionary: return sh.keep(), opts))


static func step_to(p: P07StarRerollPractice, cfg: Mod24Config, id: int, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, func(sh: P07StarRerollPractice) -> Dictionary: return sh.step_to(id), opts)


static func next_chapter(p: P07StarRerollPractice, cfg: Mod24Config, opts: Dictionary = {}) -> Dictionary:
	return _run(p, cfg, func(sh: P07StarRerollPractice) -> Dictionary: return sh.next_chapter(), opts)


## types 是 Array[StringName]：存进请求簿前换成字符串
static func _plain(out: Dictionary) -> Dictionary:
	var o := out.duplicate()
	var names: Array = []
	for t in out.get("types", []):
		names.append(String(t))
	o["types"] = names
	return o
#endregion
