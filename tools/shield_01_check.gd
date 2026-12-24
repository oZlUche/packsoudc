## SHIELD-01 设计稿「先验证什么」第 1 条：五面盾各自有没有赢过同档圆盾 / 鸢盾的摆法、有没有输的情形。
## 同一把武器配不同的盾（生命给足、关暴击），分别打 10 秒和 30 秒，比「打出去的 − 挨到的」。只看这面盾带来的差别，不跑整局
##
##     godot --headless --path . --script res://tools/shield_01_check.gd
extends CliTool

const U1 := preload("res://tests/battle/test_unique_01.gd")
const WH := preload("res://tests/battle/test_weapon_habits.gd")
const FIRE := &"struck_staff"     # 打元素伤害的
const FOES: Array[StringName] = [&"twin_blades", &"shortsword", &"granite_maul", FIRE, &"poisoned_knife"]


func run() -> void:
	var db := U1._db()
	# [盾, 比谁, 摆在盾边上的武器, 武器的位置, 盾的位置]
	var rows := [
		[&"wax_shield", &"kite_shield", &"longsword", Vector2i(3, 0), Vector2i(0, 0)],
		[&"spiked_board", &"round_shield", &"longsword", Vector2i(3, 0), Vector2i(0, 0)],
		[&"spring_buckler", &"kite_shield", &"granite_maul", Vector2i(2, 0), Vector2i(0, 0)],
		[&"wax_shield", &"steel_round_shield", &"longsword", Vector2i(3, 0), Vector2i(0, 0)],
		[&"oilskin_umbrella", &"steel_round_shield", &"longsword", Vector2i(3, 0), Vector2i(0, 0)],
		[&"oilskin_umbrella", &"kite_shield", &"longsword", Vector2i(3, 0), Vector2i(0, 0)],
		[&"ring_shield", &"kite_shield", &"swift_darts", Vector2i(1, 1), Vector2i(0, 0)],
	]
	for sec: float in [10.0, 30.0]:
		_table(db, rows, sec)
		_wax_all(db, sec)
	finish(0)


func _table(db: ItemDatabase, rows: Array, sec: float) -> void:
	print("%d 秒" % int(sec))
	for row: Array in rows:
		var line := "%s（对比 %s，配 %s）" % [row[0], row[1], row[2]]
		for foe_id in FOES:
			var mine := _score(db, row[0], row[2], row[3], row[4], foe_id, sec)
			var other := _score(db, row[1], row[2], Vector2i(5, 0), row[4], foe_id, sec)
			line += "　%s %+d" % [foe_id, roundi(mine - other)]
		print(line)
	for extra: StringName in [&"spiked_board", &"spring_buckler", &"oilskin_umbrella"]:     # 和一面大盾一起带
		var line := "鸢盾 + %s（对比只带鸢盾）" % extra
		for foe_id in FOES:
			var solo := WH._kit(db, [[&"kite_shield", Vector2i(0, 0)], [&"granite_maul", Vector2i(4, 0)]])
			var both := WH._kit(db, [[&"kite_shield", Vector2i(0, 0)], [&"granite_maul", Vector2i(4, 0)], [extra, Vector2i(2, 0) if extra == &"spring_buckler" else Vector2i(3, 0)]])
			line += "　%s %+d" % [foe_id, roundi(_net(both, db, foe_id, sec) - _net(solo, db, foe_id, sec))]
		print(line)


## 蜡封盾对搜得到的每一把武器，和同样大小的钢圆盾比，数赢几把
func _wax_all(db: ItemDatabase, sec: float) -> void:
	var tally := {1: 0, -1: 0, 0: 0}
	for id in db.ids():
		var it := db.get_def(id)
		if it.tags.has(&"weapon") and not (it.is_no_random_source() or it.is_unique() or it.is_lesser()):
			var mine := _score(db, &"wax_shield", &"longsword", Vector2i(3, 0), Vector2i.ZERO, id, sec)
			tally[signi(roundi(mine - _score(db, &"steel_round_shield", &"longsword", Vector2i(5, 0), Vector2i.ZERO, id, sec)))] += 1
	print("蜡封盾对比钢圆盾，全部武器：赢 %d 输 %d 平 %d" % [tally[1], tally[-1], tally[0]])


func _score(db: ItemDatabase, shield: StringName, weapon: StringName, at: Vector2i, shield_at: Vector2i, foe_id: StringName, sec: float) -> float:
	return _net(WH._kit(db, [[shield, shield_at], [weapon, at]]), db, foe_id, sec)


func _net(me: CombatantSpec, db: ItemDatabase, foe_id: StringName, sec: float) -> float:
	var r := U1._fight(WH._steady(me), WH._steady(WH._kit(db, [[foe_id, Vector2i(0, 0)]])), sec)
	var net := 0.0
	for e: BattleEvent in r.log:
		if e.name == BattleEvent.DAMAGE:
			net += StatMath.to_float(absi(e.get_int(&"amount")) + e.get_int(&"absorbed")) * (1.0 if e.side == 1 else -1.0)
	return net
