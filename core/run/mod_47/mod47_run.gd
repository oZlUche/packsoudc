## MOD-47：存档 = 原账本文本 + mod47（两边开关、补次关着消费掉的休息号、不进账本的返回类动作）。旧档没有 mod47 = 全开、无记录。
class_name Mod47Run
extends RefCounted

const KEY := "mod47"
const L := preload("res://core/run/faith/p07_action_ledger.gd")

const HOST_POINTS := [
	{"at": "the pre-battle action page (rows, reasons, costs)", "use": "Mod47Turn.view / ids(ledger, cfg, ctx)"},
	{"at": "an action confirm", "use": "Mod47Turn.intent(ledger, cfg, ctx, id) on show, Mod47Turn.submit(ledger, cfg, rec, ctx, intent, {req, input, ...}) on confirm"},
	{"at": "pick / tidy / drop / fight over / ransom", "use": "Mod47Turn.took / tidied / dropped / battle_over / ransom_done"},
	{"at": "normal upgrade and rest settlement", "use": "Mod47Turn.open_up / pick / rest"},
	{"at": "save / load", "use": "Mod47Run.save / restore"},
]


static func save(s: Dictionary, cfg: Mod47Config, rec: Dictionary) -> Dictionary:
	return {"ledger": L.to_text(s), KEY: {"cfg": cfg.to_dict(), "rests_off": (rec.get("rests_off", []) as Array).duplicate(),
		"outside": (rec.get("outside", {}) as Dictionary).duplicate(true)}}


## [账本, 配置, 本层记录]
static func restore(d: Dictionary) -> Array:
	var s := L.from_text(String(d.get("ledger", "")))
	var raw: Variant = d.get(KEY)
	if not raw is Dictionary:
		return [s, Mod47Config.from({}), Mod47Turn.fresh_rec()]
	var m: Dictionary = L._ints(raw)
	var cfg := Mod47Config.from_dict(m["cfg"]) if m.get("cfg") is Dictionary else Mod47Config.from({})
	var rests: Array = []
	for x in m.get("rests_off", []):
		rests.append(String(x))
	return [s, cfg, {"rests_off": rests, "outside": m.get("outside", {}) if m.get("outside") is Dictionary else {}}]


static func round_trip(s: Dictionary, cfg: Mod47Config, rec: Dictionary) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(s, cfg, rec)))
	return restore(back as Dictionary)
