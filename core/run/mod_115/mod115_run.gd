## MOD-115 入口：按配置冻结本趟营地开关，给一张仓库页数台（预览 / 调整 / 安全交推导）。[param cfg] 同 [method Mod05CampKeys.snapshot]
class_name Mod115Run
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const P := preload("res://core/run/mod_115/mod115_pages.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")

const ID := "mod115"

var flow: GameFlow = null
var snap: Dictionary = {}


static func open(p_flow: GameFlow, cfg: Variant = {}, legacy: Variant = {}) -> Mod115Run:
	var r := Mod115Run.new()
	r.flow = p_flow
	r.snap = K.snapshot(cfg, legacy)
	return r


func preview() -> Dictionary:
	return P.preview(flow.meta if flow != null else null, flow.tech_defs if flow != null else [], snap)


func adjust(ticket: Dictionary) -> Dictionary:
	return P.adjust(flow.meta if flow != null else null, flow.tech_defs if flow != null else [], snap, ticket)


## 推导全部科技效果并安全交回（仓库页数按占用保底）
func refresh() -> Dictionary:
	if flow == null:
		return {"why": P.WHY_NO_META}
	return P.apply_effects(flow.meta, E.derive(flow.meta, flow.tech_defs, snap))
