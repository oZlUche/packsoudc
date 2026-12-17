## MOD-44：脱身到求饶结账的三个键（不新增键）。[constant CHAOS] 归 MOD-26（Mod26ChaosKeys），
## [constant NEG] / [constant HAGGLE] 归 MOD-37（Mod37Keys）。MOD-26 不在本支：按文件路径取，不在时本层只拒不写。
class_name Mod44Keys
extends RefCounted

const CHAOS := "encounter.chaos_escape"
const NEG := "ransom.neg"
const HAGGLE := "ransom.haggle"
const ORDER: Array[String] = [CHAOS, NEG, HAGGLE]

const VERSION := 1
const M26_KEYS := "res://core/run/mod_26/mod26_chaos_keys.gd"
const M26_HOST := "res://core/run/mod_26/mod26_chaos_host.gd"
const WHY_ABSENT := "mod44:mod26_absent"


static func m26_present() -> bool:
	return ResourceLoader.exists(M26_KEYS) and ResourceLoader.exists(M26_HOST)


static func m26_keys() -> Variant:
	return load(M26_KEYS) if m26_present() else null


static func m26_host() -> Variant:
	return load(M26_HOST) if m26_present() else null


static func inventory() -> Array:
	return [
		{"key": CHAOS, "owner": "MOD-26", "card": "01S5", "present": m26_present()},
		{"key": NEG, "owner": "MOD-37", "card": "01P2", "present": Mod37Keys.present()},
		{"key": HAGGLE, "owner": "MOD-37", "card": "01S2", "present": Mod37Keys.present()},
	]
