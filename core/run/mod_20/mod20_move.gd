## MOD-20 A1：03P2 轻装积次与兑现、03S1 付费减超载时间、03S2 付费疾走分开停用。账单与走法全是原规则
## （[method P07BrutusLoad.bill] 经原演练 look / step_to）：本层只在调用前去掉关着那项的请求，并让原规则按「没持这张牌」算。
##
## 关着的项：带着旧意图（请求了它）也不扣它的金、不消耗存次、不改另一项；这一步照原价走，回执 off 写原因。
## 03P2 关着：已存次数冻结（不兑现、不清零），关着时走过的点不补记；重开后只有合法新步可用（走过的点已是回访）。
## 基础负重、硬上限、原超载倍数照常。原演练读自己的持牌表、没有开关入口（阻断调用点 [constant BLOCKED]）：
## 本层在这一步把关着的牌从持牌表里临时拿出、走完原样放回（顺序、槽位不变，不写进存档）。
class_name Mod20Move
extends RefCounted

const OFF_ASK := "disabled"

const BLOCKED := [
	{"at": "P07BrutusLoadPractice.look / step_to read held() (core/run/faith/p07_brutus_load_practice.gd)", "need": "held filter: look(id, opts) / step_to(id, opts) take opts.off_cards"},
]

## 请求键 → 开关
const ASKS := {"s1": Mod20Keys.HAUL, "s2": Mod20Keys.DASH}


## 关着的牌临时拿出持牌表，调 [param f]，再原样放回
static func _with(p: P07BrutusLoadPractice, cfg: Mod20Config, f: Callable) -> Variant:
	var off := cfg.off_cards()
	var keep := p.picks
	p.picks = keep.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	var out: Variant = f.call()
	p.picks = keep
	return out


## 去掉关着那项的请求：{opts, off {s1|s2: 原因}}
static func _strip(cfg: Mod20Config, opts: Dictionary) -> Array:
	var o := opts.duplicate()
	var off := {}
	for ask in ASKS:
		if bool(o.get(ask, false)) and not cfg.on(ASKS[ask]):
			o.erase(ask)
			off[ask] = String(cfg.reasons.get(ASKS[ask], ""))
	return [o, off]


## 这一步的账单（只看不动）
static func look(p: P07BrutusLoadPractice, id: int, cfg: Mod20Config, opts: Dictionary = {}) -> Dictionary:
	var s := _strip(cfg, opts)
	var b: Dictionary = _with(p, cfg, func() -> Dictionary: return p.look(id, s[0]))
	if not (s[1] as Dictionary).is_empty():
		b["off"] = s[1]
	return b


## 走这一步
static func step_to(p: P07BrutusLoadPractice, id: int, cfg: Mod20Config, opts: Dictionary = {}) -> Dictionary:
	var s := _strip(cfg, opts)
	var b: Dictionary = _with(p, cfg, func() -> Dictionary: return p.step_to(id, s[0]))
	if not (s[1] as Dictionary).is_empty():
		b["off"] = s[1]
	return b


static func wait(p: P07BrutusLoadPractice, actions: int) -> Dictionary:
	return p.wait(actions)


## 03S1 / 03S2 这一步能不能请求（界面按键用）：{s1, s2}，原因 = 关着 / 没持 / 原规则不行
static func asks(p: P07BrutusLoadPractice, id: int, cfg: Mod20Config) -> Dictionary:
	var out := {}
	for ask in ASKS:
		if not cfg.ok(p, ASKS[ask]):
			out[ask] = String(cfg.allowed(p, ASKS[ask])["reason"])
			continue
		var b := look(p, id, cfg, {ask: true})
		out[ask] = String(b[ask]["why"]) if b.has(ask) else String(b["why"])
	return out


## 纯账单（原 [method P07BrutusLoad.bill]），去掉关着那项的请求与持牌：给表格与边界核对用（半载两侧、余金不足、零耗时、同一步互斥）
static func bill(m: Dictionary, cfg: Mod20Config) -> Dictionary:
	var x := m.duplicate()
	var held: Array = x.get("held", [])
	var off := {}
	for ask in ASKS:
		if bool(x.get(ask, false)) and not cfg.on(ASKS[ask]):
			off[ask] = String(cfg.reasons.get(ASKS[ask], ""))
			x[ask] = false
	x["held"] = cfg.filter(held)
	var b := P07BrutusLoad.bill(x)
	if not off.is_empty():
		b["off"] = off
	return b
