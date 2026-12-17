## MOD-61：开战与背包升级共用行动账本。本卡不加新开关（偷袭 / 乘机键归 MOD-51、MOD-53、MOD-41）；这里只记共享
## 账本（L2-14 P07ActionLedger，MOD-53 状态里那一份）在哪，以及付款源不在时的原因。
class_name Mod61Keys
extends RefCounted

const VERSION := 1
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const WHY_PAYER := "mod61:payer_absent"

# 账本里用到的值（与 P07ActionLedger 同名常量一致，测试核对）
const ST_NONE := "none"
const ST_DONE := "done"
const O_STAY := "stay"
const O_BATTLE := "battle"


## 选单与开战在（MOD-51 + MOD-30）
static func present() -> bool:
	return Mod56Keys.present()


## 付款源在：账本脚本 + MOD-53（账本就在 MOD-53 状态里）
static func payer() -> bool:
	return ResourceLoader.exists(LEDGER) and Mod56Keys.has53()


static func ledger() -> Variant:
	return load(LEDGER) if ResourceLoader.exists(LEDGER) else null


static func inventory() -> Array:
	var out: Array = Mod56Keys.inventory()
	out.append({"part": "P07ActionLedger (shared payer)", "owner": "MOD-31 (#1859)", "present": payer()})
	return out
