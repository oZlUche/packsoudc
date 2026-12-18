## MOD-70：花匠持牌查询与事件提交分开。MOD-21 的 [method Mod21Garden._with] 在调原演练时把关着的被动牌（06P3 / 06P4）
## 临时从真实持牌槽 picks 里拿掉、走完再放回；本层不再碰真实槽位：
## - [method view]（只读）：完整持牌、按开关的有效持牌、五个槽位原样、四项资格；入囊、尝鲜、开战盾都只读这份有效持牌
##   （读法同 Mod21Garden.pouch / taste_look，用原规则 R.pouch / R.taste 在副本上算）；
## - 动作：在隔离副本上走原演练（副本的持牌 = 有效持牌，记录与动作表是深拷贝），原演练答 ok 才把副本的记录与动作表
##   整体交回；真实 picks 自始至终不动，过程中任何读存档的回调都看到完整真实槽位（[param opts] probe 可验证）；
## - 06S3 借地 / 06S4 接枝：预览给凭据（事件戳 = 交易号 / 收获号：种类@章@地点@本笔件号），提交时再查开关、再核事件戳，
##   都对上才交原服务；同一请求号成功后只结一次，重发回首次回执；写失败零改动、同号可重试。
## 开关、原因、牌号都沿用 MOD-21（Mod21Keys / Mod21Config），本层不新建键；MOD-45 的熬汤修复范围不动。
class_name Mod70Garden
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const G := preload("res://core/run/mod_21/mod21_garden.gd")

const X_STALE := "mod70:stale"           # 凭据对应的交易 / 收获已不是当前事件
const X_TICKET := "mod70:ticket"         # 凭据与提交的参数对不上（或不是这一项的凭据）
const X_NO_REQ := "mod70:no_req"         # 没给请求号
const X_WRITE := "mod70:write_failed"    # 写入失败：零改动

const BLOCKED := [
	{"at": "P07GardenerSeedPractice.held() reads picks directly (core/run/faith/p07_gardener_seed_practice.gd)",
		"need": "held(view) or an effective-card argument on pouch / eat / fight / soil_look / graft_look; until then Mod70Garden runs the act on an isolated copy and hands back record + acts only"},
	{"at": "P07GardenerSeedPractice.undone() / replay(acts) replays with the real picks",
		"need": "replay under the same effective cards (or log them per act); not changed here"},
]


static func new_state() -> Dictionary:
	return {"done": {}}


