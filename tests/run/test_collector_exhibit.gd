## ROLE-COLLECTOR-01 收藏家：展示柜估值、组合、每步收益与余数、柜内停用、闭展分账（[CollectorExhibit]、[Showcase]）
extends RefCounted

const X := preload("res://core/run/roles/collector_exhibit.gd")


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 8×8 棋盘：左上 6×6 展示柜（借件、钉住），右侧 2×6 一只普通包
static func _board(items: ItemDatabase) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 8), 0, true)
	var case_ := ItemInstance.create(items.get_def(X.CASE))
	case_.state["role_loan"] = true
	case_.set_pinned(true, true)
	board.place(case_, Vector2i.ZERO)
	return board


static func _put(board: GridInventory, items: ItemDatabase, id: StringName, at: Vector2i) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id))
	return inst if board.place(inst, at) else null


static func run_step_math(t: TestCase) -> void:
	t.begin("ROLE-COLLECTOR-01 · 估值 100 每步 4 金、0.4 经验，余数结转")
	var a := {"value": 100, "gold_pct": 0, "xp_pct": 0}
	var s := X.step(a, 0, 0)
	t.eq([s.gold, s.xp], [4, 0], "第一步 4 金、经验不足 1 不发")
	var gr: int = s.gold_rem
	var xr: int = s.xp_rem
	var gold := int(s.gold)
	var xp := int(s.xp)
	for _i in 9:
		s = X.step(a, gr, xr)
		gr = s.gold_rem
		xr = s.xp_rem
		gold += int(s.gold)
		xp += int(s.xp)
	t.eq([gold, xp], [40, 4], "十步合计 40 金、4 经验（表里第一行）")
	t.eq(X.step({"value": 0}, 7, 9), {"gold": 0, "xp": 0, "gold_rem": 7, "xp_rem": 9}, "空柜没有收益，余数原样留着")
	var combo := X.step({"value": 69, "gold_pct": 15, "xp_pct": 15}, 0, 0)
	t.eq([combo.gold, combo.gold_rem], [3, 1740], "69 估值开工艺展 + 原料展：每步 3.174 金，发 3 余 0.174")


static func run_appraise(t: TestCase) -> void:
	t.begin("ROLE-COLLECTOR-01 · 柜内估值只算真实物品，组合按标签计件")
	var items := _items()
	var board := _board(items)
	t.eq(X.appraise(board).value, 0, "空柜估值 0")
	var linen := _put(board, items, &"linen_bolt", Vector2i(0, 0))
	var wool := _put(board, items, &"wool_cloth", Vector2i(0, 1))
	var gear := _put(board, items, &"brass_gear", Vector2i(0, 2))
	t.check(linen != null and wool != null and gear != null, "三件摆进柜里")
	var a := X.appraise(board)
	var want := ItemValue.of_instance(linen) + ItemValue.of_instance(wool) + ItemValue.of_instance(gear)
	t.eq(a.value, want, "估值 = 三件实物当前价值之和")
	t.eq(a.combos, ["crafted", "material"], "亚麻、羊毛、齿轮同时开工艺展与原料展")
	t.eq([a.gold_pct, a.xp_pct], [15, 15], "加成相加")
	board.remove(gear.uid)
	t.eq(X.appraise(board).combos, ["material"], "拿走齿轮，工艺展熄灭")
	var sword := _put(board, items, &"longsword", Vector2i(3, 0))
	var sword2 := _put(board, items, &"shortsword", Vector2i(4, 0))
	t.check(sword != null and sword2 != null, "两件武器入柜")
	t.check(X.appraise(board).combos.has("weapon"), "兵器展")


static func run_exhibits_idle(t: TestCase) -> void:
	t.begin("ROLE-COLLECTOR-01 · 柜内武器不参战，取出来照常打")
	var items := _items()
	var board := _board(items)
	var sword := _put(board, items, &"shortsword", Vector2i(0, 0))
	t.not_null(sword, "短剑放在柜里")
	var spec := BattleCompiler.compile_board(board)
	t.check(spec.item_of(sword.uid) == null, "柜内武器不进战斗单位")
	t.check(Showcase.shown(board, sword), "是展品")
	var bag := ItemInstance.create(items.get_def(&"sack"))
	board.remove(sword.uid)
	var free_spot := Vector2i(6, 0)
	t.check(board.place(bag, free_spot), "柜外右侧两格宽的边带铺一只麻袋")
	t.check(board.place(sword, free_spot), "短剑挪到柜外")
	t.check(not Showcase.shown(board, sword), "柜外不是展品")
	spec = BattleCompiler.compile_board(board)
	t.check(spec.item_of(sword.uid) != null, "柜外照常参战")


static func run_close_out(t: TestCase) -> void:
	t.begin("ROLE-COLLECTOR-01 · 闭展：展品拍卖一半，钱包五五分账、奇数归玩家")
	var items := _items()
	var board := _board(items)
	var sword := _put(board, items, &"longsword", Vector2i(0, 0))
	var c := X.close_out(board, 1001)
	t.eq(c.delivered, [sword.uid], "只交付柜内实物")
	t.eq(c.total, ItemValue.of_instance(sword), "交付总值")
	@warning_ignore("integer_division")
	var half := ItemValue.of_instance(sword) / 2
	t.eq(c.auction, half, "拍卖款 = 总值一半向下取整")
	t.eq([c.player, c.collector], [501, 500], "1001 金：玩家 501、收藏家 500")
	var case_ := board.get_item(board.bags()[0].uid)
	t.check(not c.delivered.has(case_.uid), "柜体不交付")
	t.eq(X.close_out(_board(items), 0), {"delivered": [], "total": 0, "auction": 0, "collector": 0, "player": 0}, "空柜、零钱")
