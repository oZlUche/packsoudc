## STAR-ELEM-01 星轨认得更多东西（docs/plans/2026-12-24-star-elements.md）：五条顺序各一件；两种都带的、词条和附魔来的不算；
## 名单 16 件不变；旧摆法成形的线不变少；合相能把火武器放在中间；带着盘才写悬停那一行
extends RefCounted

const Astro := preload("res://tests/run/test_astro_more_01.gd")
const Bags := preload("res://tests/run/test_star_opening.gd")
const Items := preload("res://core/inventory/star_items.gd")
const Grid := preload("res://core/run/star_grid.gd")
const Core := preload("res://core/run/star_core_state.gd")
const Matcher := preload("res://core/inventory/star_match.gd")
const ONE := StatMath.ONE
## 改之前就认的 16 件，逐件写死
const OLD := {
	&"round_shield": "A", &"whetstone": "A", &"bandage": "B", &"salve": "B", &"steam_vent": "C", &"knife": "D", &"shortsword": "D",
	&"fire_crystal_low": "C", &"fire_crystal": "C", &"fire_crystal_high": "C",
	&"ice_crystal_low": "B", &"ice_crystal": "B", &"ice_crystal_high": "B",
	&"lightning_crystal_low": "D", &"lightning_crystal": "D", &"lightning_crystal_high": "D",
}


static func run(t: TestCase) -> void:
	run_order(t)
	run_lines(t)
	run_join(t)
	run_tip(t)


static func run_order(t: TestCase) -> void:
	t.begin("一件算哪一种：从上往下先符合哪条算哪条")
	var db := TestSupport.load_content().items as ItemDatabase
	t.eq(Items.LISTED.size(), 19, "名单 19 件（STAR-SMALL-01 添了三件）")
	for id: StringName in OLD:
		t.eq(Items.letter_of(db.get_def(id)), OLD[id], "名单照旧：%s" % id)
	for row: Array in [
		[&"flame_fang", "C", "火武器"], [&"frost_wand", "B", "冰武器"], [&"thunder_maul", "D", "没有标签、自己打雷电伤害的武器"],
		[&"ember_box", "C", "火饰物"], [&"kite_shield", "A", "盾"], [&"leather_armor", "A", "护甲"],
		[&"antidote_kit", "B", "药品"], [&"jimie", "", "三种都带的武器"], [&"shortbow", "C", "不轻不重的普通武器"],
		[&"fire_gland", "C", "带火的食材"], [&"permafrost_marrow", "B", "带冰的材料"], [&"arc_coil_core", "D", "带雷的零件"], [&"fire_arrows", "C", "火箭"], [&"iron_ore", "", "普通材料"], [&"ration", "", "口粮"], [&"bag_leather", "", "包"],
	]:
		var def := db.get_def(row[0])
		t.not_null(def, String(row[0]))
		t.eq(Items.letter_of(def), row[1], "%s：%s" % [row[2], row[0]])
	var both := db.get_def(&"flame_fang").duplicate() as ItemDef
	both.id = &"both"
	both.tags = [&"weapon", &"shield", &"fire", &"ice"] as Array[StringName]
	t.eq(Items.letter_of(both), "", "两种都带：不落到盾那一条")


