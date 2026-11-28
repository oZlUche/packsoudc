## 作者 2026-11-28：磨刀石本身也要有效果 —— 周围（六个邻格：上、下、左右各两格）的武器伤害 +1。
## 一把武器同时挨着两格也只吃一份（邻接去重计数）。
extends RefCounted


static func _compile(board: GridInventory) -> CombatantSpec:
	return BattleCompiler.compile(board, CompileInput.new())


static func _dmg(spec: CombatantSpec, inst: ItemInstance) -> int:
	return spec.item_of(inst.uid).stats.total_of(BattleStats.DAMAGE)


static func run(t: TestCase) -> void:
	t.begin("磨刀石：周围武器伤害 +1，挨两格只算一份，隔一格不吃")
	var db := ItemDatabase.new()
	db.load_dir()
	var board := GridInventory.new(Vector2i(3, 5), 0, false)
	var stone := ItemInstance.create(db.get_def(&"whetstone"))
	var left := ItemInstance.create(db.get_def(&"knife"))
	var right := ItemInstance.create(db.get_def(&"knife"))
	var below := ItemInstance.create(db.get_def(&"knife"))
	t.check(board.place(stone, Vector2i(1, 1), 0), "磨刀石竖放在 (1,1)")
	t.check(board.place(left, Vector2i(0, 1), 0), "左边一把，贴着两格")
	t.check(board.place(right, Vector2i(2, 0), 0), "右边一把，只贴上面那格")
	t.check(board.place(below, Vector2i(1, 3), 0), "正下方一把")
	var spec := _compile(board)
	var base := StatMath.from_float(4.0)
	var plus := StatMath.from_float(5.0)
	t.eq(_dmg(spec, left), plus, "左：匕首 4 + 1（贴两格也只一份）")
	t.eq(_dmg(spec, right), plus, "右：4 + 1")
	t.eq(_dmg(spec, below), plus, "下：4 + 1")

	var far := GridInventory.new(Vector2i(4, 4), 0, false)
	var stone2 := ItemInstance.create(db.get_def(&"whetstone"))
	var away := ItemInstance.create(db.get_def(&"knife"))
	far.place(stone2, Vector2i(0, 0), 0)
	far.place(away, Vector2i(2, 0), 0)
	t.eq(_dmg(_compile(far), away), base, "隔一格不吃")
