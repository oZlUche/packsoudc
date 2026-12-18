## MOD-68：08S3 另看一件（鉴定揭晓后放弃初选、在另一件合格物品上重抽一次）的新请求开关，套在 L2-12 演练
## [P07AppraiserCheckPractice] 的 appraise_other 上（T31 换件样例同源）。普通鉴定、保留、采用与结束拒绝不归本键。
## 鉴定总键沿用 MOD-22（Mod22AppraiserKeys / Mod22AppraiserGate，按文件路径取，不在本支）；不在时它的键记为待接
## （[constant WHY_ABSENT]），鉴定照原演练。未持 08S3 时开着也不能强开（原演练按未持判）。
class_name Mod68Keys
extends RefCounted

const REDRAW := &"appraiser.redraw"

const VERSION := 1
const ORDER: Array[StringName] = [REDRAW]

const FILE := "res://core/run/faith/p07_appraiser_check_practice.gd"
const M22_KEYS := "res://core/run/mod_22/mod22_appraiser_keys.gd"
const M22_GATE := "res://core/run/mod_22/mod22_appraiser_gate.gd"
const WHY_ABSENT := "mod68:mod22_absent"
## MOD-22 的键（本层不解析，原样交给它）
const M22_ORDER: Array[String] = ["appraiser.check", "appraiser.appraise"]

const TABLE := {
	REDRAW: {"default": true, "card": "08S3", "dep": ["MOD-22 appraiser.appraise (a redraw is a new draw)"],
		"save": "none; a revealed result settles once on its own piece and slot; nothing is refunded or redrawn"},
}


static func has(key: StringName) -> bool:
	return TABLE.has(key)


static func entry(key: StringName) -> Dictionary:
	return TABLE.get(key, {})


static func present() -> bool:
	return ResourceLoader.exists(FILE)


static func m22_present() -> bool:
	return ResourceLoader.exists(M22_KEYS) and ResourceLoader.exists(M22_GATE)


static func m22_keys() -> Variant:
	return load(M22_KEYS) if m22_present() else null


static func m22_gate() -> Variant:
	return load(M22_GATE) if m22_present() else null


static func inventory() -> Array:
	var out: Array = []
	for key in ORDER:
		var e := entry(key)
		out.append({"key": String(key), "owner": "MOD-68", "default": e["default"], "card": e["card"], "dep": e["dep"], "save": e["save"], "present": present()})
	for k in M22_ORDER:
		out.append({"key": k, "owner": "MOD-22", "default": true, "card": "", "dep": [], "save": "MOD-22", "present": m22_present()})
	return out