#region read-only view
## {cards (完整持牌，牌号序同原演练), effective (按开关), off (被拿掉的被动牌), slots (五个槽位原样), allowed {key: {enabled, reason}}}
static func view(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	var cards := p.held()
	var eff := cfg.filter(cards)
	var off: Array = cards.filter(func(c: Variant) -> bool: return not eff.has(c))
	return {"cards": Array(cards), "effective": eff, "off": off, "slots": p.picks.duplicate(true),
		"allowed": G.eligibility(p, cfg)}


static func pouch(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	return G.pouch(p, cfg)


static func shield(p: P07GardenerSeedPractice, cfg: Mod21Config) -> int:
	return G.shield(p, cfg)


static func reason_of(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> String:
	return G.reason_of(p, cfg, uid)


static func own_pick(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> bool:
	return G.own_pick(p, cfg, uid)


static func taste_look(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> int:
	return G.taste_look(p, cfg, uid)


## 当前事件的戳（交易号 / 收获号）；没有这一种事件 = ""
static func stamp_of(p: P07GardenerSeedPractice, kind: String) -> String:
	var e := p.event()
	if String(e.get("kind", "")) != kind:
		return ""
	return "%s@%d@%s@%s" % [kind, p.chapter(), String(e.get("at", "")), str(e.get("uids", []))]
#endregion


#region isolated copy
## 副本：持牌 = 有效持牌（按原槽位过滤），记录与动作表深拷贝；真实对象不动
static func _shadow(p: P07GardenerSeedPractice, cfg: Mod21Config) -> P07GardenerSeedPractice:
	var off := cfg.off_cards()
	var sh := P07GardenerSeedPractice.new()
	sh.faithless = p.faithless
	sh.picks = p.picks.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	sh.record = p.record.duplicate(true)
	sh.acts = p.acts.duplicate(true)
	return sh


## 在副本上跑 [param f]（收副本，回原演练的结果）；[param ok] 判结果是否成功。成功才把记录与动作表交回。
## [param opts]：probe（Callable(p)，交回前调用，看真实对象）、fail（模拟写失败：不交回，回 X_WRITE）
static func _act(p: P07GardenerSeedPractice, cfg: Mod21Config, f: Callable, ok: Callable, opts: Dictionary) -> Dictionary:
	var sh := _shadow(p, cfg)
	var out: Variant = f.call(sh)
	var probe: Variant = opts.get("probe", null)
	if probe is Callable:
		(probe as Callable).call(p)
	if not bool(ok.call(out)):
		return {"why": "", "out": out, "wrote": false}
	if bool(opts.get("fail", false)):
		return {"why": X_WRITE, "out": out, "wrote": false}
	p.record = sh.record
	p.acts = sh.acts
	return {"why": "", "out": out, "wrote": true}


static func _ok_str(out: Variant) -> bool:
	return String(out) == R.X_OK


static func _ok_dict(out: Variant) -> bool:
	return out is Dictionary and String((out as Dictionary).get("why", "")) == R.X_OK


static func _str(r: Dictionary) -> String:
	return String(r["why"]) if String(r["why"]) != "" else String(r["out"])
#endregion


#region acts (original practice on the isolated copy)
static func search(p: P07GardenerSeedPractice, cfg: Mod21Config, key: String, opts: Dictionary = {}) -> String:
	return _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.search(key), _ok_str, opts))


static func buy(p: P07GardenerSeedPractice, cfg: Mod21Config, key: String, ids: Array, opts: Dictionary = {}) -> String:
	return _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.buy(key, ids), _ok_str, opts))


static func go(p: P07GardenerSeedPractice, cfg: Mod21Config, key: String, opts: Dictionary = {}) -> String:
	return _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.go(key), _ok_str, opts))


## 生吃：{why, xp, counted}（counted 按有效持牌下的入囊）
static func eat(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int, opts: Dictionary = {}) -> Dictionary:
	var xp0 := int(p.record.get("xp", 0))
	var counted := R.counts(pouch(p, cfg), uid)
	var why := _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.eat(uid), _ok_str, opts))
	return {"why": why, "xp": int(p.record.get("xp", 0)) - xp0, "counted": counted and why == R.X_OK}


static func cook(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int, opts: Dictionary = {}) -> String:
	return _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.cook(uid), _ok_str, opts))


static func sell(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int, opts: Dictionary = {}) -> String:
	return _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.sell(uid), _ok_str, opts))


## 开战：盾按有效持牌；{why, plan, out}
static func fight(p: P07GardenerSeedPractice, cfg: Mod21Config, o: Dictionary = {}, opts: Dictionary = {}) -> Dictionary:
	var r := _act(p, cfg, func(sh: P07GardenerSeedPractice) -> Dictionary: return sh.fight(o), _ok_dict, opts)
	var out: Dictionary = r["out"]
	if String(r["why"]) != "":
		return {"why": String(r["why"]), "plan": {}, "out": {}}
	return out


static func end_chapter(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int = 0, opts: Dictionary = {}) -> String:
	return _str(_act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.end_chapter(uid), _ok_str, opts))


