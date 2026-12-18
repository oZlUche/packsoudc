## MOD-51：本层不加新键。偷袭在选单上的开关 action.ambush 归 MOD-30，首次自主命中的乘机 combat.wait_hit 归 MOD-41。
## MOD-30 与 L2-13 演练不在本支：按文件路径取，不在时操作拒（[constant WHY_ABSENT]）、不写；抢先只收 rush_ok 输入。
class_name Mod51Keys
extends RefCounted

const VERSION := 1
const M30_CHOICE := "res://core/run/mod_30/mod30_choice.gd"
const M30_CONFIG := "res://core/run/mod_30/mod30_config.gd"
const M30_RUN := "res://core/run/mod_30/mod30_run.gd"
const PRACTICE := "res://core/run/faith/p07_action_choice_practice.gd"
const WHY_ABSENT := "mod51:mod30_absent"


static func present() -> bool:
	for p in [M30_CHOICE, M30_CONFIG, M30_RUN, PRACTICE]:
		if not ResourceLoader.exists(p):
			return false
	return true


static func get_script_at(path: String) -> Variant:
	return load(path) if ResourceLoader.exists(path) else null


static func inventory() -> Array:
	return [
		{"part": "Mod30Choice / Mod30Config / Mod30Run", "owner": "MOD-30 (#1856)", "present": ResourceLoader.exists(M30_CHOICE)},
		{"part": "P07ActionChoicePractice", "owner": "L2-13 (#1856)", "present": ResourceLoader.exists(PRACTICE)},
		{"part": "Mod41Fight", "owner": "MOD-41 (#1874)", "present": Mod41Keys.present()},
	]
