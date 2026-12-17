## MOD-56：本层不加新键。偷袭在选单上的开关 action.ambush 归 MOD-30，乘机进不进新供选 card.seize 归 MOD-31，
## 首次自主命中加不加 combat.wait_hit 归 MOD-41。MOD-30（经 MOD-51）与 MOD-53（账本、升级牌、MOD-31）都不在本支：
## 按文件路径取。MOD-30 不在 = 一切操作拒（MOD-51 的原因），不写；MOD-53 不在 = 背包选牌拒，开战不虚构一份（显式交 0）。
class_name Mod56Keys
extends RefCounted

const VERSION := 1
const M53_KEYS := "res://core/run/mod_53/mod53_keys.gd"
const M53_SEIZE := "res://core/run/mod_53/mod53_seize.gd"
const M53_CONFIG := "res://core/run/mod_53/mod53_config.gd"
const M53_RUN := "res://core/run/mod_53/mod53_run.gd"
const WHY_NO53 := "mod56:mod53_absent"


static func get_script_at(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


## MOD-53 与它按路径取的账本、MOD-31 都在
static func has53() -> bool:
	for p in [M53_KEYS, M53_SEIZE, M53_CONFIG, M53_RUN]:
		if not ResourceLoader.exists(p):
			return false
	var K: Variant = get_script_at(M53_KEYS)
	return bool(K.present())


## 行动选单（MOD-30 + L2-13 演练）在
static func present() -> bool:
	return Mod51Keys.present()


static func inventory() -> Array:
	return [
		{"part": "Mod51Start (+ MOD-30, L2-13 practice)", "owner": "MOD-51 (#1897) / MOD-30 (#1856)", "present": present()},
		{"part": "Mod53Seize (+ ledger, MOD-31)", "owner": "MOD-53 (#1900) / MOD-31 (#1859)", "present": has53()},
		{"part": "Mod41Fight", "owner": "MOD-41 (#1874)", "present": Mod41Keys.present()},
	]
