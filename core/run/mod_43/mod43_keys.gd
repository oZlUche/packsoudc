## MOD-43：鉴宝到开战的四个键（不新增键）。[constant CHECK] / [constant APPRAISE] 归 MOD-22（Mod22AppraiserKeys），
## [constant SHIELD] / [constant HIT] 归 MOD-40（Mod40Keys）。MOD-22 不在本支：按文件路径取，不在时本层只拒不写。
class_name Mod43Keys
extends RefCounted

const CHECK := "appraiser.check"
const APPRAISE := "appraiser.appraise"
const SHIELD := "gear.shield"
const HIT := "gear.hit"
const ORDER: Array[String] = [CHECK, APPRAISE, SHIELD, HIT]

const VERSION := 1
const M22_KEYS := "res://core/run/mod_22/mod22_appraiser_keys.gd"
const M22_GATE := "res://core/run/mod_22/mod22_appraiser_gate.gd"
const WHY_ABSENT := "mod43:mod22_absent"


static func m22_present() -> bool:
	return ResourceLoader.exists(M22_KEYS) and ResourceLoader.exists(M22_GATE)


static func m22_keys() -> Variant:
	return load(M22_KEYS) if m22_present() else null


static func m22_gate() -> Variant:
	return load(M22_GATE) if m22_present() else null


static func inventory() -> Array:
	return [
		{"key": CHECK, "owner": "MOD-22", "present": m22_present()},
		{"key": APPRAISE, "owner": "MOD-22", "present": m22_present()},
		{"key": SHIELD, "owner": "MOD-40", "card": "08P1", "present": Mod40Keys.present()},
		{"key": HIT, "owner": "MOD-40", "card": "08P3", "present": Mod40Keys.present()},
	]
