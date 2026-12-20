## MOD-642 核查：委托开放设施时，没开放的设施页（说明板 + 【去办】）、委托办理、meta.changed、回到设施页、重开页签这一串里，
## 看得见的那一页和设施真实的开放状态对不对得上。只读：不改开放规则、不改界面。
## 副本 [method expect]：只在还看着那个设施时才换内容（开了 → 面板，没开 → 说明板），看着别的页一律不动，也不动别的页的选中与滚动。
## 资源快照 [method snap] / [method diff] 给调用方核「有没有重复领奖」。
class_name Mod642RouteCheck
extends RefCounted

const SHOW_PANEL := "panel"
const SHOW_LOCKED := "locked"
const SHOW_SAME := "same"


## 这个设施由哪份委托开（没有 = 空）
static func opener(facility: StringName) -> StringName:
	var d := Commissions.opener_of(facility)
	return d.id if d != null else &""


## 副本：[param viewing] 是现在中列看着的页（说明板的话写设施名），[param facility] 是关心的设施，[param open_now] 现在开没开。
## 看着这个设施 → 按开放状态给面板或说明板；看着别的 → 不动
static func expect(viewing: String, facility: StringName, open_now: bool) -> String:
	if viewing != String(facility):
		return SHOW_SAME
	return SHOW_PANEL if open_now else SHOW_LOCKED


## 界面实际状态与副本比：[param shown] 是 "panel" / "locked" / 别的页名
static func agrees(viewing: String, facility: StringName, open_now: bool, shown: String) -> bool:
	var e := expect(viewing, facility, open_now)
	if e == SHOW_SAME:
		return true
	return e == shown


## 资源快照：资金、各种货币、各方声望、委托状态与已授予的设施格、解锁
static func snap(meta: MetaState) -> Dictionary:
	if meta == null:
		return {}
	var book := meta.commissions
	var states := {}
	var grants := {}
	if book != null:
		for d in Commissions.defs():
			var s := book.state_of(d.id)
			if s != "":
				states[String(d.id)] = s
		grants = book.grants.duplicate(true)
	return {
		"funds": meta.funds,
		"dust": meta.dust,
		"insight": meta.insight,
		"tickets": meta.tickets.duplicate(true),
		"rep": book.rep.duplicate(true) if book != null else {},
		"states": states,
		"grants": grants,
		"unlocks": meta.unlocks.duplicate(),
	}


## 两份快照的差（只列变了的键；数字给差值，别的给前后）
static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	var keys := a.keys()
	for k in b.keys():
		if not keys.has(k):
			keys.append(k)
	for k in keys:
		var x: Variant = a.get(k)
		var y: Variant = b.get(k)
		if str(x) == str(y):
			continue
		if (x is int or x is float) and (y is int or y is float):
			out[k] = y - x
		else:
			out[k] = [x, y]
	return out
