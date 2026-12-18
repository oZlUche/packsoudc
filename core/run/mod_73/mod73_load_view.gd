## MOD-73：负重移动的只读持牌接口。MOD-20 的 Mod20Move._with 在调用时把真正的持牌槽 p.picks 换掉、走完再放回；
## 本层改为：每次报价、走一步都在一份隔离副本上过滤持牌（关着的牌拿掉），原账单与原走法（P07BrutusLoad.bill 经
## 原演练 look / step_to）在副本上跑，真演练的持牌槽从不改写。走一步只把移动结果（record 与地图位置、时间）交回真演练；
## 进战斗点时副本按同一份有效牌视图记开场盾，随移动结果一起交回。沿用 MOD-20 各键（Mod20Config），不新建总开关。
class_name Mod73LoadView
extends RefCounted

## 请求键 → 开关（同 MOD-20）
const ASKS := {"s1": Mod20Keys.HAUL, "s2": Mod20Keys.DASH}


## 有效牌视图：真演练的隔离副本，持牌去掉关着的牌（真演练不动）
static func view(p: P07BrutusLoadPractice, cfg: Mod20Config) -> P07BrutusLoadPractice:
	var c := P07BrutusLoadPractice.restore(p.to_dict())
	var off := cfg.off_cards()
	c.picks = c.picks.filter(func(r: Variant) -> bool: return not off.has(String((r as Dictionary).get("card", ""))))
	return c


## 有效持牌（只读）
static func held(p: P07BrutusLoadPractice, cfg: Mod20Config) -> Array[String]:
	return view(p, cfg).held()


## 去掉关着那项的请求：[opts, off {s1|s2: 原因}]
static func _strip(cfg: Mod20Config, opts: Dictionary) -> Array:
	var o := opts.duplicate()
	var off := {}
	for ask in ASKS:
		if bool(o.get(ask, false)) and not cfg.on(ASKS[ask]):
			o.erase(ask)
			off[ask] = String(cfg.reasons.get(ASKS[ask], ""))
	return [o, off]


## 这一步的账单（只看不动）：副本上跑原 look
static func look(p: P07BrutusLoadPractice, id: int, cfg: Mod20Config, opts: Dictionary = {}) -> Dictionary:
	var s := _strip(cfg, opts)
	var b := view(p, cfg).look(id, s[0])
	if not (s[1] as Dictionary).is_empty():
		b["off"] = s[1]
	return b


## 走这一步：副本上跑原 step_to（扣费、存次、进战斗点的盾记录都按有效牌视图），然后只把移动结果交回真演练
static func step_to(p: P07BrutusLoadPractice, id: int, cfg: Mod20Config, opts: Dictionary = {}) -> Dictionary:
	var s := _strip(cfg, opts)
	var c := view(p, cfg)
	var b := c.step_to(id, s[0])
	p.record = c.record
	p.world = c.world
	if not (s[1] as Dictionary).is_empty():
		b["off"] = s[1]
	return b


static func wait(p: P07BrutusLoadPractice, actions: int) -> Dictionary:
	return p.wait(actions)


## 03S1 / 03S2 这一步能不能请求（界面按键用）：{s1, s2}
static func asks(p: P07BrutusLoadPractice, id: int, cfg: Mod20Config) -> Dictionary:
	var out := {}
	for ask in ASKS:
		if not cfg.ok(p, ASKS[ask]):
			out[ask] = String(cfg.allowed(p, ASKS[ask])["reason"])
			continue
		var b := look(p, id, cfg, {ask: true})
		out[ask] = String(b[ask]["why"]) if b.has(ask) else String(b["why"])
	return out


## 演练此刻的开场盾（有效牌视图）
static func shield(p: P07BrutusLoadPractice, cfg: Mod20Config) -> int:
	return view(p, cfg).shield_now()


## 真演练的持牌槽与存档里的持牌（观察用）
static func slots(p: P07BrutusLoadPractice) -> String:
	return JSON.stringify(p.to_dict()["picks"])
