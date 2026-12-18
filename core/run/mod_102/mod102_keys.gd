## MOD-102：炼金分解的预览与确认分开。本卡不另设键：只认 MOD-05 的 camp.alchemy（营地裁决沿用原设施键，默认开）。
## 关着 = 预览、确认都拒，已有的尘照常用（打造补料归 camp.smithy）。其余 camp.* 键也原样交 MOD-05 快照。
class_name Mod102Keys
extends RefCounted

const ALCHEMY := "camp.alchemy"     # = Mod05CampKeys.ALCHEMY（本卡只读）

const VERSION := 1
const M05 := "res://core/meta/mod_05/mod05_camp_host.gd"

const TABLE := {
	ALCHEMY: {"default": true, "owner": "MOD-05", "dep": [], "save": "mod102 (camp.* switch copy + dissolve receipts by request id)"},
}


static func present() -> bool:
	return ResourceLoader.exists(M05)


static func inventory() -> Array:
	var e: Dictionary = TABLE[ALCHEMY]
	return [{"key": ALCHEMY, "owner": e["owner"], "default": e["default"], "dep": e["dep"], "save": e["save"], "present": present()}]
