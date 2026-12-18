## MOD-163：委托汇入与告示栏的独立子键（候选；共享开关注册与调用点由一线统一接）。
##
## 总键 camp.commissions 是上限：总关时子项一律关（不能反开）；缺子项 = 继承总键；
## 子项值不是布尔 = 只停这一项（记 bad_value）。纯数据，不读设置、不写存档。
class_name Mod163Keys
extends RefCounted

const MASTER := "camp.commissions"     # = Mod05CampKeys.COMMISSIONS
const MERGE := "camp.commissions.merge"
const BOARD := "camp.commissions.board"
const SUBS: Array[String] = [MERGE, BOARD]

const SRC_CFG := "cfg"
const SRC_INHERIT := "inherit"

const WHY_ON := ""
const WHY_OFF := "off"
const WHY_MASTER_OFF := "master_off"
const WHY_BAD := "bad_value"


## {MASTER: {value, why, source}, MERGE: {...}, BOARD: {...}}；总键沿用 MOD-05 的快照（含旧键与非布尔的原处理）
static func resolve(cfg: Variant = {}) -> Dictionary:
	var c: Dictionary = cfg if cfg is Dictionary else {}
	var snap := Mod05CampKeys.snapshot(c)
	var m_row: Dictionary = (snap.get("keys", {}) as Dictionary).get(MASTER, {})
	var master := {"value": Mod05CampKeys.on(snap, MASTER), "why": String(m_row.get("why", WHY_ON)), "source": String(m_row.get("source", "default"))}
	var out := {MASTER: master}
	for key in SUBS:
		var r := {"value": true, "why": WHY_ON, "source": SRC_INHERIT}
		if c.has(key):
			r["source"] = SRC_CFG
			if not (c[key] is bool):
				r["value"] = false
				r["why"] = WHY_BAD
			elif not c[key]:
				r["value"] = false
				r["why"] = WHY_OFF
		if not bool(master["value"]):
			r["value"] = false
			r["why"] = WHY_MASTER_OFF
		out[key] = r
	return out


static func on(resolved: Dictionary, key: String) -> bool:
	return bool((resolved.get(key, {}) as Dictionary).get("value", true))
