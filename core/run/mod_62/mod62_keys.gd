## MOD-62：识破效果的局部键 combat.see_through（本卡新加）。card.see_through（识破进不进新供选）仍归 MOD-31；
## dodge.rat（游走补层）仍归 MOD-38。缺键 = 原效果（开）；false = 关；非布尔 = 只停本项（invalid）。
## 共享账本与升级牌不在本支：按 MOD-54 的路径判断，不在时操作拒 mod54:mod31_absent。
class_name Mod62Keys
extends RefCounted

const VERSION := 1
const KEY := "combat.see_through"
const CARD := "see_through"
const WHY_ON := ""
const WHY_OFF := "disabled"
const WHY_BAD := "invalid"
const WHY_SELF := "mod62:self_report"


## {on, why, set, value}
static func resolve(raw: Variant) -> Dictionary:
	var c: Dictionary = raw if raw is Dictionary else {}
	if not c.has(KEY):
		return {"on": true, "why": WHY_ON, "set": false, "value": null}
	var v: Variant = c[KEY]
	if v is bool:
		return {"on": bool(v), "why": WHY_ON if bool(v) else WHY_OFF, "set": true, "value": v}
	return {"on": false, "why": WHY_BAD, "set": true, "value": v}


static func present() -> bool:
	return Mod54Keys.present()


static func inventory() -> Array:
	var out: Array = Mod54Keys.inventory()
	out.append({"part": "combat.see_through (local)", "owner": "MOD-62", "present": true})
	return out
