## MOD-406 证据表：真实战斗两场 + 构造载荷，逐件出手（uid、定义、次数、是否在板上）与两种战斗行为的独立 / 原得分。
## godot --headless --path . --script res://tools/mod_406_battle_deeds.gd
extends SceneTree

const X := preload("res://core/run/mod_406/mod406_deeds.gd")
const T := preload("res://tests/run/test_mod_406_deeds.gd")


func _table(out: Array[String], title: String, c: Dictionary) -> void:
	out.append("### " + title)
	out.append("")
	out.append("我方出手 %d 次、敌方 %d 次；原账 fired_total %d，node_type「%s」" % [int(c["mine"]["total"]), int(c["mine"]["enemy_fires"]), int(c["host"]["fired_total"]), c["host"]["node_type"]])
	out.append("")
	out.append("| uid | 定义 | 次数 | 在板上 | 标签 |")
	out.append("| --- | --- | --- | --- | --- |")
	for r in c["mine"]["rows"]:
		out.append("| %d | %s | %d | %s | %s |" % [int(r["uid"]), r["id"] if r["id"] != "" else "（无）", int(r["count"]), "是" if r["on_board"] else "否", ",".join(r["tags"])])
	out.append("")
	out.append("| 行为 | 独立 | 原 | 一致 |")
	out.append("| --- | --- | --- | --- |")
	var names := ["不同种类（不限标签，每种 10）", "不同种类（weapon，每种 10，上限 25）", "战斗（只算赢，普通 5）"]
	for i in (c["gains"] as Array).size():
		var g: Dictionary = c["gains"][i]
		out.append("| %s | %d | %d | %s |" % [names[i], int(g["mine"]), int(g["host"]), "是" if g["same"] else "否"])
	out.append("")


func _init() -> void:
	var out: Array[String] = ["# MOD-406 战斗账出手种类与战斗类型", "", "## 真实战斗（BattleCompiler.compile_board + BattleSim.run，对 4000 血木桩 8 秒）", ""]
	var db := T._db()
	var picks: Array = [db.get_def(&"longbow"), db.get_def(&"longbow")]
	for id in db.ids():
		var d: ItemDef = db.get_def(id)
		if picks.size() >= 4:
			break
		if d.tags.has(&"weapon") and d.combat != null and d.shape.size_rotated(0).x <= 3 and d.shape.size_rotated(0).y <= 3 and not picks.has(d):
			picks.append(d)
	var board := T._board(picks)
	var deeds := [T._distinct(), T._distinct(&"weapon", 10, 25), T._battle(true, {"battle": 5})]
	for k in 2:
		var me := BattleCompiler.compile_board(board, CombatantBaseline.with_hp(4000.0))
		var foe_in := CompileInput.new()
		foe_in.baseline = CombatantBaseline.with_hp(4000.0)
		var res := BattleSim.run(me, BattleCompiler.compile(null, foe_in), _rng(406 + k), 8.0)
		_table(out, "第 %d 场（种子 %d，%s）" % [k + 1, 406 + k, "赢" if res.winner == 0 else "没赢"], X.compare(res, board, res.winner == 0, "battle", deeds))
	out.append("## 构造载荷")
	out.append("")
	var bow: ItemDef = db.get_def(&"longbow")
	var twin := bow.duplicate() as ItemDef
	twin.id = &"mod406_longbow_twin"
	var b2 := T._board([bow, bow, twin])
	_table(out, "两把长弓 + 同名不同 id 的复制件 + 不在板上的 uid 777", X.compare(T._fires([900, 901, 901, 902, 777]), b2, true, "elite", deeds))
	out.append("## 按类型（只算赢；普通 5 / 精英 20 / 猎手 30 / BOSS 50）")
	out.append("")
	out.append("| 输赢 | 类型 | 得分 | 原因 |")
	out.append("| --- | --- | --- | --- |")
	var by := {"battle": 5, "elite": 20, "hunter": 30, "core": 50}
	for cs in [[true, "battle"], [true, "elite"], [true, "hunter"], [true, "core"], [true, "chest"], [true, ""], [false, "core"]]:
		var m := X.battle(true, by, 3, bool(cs[0]), String(cs[1]))
		out.append("| %s | %s | %d（原 %d） | %s |" % ["赢" if cs[0] else "输", cs[1] if cs[1] != "" else "（空）", int(m["got"]), T._battle(true, by).gain(&"battle", {"won": cs[0], "node_type": cs[1]}), m["why"]])
	print("\n".join(out))
	quit(0)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r
