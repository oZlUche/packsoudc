## MOD-59：求饶成交与共享次数统一记账。本卡不加新开关（两项开关仍是 MOD-37 的 ransom.neg / ransom.haggle）；
## 这里只记共享账本（MOD-31 同一份 L2-14 P07ActionLedger）在哪，以及它不在时的原因。
class_name Mod59Keys
extends RefCounted

const VERSION := 1
const LEDGER := "res://core/run/faith/p07_action_ledger.gd"
const WHY_ABSENT := "mod59:ledger_absent"

# 账本里用到的几个值（与 P07ActionLedger 同名常量一致，测试核对）
const ST_RANSOM := "ransom"
const ST_NONE := "none"
const ST_DONE := "done"
const A_HAGGLE := "haggle"
const IN_DEAL := "deal"
const O_DEAL := "deal"


static func present() -> bool:
	return ResourceLoader.exists(LEDGER)


## 账本脚本（不在 = null）
static func ledger() -> Variant:
	return load(LEDGER) if present() else null