static func hand_on_look(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> Dictionary:
	return _shadow(p, cfg).hand_on_look(uid)


static func soup_look(p: P07GardenerSeedPractice, cfg: Mod21Config, a: int, b: int) -> Dictionary:
	return _shadow(p, cfg).soup_look(a, b)
#endregion


#region 06S3 / 06S4: preview gives a ticket, submit rechecks gate + stamp, once per request
static func _gate(cfg: Mod21Config, key: StringName) -> String:
	return "" if cfg.on(key) else String(cfg.reasons.get(key, "disabled"))


static func _refused(p: P07GardenerSeedPractice, cfg: Mod21Config, why: String) -> Dictionary:
	var now := pouch(p, cfg)
	return {"why": why, "before": now, "after": now, "diff": R.diff(now, now), "lapse": 0, "off": true, "ticket": {}}


## 借地预览：原预览 + ticket {kind soil, stamp 交易号, uid}
static func soil_look(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> Dictionary:
	var off := _gate(cfg, Mod21Keys.SOIL)
	if off != "":
		return _refused(p, cfg, off)
	var look := _shadow(p, cfg).soil_look(uid)
	look["ticket"] = {"kind": "soil", "stamp": stamp_of(p, "deal"), "uid": uid} if String(look["why"]) == R.X_OK else {}
	return look


static func graft_look(p: P07GardenerSeedPractice, cfg: Mod21Config, give: int, uid: int) -> Dictionary:
	var off := _gate(cfg, Mod21Keys.GRAFT)
	if off != "":
		return _refused(p, cfg, off)
	var look := _shadow(p, cfg).graft_look(give, uid)
	look["ticket"] = {"kind": "graft", "stamp": stamp_of(p, "harvest"), "give": give, "uid": uid} if String(look["why"]) == R.X_OK else {}
	return look


## 借地提交：{why, req, stamp, uid, from, to, replay}
static func soil(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, req: String, ticket: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _submit(p, cfg, st, req, ticket, Mod21Keys.SOIL, "soil", "deal", opts)


static func graft(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, req: String, ticket: Dictionary, opts: Dictionary = {}) -> Dictionary:
	return _submit(p, cfg, st, req, ticket, Mod21Keys.GRAFT, "graft", "harvest", opts)


static func _submit(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, req: String, ticket: Dictionary,
		key: StringName, kind: String, ev: String, opts: Dictionary) -> Dictionary:
	if req == "":
		return {"why": X_NO_REQ, "req": req, "replay": false}
	var done: Dictionary = st["done"]
	if done.has(req):
		var first: Dictionary = (done[req] as Dictionary).duplicate(true)
		first["replay"] = true
		return first
	var off := _gate(cfg, key)
	if off != "":
		return {"why": off, "req": req, "replay": false}
	if String(ticket.get("kind", "")) != kind:
		return {"why": X_TICKET, "req": req, "replay": false}
	var stamp := String(ticket.get("stamp", ""))
	if stamp == "" or stamp != stamp_of(p, ev):
		return {"why": X_STALE, "req": req, "replay": false}
	var uid := int(ticket.get("uid", 0))
	var give := int(ticket.get("give", 0))
	var from := shield(p, cfg)
	var r: Dictionary
	if kind == "soil":
		r = _act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.soil(uid), _ok_str, opts)
	else:
		r = _act(p, cfg, func(sh: P07GardenerSeedPractice) -> String: return sh.graft(give, uid), _ok_str, opts)
	var why := _str(r)
	var receipt := {"why": why, "req": req, "kind": kind, "stamp": stamp, "uid": uid, "give": give, "from": from,
		"to": shield(p, cfg), "replay": false}
	if bool(r["wrote"]):
		done[req] = receipt.duplicate(true)
	return receipt
#endregion


## 对照用：{held 完整, effective, slots, xp, gold, uses, shield}
static func facts(p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary) -> Dictionary:
	var uses: Array = []
	for u in p.record["uses"]:
		uses.append(String(u["card"]))
	var v := view(p, cfg)
	return {"held": v["cards"], "effective": v["effective"], "slots": v["slots"], "xp": int(p.record["xp"]),
		"gold": p.gold(), "uses": uses, "shield": shield(p, cfg), "done": (st["done"] as Dictionary).keys()}
