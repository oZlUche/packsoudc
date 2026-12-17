## MOD-32：模拟账户存档（var_to_str，原 save 的写法）+ mod32 开关。旧档没有 mod32 = 全开。
class_name Mod32Run
extends RefCounted

const KEY := "mod32"

const HOST_POINTS := [
	{"at": "preparation page opened / reopened", "use": "Mod32Loan.open(acc, cfg, db) and Mod32Loan.page(acc, cfg) for the buttons"},
	{"at": "a layout button (restore, put back, undo...)", "use": "Mod32Loan.lay_step(acc, cfg, db, step, args) (checks the switch again)"},
	{"at": "own bag into a slot while new loans are off", "use": "Mod32Loan.own_in(acc, db, own_uid, slot)"},
	{"at": "set out", "use": "Mod32Loan.depart(acc, cfg, db); after that the original trip calls (no switch)"},
]


static func save(acc: Dictionary, cfg: Mod32Config) -> Dictionary:
	return {"acc": var_to_str(acc), KEY: cfg.to_dict()}


## [账户, 配置]
static func restore(d: Dictionary) -> Array:
	var back: Variant = str_to_var(String(d.get("acc", "")))
	var acc: Dictionary = back if back is Dictionary else {}
	var raw: Variant = d.get(KEY)
	var cfg := Mod32Config.from_dict(raw) if raw is Dictionary else Mod32Config.from({})
	return [acc, cfg]


static func round_trip(acc: Dictionary, cfg: Mod32Config) -> Array:
	var back: Variant = JSON.parse_string(JSON.stringify(save(acc, cfg)))
	return restore(back as Dictionary)