static func run_lines(t: TestCase) -> void:
	t.begin("旧摆法成形的线不会变少；附魔来的元素不算")
	var db := TestSupport.load_content().items as ItemDatabase
	var core := Core.new()
	core.borrow(1)
	var pool: Array[StringName] = [&"whetstone", &"round_shield", &"bandage", &"salve", &"knife", &"kite_shield", &"antidote_kit", &"flame_fang", &"frost_fang", &"ember_box", &"broadsword", &"permafrost_marrow", &"undying_ember"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 26
	var old_lines := 0
	var fewer := 0
	var broken := 0
	for n in 400:
		var g := GridInventory.new(Vector2i(4, 4), RunState.BOARD_ID, true)
		var bag := Bags._bag(4, 2)
		g.place(bag, Vector2i.ZERO)
		for x in 4:
			var it := ItemInstance.create(db.get_def(pool[rng.randi_range(0, pool.size() - 1)]))
			if g.can_place_item(it, Vector2i(x, 0), 0):
				g.place(it, Vector2i(x, 0))
		var line: Dictionary = Grid.read(g, bag.uid, "ruler", core.elements, {})[0]
		var was: Dictionary = Matcher.resolve([_old_line(g, line)], core.recipes)[0]
		if was.is_empty():
			continue
		old_lines += 1
		broken += int((Matcher.resolve([line], core.recipes)[0] as Dictionary).is_empty())
		fewer += int(core.match_line(line, core.recipes, g).is_empty())
	t.check(old_lines > 20 and broken > 0, "抽得到旧线（%d 条），也抽得到中间夹了新认得的道具的（%d 条）" % [old_lines, broken])
	t.eq(fewer, 0, "一条都没少")
	var plain := ItemInstance.create(db.get_def(&"pruning_knife"))
	plain.state[Forge.KEY] = {"slot": "x", "buff": "scorch"}
	t.eq(Items.letter_of(plain.def), "D", "附魔写在这一件上，定义没变：不带元素的轻武器照旧算风")


static func _old_line(g: GridInventory, line: Dictionary) -> Dictionary:
	var text := ""
	var uids: Array[int] = []
	for uid: int in line["uids"]:
		var id := g.get_item(uid).def.id
		if OLD.has(id):
			text += String(OLD[id])
			uids.append(uid)
	return {"text": text, "uids": uids}


static func run_join(t: TestCase) -> void:
	t.begin("合相：火武器在中间，100 变 120；占星师的星轨仪也认护甲和冰武器")
	var r := Astro._start(t, [StarColumns.JOIN])
	var def := r.items.get_def(&"flame_fang").duplicate(true) as ItemDef
	def.combat.base_stats[BattleStats.DAMAGE] = 100.0
	Astro._put(t, r, &"kite_shield", Vector2i(4, 0))
	var at := Vector2i(4 + r.items.get_def(&"kite_shield").cells_rotated(0).map(func(c: Vector2i) -> int: return c.x).max() + 1, 0)
	var fang := ItemInstance.create(def)
	t.check(r.board.place(fang, at), "焰牙")
	Astro._put(t, r, &"antidote_kit", at + Vector2i.RIGHT)
	t.eq(StarColumns.joined(r), [{"uid": fang.uid, "stat": BattleStats.DAMAGE, "line": false}], "盾、火武器、药横着排")
	t.eq(r.compile_player(true).item_of(fang.uid).stats.total_of(BattleStats.DAMAGE), 120 * ONE, "100 变 120")
	Astro._clear(r)
	Astro._put(t, r, &"leather_armor", Vector2i.ZERO)
	var one := Astro._armor(r.compile_player(true))
	Astro._put(t, r, &"whetstone", Vector2i(3, 0))
	t.eq(Astro._armor(r.compile_player(true)), one + 8 * ONE, "占星师的星轨仪：护甲接磨刀石 = 地地，多 8 护甲")
	Astro._end(r)


static func run_tip(t: TestCase) -> void:
	t.begin("悬停：带着能读星轨的盘才写，不算的不写")
	var r := Astro._start(t, [])
	var saved := ItemTooltip.star_probe
	ItemTooltip.star_probe = Callable()
	var fang := ItemInstance.create(r.items.get_def(&"flame_fang"))
	var ore := ItemInstance.create(r.items.get_def(&"iron_ore"))
	var said := "★[/color] " + ItemTooltip.star_icon("C", ItemTooltip.ELEMENT_ICON_SIZE)     # STAR-READ-01：一颗星加元素图标，不写字
	t.check(not said in String(ItemTooltip.describe_full(fang)["body"]), "没有盘：不写")
	t.check(said in String(ItemTooltip.describe_full(fang, r.board)["body"]), "自己棋盘上：写")
	ItemTooltip.star_probe = func() -> GridInventory: return r.board
	t.check(said in String(ItemTooltip.describe_full(fang)["body"]), "局里悬停别处的（商店、地上）：也写")
	t.eq(ItemTooltip.star_line(ore, r.board), "", "不算的：不写")
	for letter: String in ItemTooltip.STAR_ICONS:
		t.check(TagRegistry.icon_path(StringName(String(ItemTooltip.STAR_ICONS[letter]))) != "", "图标 " + letter)
	r.board = GridInventory.new(Vector2i(6, 6), 1, true)
	t.eq(ItemTooltip.star_line(fang, r.board), "", "盘拿走了：不写")
	ItemTooltip.star_probe = saved
	Astro._end(r)
