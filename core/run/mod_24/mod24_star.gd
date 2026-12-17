## MOD-24：改星（A1）与抵达（A2）分开停用。抽取、建点、行走、抵达全是原演练与原规则（[P07StarRerollPractice] 的
## preview / confirm / choose / adopt / keep / step_to / next_chapter）。
##
## A1：发起新改星关着 → preview / confirm 在调原服务前拒绝（disabled），不扣次数、不推进抽取流。04S1 / 04S2 / 04S4 关着
## → 请求了它（two / far / avoid）就拒绝，不静默改成另一种抽法；没请求它照常（04S2 关着时可选目标只看两条边内）。
## 04S3 关着 → 新的单结果立刻生效（不进待选）；已在等的单结果仍可 adopt / keep 一次（反悔权留到原失效点）。
## 已揭晓的双选（04S1）按原凭据 choose 结清一次，不看开关。
## A2：04P1～P4 关着 → 这一步把牌从持牌表里临时拿出、走完原样放回，原规则按「没持」算：抵达不加层（历史照记）、
## 不给 / 不用路标（已有的冻结）、进战斗记盾 0、首访不给经验（不补）。基础时间、每章两次、地图都不动。
## 原演练读自己的持牌表、没有开关入口（阻断调用点 [constant BLOCKED]）。
class_name Mod24Star
extends RefCounted

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")

const BLOCKED := [
	{"at": "P07StarRerollPractice.preview / confirm / step_to / _apply / _arrive read holds() (core/run/faith/p07_star_reroll_practice.gd)", "need": "held filter: practice.off_cards read by held(); preview / confirm take an enabled gate for the base skill and each request"},
]

## 请求键 → 开关
const ASKS := {"two": Mod24Keys.TWO, "far": Mod24Keys.FAR, "avoid": Mod24Keys.AVOID}


## 关着的牌临时拿出持牌表，调 [param f]，再原样放回
static func _with(p: P07StarRerollPractice, cfg: Mod24Config, f: Callable) -> Variant:
	var off := cfg.off_cards()
	if off.is_empty():
		return f.call()
	var saved := p.picks
	p.picks = saved.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	var out: Variant = f.call()
	p.picks = saved
	return out


## 这次请求被开关挡下的原因（"" = 交原服务）
static func gate(cfg: Mod24Config, opts: Dictionary) -> String:
	if not cfg.on(Mod24Keys.START):
		return String(cfg.reasons.get(Mod24Keys.START, "disabled"))
	for ask in ASKS:
		var want: bool = String(opts.get(ask, "")) != "" if ask == "avoid" else bool(opts.get(ask, false))
		if want and not cfg.on(ASKS[ask]):
			return String(cfg.reasons.get(ASKS[ask], "disabled"))
	return ""


## 看一个目标（不扣、不揭晓）
static func preview(p: P07StarRerollPractice, cfg: Mod24Config, id: int, opts: Dictionary = {}) -> Dictionary:
	var off := gate(cfg, opts)
	if off != "":
		return {"why": off, "id": id, "left": p.left(), "off": true}
	return _with(p, cfg, func() -> Dictionary: return p.preview(id, opts))


## 确认（提交时再读一次开关：预览后关掉 = 拒绝，什么都不动）
static func confirm(p: P07StarRerollPractice, cfg: Mod24Config, id: int, opts: Dictionary = {}) -> Dictionary:
	var off := gate(cfg, opts)
	if off != "":
		return {"why": off, "id": id, "types": [], "applied": false, "off": true}
	return _with(p, cfg, func() -> Dictionary: return p.confirm(id, opts))


## 待选结清：按原凭据，只一次（不看发起开关）
static func choose(p: P07StarRerollPractice, cfg: Mod24Config, i: int) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.choose(i))


static func adopt(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.adopt())


static func keep(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.keep())


static func step_to(p: P07StarRerollPractice, cfg: Mod24Config, id: int) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.step_to(id))


static func next_chapter(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return p.next_chapter())


## 技能能否用（原 skill_why；发起关着 = disabled）
static func skill_why(p: P07StarRerollPractice, cfg: Mod24Config) -> String:
	var off := gate(cfg, {})
	if off != "":
		return off
	return String(_with(p, cfg, func() -> String: return p.skill_why()))


## 抵达数：{hit (04P1 现在的首击加伤), shield_first, shield_later (04P3), markers, exp (本章)}
static func reads(p: P07StarRerollPractice, cfg: Mod24Config) -> Dictionary:
	return _with(p, cfg, func() -> Dictionary: return {"hit": p.hit_bonus(), "shield_first": p.shield_now(true),
		"shield_later": p.shield_now(false), "markers": p.markers().size(), "exp": p.exp_of(p.chapter())})
