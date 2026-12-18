## MOD-99：集市两种换货分开的两个稳定键（MOD-05 [Mod05CampHost] 的 refresh_market / after_run_market 之上）。
## market.paid_refresh = 散货摊付费换货：按报价时的摊位版本、费用与请求号核对后才扣钱换货；
## market.after_run_restock = 一局后免费补货：按实际趟号只补一次。两键各管各的，关一个不碍另一个，也不碍买卖。
## MOD-05 的 camp.* 键（集市、换货、依赖）原样交 MOD-05 快照，宿主先问它。
class_name Mod99Keys
extends RefCounted

const PAID := &"market.paid_refresh"
const RESTOCK := &"market.after_run_restock"

const VERSION := 1
const ORDER: Array[StringName] = [PAID, RESTOCK]

const M05 := "res://core/meta/mod_05/mod05_camp_host.gd"

const TABLE := {
	PAID: {"default": true, "owner": "MOD-99", "dep": ["MOD-05 camp.barter"], "save": "mod99 (switch + paid receipts by request id)"},
	RESTOCK: {"default": true, "owner": "MOD-99", "dep": ["MOD-05 camp.barter"], "save": "mod99 (switch + restock receipts by run id)"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(M05)


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()})
	return out
