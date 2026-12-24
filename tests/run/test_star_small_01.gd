## STAR-SMALL-01 三件一格的小东西（设计稿 docs/plans/2026-12-24-star-lines.md「第二轮实测以后」）：
## 数值与设计稿一致、搜得到、星轨认元素；界石挨着才多；沉底石只管正上方；纸风车只管自己这一行、数空格
extends RefCounted

const T1 := preload("res://tests/run/test_trinket_01.gd")
const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Tune := preload("res://tests/run/test_star_tune_01.gd")
const Items := preload("res://core/inventory/star_items.gd")
## id → [占格, 稀有度, 重量, 材质, 星轨]
const SHEET := {
	"boundary_stone": [1, 0, 3, "stone", "A"],
	"sinker_stone": [1, 2, 4, "stone", "A"],
	"paper_whirl": [1, 2, 1, "cloth", "D"],
}


static func run_sheet(t: TestCase) -> void:
	t.begin("三件的占格、稀有度、重量、材质、星轨元素；说明留空；随机来源里都有；朝哪边放元素都一样")
	var db := T1._db()
	for id: String in SHEET:
		var d := db.get_def(StringName(id))
		t.eq([d.cell_count(), d.rarity, ItemWeight.of(d), d.material, Items.letter_of(d)], SHEET[id], id)
		t.eq([d.description, d.has_tag(&"trinket"), d.has_effect(), Items.letter_of(d, 3)], ["", true, true, SHEET[id][4]], id)
		t.check(ItemValue.of(d) > 0, "%s 有估价" % id)
	t.eq(db.ids_where(func(d: ItemDef) -> bool: return SHEET.has(String(d.id))).size(), SHEET.size(), "随机来源里都在")


static func run_boundary(t: TestCase) -> void:
	t.begin("界石：各 6 护甲；挨着另一块各多 4，挨两块也只多 4；斜着、隔开都不算")
	var db := T1._db()
	var armor := func(rows: Array) -> Array:
		var laid := T1._board(db, rows)
		var spec := BattleCompiler.compile_board(laid)
		return T1._uids(laid, "boundary_stone").map(func(u: int) -> int: return StatMath.to_int(spec.stats_of(u).total_of(BattleStats.MAX_ARMOR)))
	t.eq(armor.call([["boundary_stone", 0, 0]]), [6], "一块")
	t.eq(armor.call([["boundary_stone", 0, 0], ["boundary_stone", 1, 0]]), [10, 10], "挨着")
	t.eq(armor.call([["boundary_stone", 0, 0], ["boundary_stone", 1, 1]]), [6, 6], "斜着")
	t.eq(armor.call([["boundary_stone", 0, 0], ["boundary_stone", 1, 0], ["boundary_stone", 2, 0]]), [10, 10, 10], "三块一排")
	t.eq(armor.call([["boundary_stone", 0, 0], ["sinker_stone", 1, 0]]), [6], "挨着别的石头不算")
	var g := T1._board(db, [["boundary_stone", 0, 0], ["boundary_stone", 1, 0], ["boundary_stone", 5, 5]])
	var aura := db.get_def(&"boundary_stone").weapon_auras[0]
	var says := T1._uids(g, "boundary_stone").map(func(u: int) -> String: return aura.describe(g, u))
	t.check(says[0].contains("挨着另一件同名的") and says[0].contains("（现在挨着）") and says[2].contains("没有挨着"), str(says))


static func run_sinker(t: TestCase) -> void:
	t.begin("沉底石：正上方那把耗耐 −10%、急速 −4%，旁边的没有")
	var db := T1._db()
	var g := T1._board(db, [["knife", 2, 0], ["sinker_stone", 2, 2], ["knife", 3, 1]])
	var spec := BattleCompiler.compile_board(g)
	var cost := T1._uids(g, "knife").map(func(u: int) -> int: return roundi(StatMath.to_float(spec.stats_of(u).percent_factor(BattleStats.STAMINA_COST)) * 100.0))
	t.eq([cost, T1._gain(db, g, "knife", BattleStats.HASTE)], [[90, 100], [-4, 0]], "只有正上方那把")


static func run_whirl(t: TestCase) -> void:
	t.begin("纸风车：四边每空一格，同一行的武器急速 +2%，最多 8%；棋盘外、占着的不算空；别的行没有；两只都给")
	var db := T1._db()
	var gain := func(rows: Array) -> Array: return T1._gain(db, T1._board(db, rows), "knife", BattleStats.HASTE)
	t.eq(gain.call([["knife", 0, 2], ["paper_whirl", 5, 3], ["knife", 7, 0]]), [8, 0], "四面全空；刀有一格在那一行就算，别的行没有")
	t.eq(gain.call([["knife", 5, 0], ["paper_whirl", 0, 0]]), [4], "角上两面")
	t.eq(gain.call([["knife", 4, 2], ["paper_whirl", 5, 3]]), [6], "刀自己占了一面")
	t.eq(gain.call([["knife", 0, 2], ["paper_whirl", 3, 3], ["paper_whirl", 6, 3]]), [16], "两只")
	var g := T1._board(db, [["paper_whirl", 3, 3]])
	var line := db.get_def(&"paper_whirl").weapon_auras[0].describe(g, T1._uids(g, "paper_whirl")[0])
	t.check(line.contains("同一行的武器") and line.contains("现在 4 格") and line.contains("+8%"), line)


static func run_five(t: TestCase) -> void:
	t.begin("五枚的线：一格的地、风摆进星轨仪，整队、接力都读得出来")
	var r := Astro._start(t, [])
	for order: Array in [["ABCDA", ["boundary_stone", "bandage", "steam_vent", "paper_whirl"], "sinker_stone"], ["ADCBA", ["sinker_stone", "paper_whirl", "steam_vent", "bandage"], "boundary_stone"]]:
		for it: ItemInstance in r.board.items():
			if not it.def.is_bag:
				r.board.remove(it.uid)
		for x in 4:
			Astro._put(t, r, StringName(String(order[1][x])), Vector2i(x, 0))
		Astro._put(t, r, StringName(String(order[2])), Vector2i(3, 1))
		t.eq(Tune._ids(r), [order[0]], order[0])
	Astro._end(r)
