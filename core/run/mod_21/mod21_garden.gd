## MOD-21 A1：06P3 移种、06P4 尝鲜、06S3 借地、06S4 接枝分开停用。入囊、经验、借地、接枝全是原规则
## （[P07GardenerSeed] 经原演练的 search / buy / eat / cook / soil / graft / fight / end_chapter）。
##
## 06P3 / 06P4 关着：这一步把牌从持牌表里临时拿出、走完原样放回（顺序、槽位不变，不写进存档），原规则按「没持」算：
## 普通点件不入囊、没有亲采身份；生吃不发新经验，旧经验与尝鲜历史不删、不补。06P3 的前两种记录是原演练照记的事实，不归开关。
## 06S3 / 06S4 关着：预览与提交都在调原服务前拒绝（回 disabled / absent），不耗实物、不动事件、不写用牌、不换旧目标；
## 已成交的当章目标照原规则继续入囊，到原失效点（换章 / 被同项新目标替换）为止，关着时没有新目标所以不能续期。
## 无牌、同种、旧回调（事件已用 / 已关）、换章都由原服务回原因。原演练读自己的持牌表、没有开关入口（阻断调用点 [constant BLOCKED]）。
class_name Mod21Garden
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")

const BLOCKED := [
	{"at": "P07GardenerSeedPractice.held() read by pouch / eat (R.taste) / fight / soil_look / graft_look (core/run/faith/p07_gardener_seed_practice.gd)", "need": "held filter: practice.off_cards (Array[String]) read by held(); soil / graft take an enabled gate before the event"},
]


## 关着的被动牌临时拿出持牌表，调 [param f]，再原样放回
static func _with(p: P07GardenerSeedPractice, cfg: Mod21Config, f: Callable) -> Variant:
	var off := cfg.off_cards()
	if off.is_empty():
		return f.call()
	var keep := p.picks
	p.picks = keep.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	var out: Variant = f.call()
	p.picks = keep
	return out


#region reading
## 按开关的持牌（被动牌关着就不在）
static func held(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Array:
	return cfg.filter(p.held())


static func pouch(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	return R.pouch(p.record, held(p, cfg))


static func shield(p: P07GardenerSeedPractice, cfg: Mod21Config) -> int:
	return int(pouch(p, cfg)["shield"])


## 一件为什么入囊（原因 natural / p3 / s2 / s3 / s4；"" = 不入囊）
static func reason_of(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> String:
	return R.reason_of(pouch(p, cfg), uid)


## 一件的亲采依据（原规则 own_pick；06P3 关着按没持）
static func own_pick(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> bool:
	var q := p.piece(uid)
	return not q.is_empty() and R.own_pick(p.record, held(p, cfg), q, p.chapter())


## 现在生吃 [param uid] 会得的经验（在副本上跑原规则 taste，不动记录）
static func taste_look(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> int:
	var q := p.piece(uid)
	if q.is_empty() or not bool(q["held"]) or not R.is_edible(String(q["id"])):
		return 0
	var counted := R.counts(pouch(p, cfg), uid)
	var copy := p.record.duplicate(true)
	return R.taste(copy, held(p, cfg), R.piece(copy, uid), counted)


## 各项对这一份演练：{key: {enabled, reason}}
static func eligibility(p: P07GardenerSeedPractice, cfg: Mod21Config) -> Dictionary:
	var out := {}
	for key in Mod21Keys.ORDER:
		out[String(key)] = cfg.allowed(p, key)
	return out
#endregion


#region acts (all through the original)
static func search(p: P07GardenerSeedPractice, cfg: Mod21Config, key: String) -> String:
	return String(_with(p, cfg, func() -> String: return p.search(key)))


static func buy(p: P07GardenerSeedPractice, cfg: Mod21Config, key: String, ids: Array) -> String:
	return String(_with(p, cfg, func() -> String: return p.buy(key, ids)))


static func go(p: P07GardenerSeedPractice, cfg: Mod21Config, key: String) -> String:
	return String(_with(p, cfg, func() -> String: return p.go(key)))


## 生吃：{why, xp, counted}
static func eat(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> Dictionary:
	var xp0 := int(p.record.get("xp", 0))
	var counted := R.counts(pouch(p, cfg), uid)
	var why := String(_with(p, cfg, func() -> String: return p.eat(uid)))
	return {"why": why, "xp": int(p.record.get("xp", 0)) - xp0, "counted": counted and why == R.X_OK}


static func cook(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> String:
	return String(_with(p, cfg, func() -> String: return p.cook(uid)))


static func sell(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> String:
	return String(_with(p, cfg, func() -> String: return p.sell(uid)))


static func fight(p: P07GardenerSeedPractice, cfg: Mod21Config, opts: Dictionary = {}) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.fight(opts))


static func end_chapter(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int = 0) -> String:
	return String(_with(p, cfg, func() -> String: return p.end_chapter(uid)))


static func hand_on_look(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.hand_on_look(uid))


static func soup_look(p: P07GardenerSeedPractice, cfg: Mod21Config, a: int, b: int) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.soup_look(a, b))
#endregion


#region 06S3 / 06S4
## 关着时的空预览（同原预览的形状，什么都不变）
static func _refused(p: P07GardenerSeedPractice, cfg: Mod21Config, why: String) -> Dictionary:
	var now := pouch(p, cfg)
	return {"why": why, "before": now, "after": now, "diff": R.diff(now, now), "lapse": 0, "off": true}


## 关着（或服务不在）的原因；"" = 开着，交原服务
static func _gate(cfg: Mod21Config, key: StringName) -> String:
	return "" if cfg.on(key) else String(cfg.reasons.get(key, "disabled"))


static func soil_look(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> Dictionary:
	var off := _gate(cfg, Mod21Keys.SOIL)
	if off != "":
		return _refused(p, cfg, off)
	return _with(p, cfg, func() -> Dictionary: return p.soil_look(uid))


## 借地：提交时再读一次开关（预览后关掉 = 拒绝，不动任何东西）
static func soil(p: P07GardenerSeedPractice, cfg: Mod21Config, uid: int) -> String:
	var off := _gate(cfg, Mod21Keys.SOIL)
	if off != "":
		return off
	return String(_with(p, cfg, func() -> String: return p.soil(uid)))


static func graft_look(p: P07GardenerSeedPractice, cfg: Mod21Config, give: int, uid: int) -> Dictionary:
	var off := _gate(cfg, Mod21Keys.GRAFT)
	if off != "":
		return _refused(p, cfg, off)
	return _with(p, cfg, func() -> Dictionary: return p.graft_look(give, uid))


static func graft(p: P07GardenerSeedPractice, cfg: Mod21Config, give: int, uid: int) -> String:
	var off := _gate(cfg, Mod21Keys.GRAFT)
	if off != "":
		return off
	return String(_with(p, cfg, func() -> String: return p.graft(give, uid)))
#endregion
