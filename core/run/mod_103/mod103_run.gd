## MOD-103 入口：按配置冻结本趟营地开关，开一张科技台。[param cfg] 同 [method Mod05CampKeys.snapshot]
class_name Mod103Run
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const D := preload("res://core/run/mod_103/mod103_desk.gd")

const ID := "mod103"


static func open(flow: GameFlow, cfg: Variant = {}, legacy: Variant = {}) -> Mod103Desk:
	return D.new(flow, K.snapshot(cfg, legacy))
