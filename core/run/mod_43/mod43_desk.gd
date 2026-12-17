## MOD-43：鉴宝与换装只维护一份装备状态。MOD-22 的预查、鉴定待选（Mod22AppraiserGate）与 MOD-40 的看板、开战
## （Mod40Gear）都作用在同一个 [P07AppraiserCheckPractice] 上，不拼两份存档。
##
## 状态 st = {save 存档号, p 演练（就地改）, rec {fights} 已锁定的开战, scene 下一场次}。
## 看板只读：不改动作数。意图（预查、鉴定、收尾、另看、穿、脱）带戳：有效键 @ 存档 @ 章节 @ 布局 @ 在身实例 @ 动作数，
## 任一变了拒 [constant X_STALE]，附新看板，什么都不写；动作数相同的两个不同布局也分得开。
## 关预查：新查与会写动作的回看都拒（MOD-22），原件记录照读；关鉴定：已揭晓的原槽仍可收尾一次；待选限制照原。
## 开战号 = 存档 : 本趟种子 : 场次，第一次按当时有效键打完锁定，同号重放不重算；下一场读新配置。
class_name Mod43Desk
extends RefCounted

const X_STALE := "mod43:stale"
const X_KIND := "mod43:kind"

const KINDS: Array[String] = ["check", "appraise", "appraise_take", "appraise_other", "appraise_end", "wear", "unwear"]

const BLOCKED := [
	{"at": "Mod40Gear.wear stamps only the act count; Mod22AppraiserGate.submit stamps act count + chapter",
		"need": "the equipment page sends Mod43Desk.intent / submit (save, chapter, layout, pieces on, keys, acts) for both"},
]


static func fresh(save: String, cards: Array, opts: Dictionary = {}) -> Dictionary:
	return {"save": save, "p": P07AppraiserCheckPractice.open(cards, opts), "rec": Mod40Gear.fresh_rec(), "scene": 1}


static func on_uids(p: P07AppraiserCheckPractice) -> Array:
	var out: Array = []
	for piece in p.pieces:
		if bool(piece["on"]):
			out.append(int(piece["uid"]))
	out.sort()
	return out


static func stamp(st: Dictionary, cfg: Mod43Config) -> String:
	var p: P07AppraiserCheckPractice = st["p"]
	var ons: Array[String] = []
	for u in on_uids(p):
		ons.append(str(u))
	return "%s@%s@%d@%s@%s@%d" % [",".join(cfg.off_keys()), String(st["save"]), p.chapter(), p.layout(), ",".join(ons), p.acts.size()]


## 看板（只读）：MOD-40 的看板 + 预查次数、鉴定状态、各键停用原因、本层戳
static func look(st: Dictionary, cfg: Mod43Config) -> Dictionary:
	var p: P07AppraiserCheckPractice = st["p"]
	var l := Mod40Gear.look(p, cfg.gear)
	l["stamp"] = stamp(st, cfg)
	l["checks"] = (p.record["checks"] as Array).size()
	l["appraise"] = p.appraise_state()
	var why := {}
	for k in Mod43Keys.ORDER:
		if not cfg.on(k):
			why[k] = cfg.why(k)
	l["keys_off"] = why
	return l


## 预查的回看（只读，原 check_look 经 MOD-22）
static func check_look(st: Dictionary, cfg: Mod43Config, uid: int, slots: Array) -> Dictionary:
	if not cfg.have22:
		return {"why": Mod43Keys.WHY_ABSENT}
	var G: Variant = Mod43Keys.m22_gate()
	return G.check_look(st["p"], cfg.res22, uid, slots)


static func intent(st: Dictionary, cfg: Mod43Config, kind: String, args: Array = []) -> Dictionary:
	return {"kind": kind, "args": args.duplicate(true), "stamp": stamp(st, cfg)}


## 提交一个意图：{why, fresh}。why = "" 成功
static func submit(st: Dictionary, cfg: Mod43Config, it: Dictionary) -> Dictionary:
	if not cfg.have22:
		return {"why": Mod43Keys.WHY_ABSENT, "fresh": {}}
	var kind := String(it.get("kind", ""))
	if not KINDS.has(kind):
		return {"why": X_KIND, "fresh": {}}
	if String(it.get("stamp", "")) != stamp(st, cfg):
		return {"why": X_STALE, "fresh": look(st, cfg)}
	var p: P07AppraiserCheckPractice = st["p"]
	var G: Variant = Mod43Keys.m22_gate()
	var a: Array = it.get("args", [])
	var why := ""
	match kind:
		"check":
			why = G.check(p, cfg.res22, int(a[0]), a[1])
		"appraise":
			why = G.appraise(p, cfg.res22, int(a[0]), int(a[1]))
		"appraise_take":
			why = G.appraise_take(p, cfg.res22, int(a[0]))
		"appraise_other":
			why = G.appraise_other(p, cfg.res22, int(a[0]), int(a[1]))
		"appraise_end":
			why = G.appraise_end(p, cfg.res22)
		"wear":
			why = p.equip(int(a[0]))
		"unwear":
			why = p.unequip(int(a[0]))
	return {"why": why, "fresh": {}}


## 看完就交（测试与工具用）
static func act(st: Dictionary, cfg: Mod43Config, kind: String, args: Array = []) -> String:
	return String(submit(st, cfg, intent(st, cfg, kind, args))["why"])


static func fight_id(st: Dictionary, scene: int) -> String:
	return "%s:%d:%d" % [String(st["save"]), (st["p"] as P07AppraiserCheckPractice).trip_seed(), scene]


## 开第 [param scene] 场（0 = 下一场）。同号只回锁定结果；返回加 inst（有效入选的实例号）与 checks（预查次数）
static func fight(st: Dictionary, cfg: Mod43Config, scene: int = 0) -> Dictionary:
	var n := scene if scene > 0 else int(st["scene"])
	var p: P07AppraiserCheckPractice = st["p"]
	var id := fight_id(st, n)
	var fresh_one := not (st["rec"]["fights"] as Dictionary).has(id)
	var res := Mod40Gear.fight(p, cfg.gear, st["rec"], id)
	if fresh_one:
		var inst := {}
		var uids: Dictionary = p.built()["uids"]
		for u in uids:
			inst[int(u)] = int(uids[u])
		var p1: Array = []
		for u in res["p1_rows"]:
			p1.append(int(inst.get(int(u), -1)))
		var p3: Array = []
		for u in res["p3_rows"]:
			p3.append(int(inst.get(int(u), -1)))
		res["p1_inst"] = p1
		res["p3_inst"] = p3
		res["checks"] = (p.record["checks"] as Array).size()
		res["scene"] = n
		st["rec"]["fights"][id] = res.duplicate(true)
		if n >= int(st["scene"]):
			st["scene"] = n + 1
	return res
