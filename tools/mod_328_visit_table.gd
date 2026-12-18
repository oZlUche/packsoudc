## MOD-328：按声望一档档打印神殿拜访账本（来路、机会、在访占用、解锁、最早可完成委托），再分别走直接 unlock 和玩家路径各一次。
## 用法：godot --headless --path . --script res://tools/mod_328_visit_table.gd
extends SceneTree

const V := preload("res://core/meta/mod_328/mod328_temple_visit.gd")


func _initialize() -> void:
	var meta := GameFlow.new_meta(GameFlow.load_meta_rules())
	print("| rep | sources | earned | occupied | chances | unlocked | earliest |")
	print("|---|---|---|---|---|---|---|")
	_row(meta)
	meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	for rep in [5, 25, 50, 100, 125, 150]:
		meta.commissions.rep[String(Pantheon.FACTION)] = rep
		Commissions.auto_take(meta.commissions)
		_row(meta)
	var god: StringName = &""
	for g in Pantheon.gods():
		if Pantheon.temple_ready(g):
			god = g
			break
	for path in [V.PATH_DIRECT, V.PATH_PLAYER]:
		var copy := MetaState.from_dict(meta.to_dict(), null, GameFlow.load_meta_rules())
		var r := V.route(copy, god, path)
		print("%s %s: ok=%s credit=%s diff=%s" % [path, god, r["ok"], r["credit"], ",".join(r["diff"])])
	quit()


func _row(meta: MetaState) -> void:
	var led := V.ledger(meta)
	var src := (led["sources"] as Array).map(func(r: Dictionary) -> String: return "%s:%s" % [r["kind"], r["id"]])
	print("| %d | %s | %d | %d | %d | %s | %s |" % [led["rep"], " ".join(src), led["earned"], led["occupied"], led["chances"],
		",".join(led["unlocked"]), led["earliest"]])
