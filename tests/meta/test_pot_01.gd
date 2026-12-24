## POT-01（docs/plans/2026-12-24-field-and-pot.md 第二节）：锅里的三样锅具 —— 买、摆、收，挨着加成，配方连位置一起记，煮完还在，没买时逐项不变
extends RefCounted

const T110 := preload("res://tests/meta/test_tech.gd")
const T355 := preload("res://tests/meta/test_canteen_355.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "pot_01"
const CARRY := "carry"
const STAMINA := "max_stamina"
const REGEN := "regen_stamina"


static func _flow(rep: int = 50) -> GameFlow:
	var f := Support.flow(TestSupport.load_content("free_mode"), PREFIX)
	Support.pass_tutorials(f)
	T355._open(f)
	f.meta.commissions.rep["greylamp"] = rep
	f.sync_canteen()
	f.meta.funds = 1000
	return f


static func _food(c: Canteen, db: ItemDatabase, id: StringName, uid: int, at: Vector2i, rot: int = 0) -> bool:
	return c.pot.place(T355._inst(db, id, uid), at, rot)


## 不经商店，直接往锅里摆一件锅具
static func _ware(c: Canteen, id: StringName, uid: int, at: Vector2i, rot: int = 0) -> bool:
	var it := ItemInstance.create(Cookware.def(id), 0)
	it.uid = uid
	c.wares.append(it)
	return c.pot.place(it, at, rot)


static func run_shop(t: TestCase) -> void:
	t.begin("POT-01 · 灰灯 50 声望开放，每样最多两件，钱和件数对得上；买、摆、收都存档；不进道具库、不进食材仓库")
	var f := _flow(49)
	t.eq(f.cookware(&"buy", Cookware.STEAMER), Cookware.WHY_LOCKED, "49：买不到")
	t.check(not f.meta.canteen.to_dict().has("wares"), "没买过：存档里没有这一项")
	f.meta.commissions.rep["greylamp"] = 50
	for id in Cookware.ORDER:
		t.eq([f.cookware(&"buy", id), f.cookware(&"buy", id), f.cookware(&"buy", id)], ["", "", Cookware.WHY_MAX], "%s：两件封顶" % id)
		t.check(f.items.get_def(id) == null, "%s：道具库里没有" % id)
	t.eq(f.meta.funds, 1000 - 2 * (60 + 80 + 50), "只收六件的钱")
	var c := f.meta.canteen
	t.eq([f.cookware(&"put", Cookware.GRIDDLE), f.cookware(&"put", Cookware.GRIDDLE), f.cookware(&"put", Cookware.GRIDDLE)], ["", "", Cookware.WHY_NONE], "两块铁板都摆上，没有第三块")
	var griddle := c.pot.items()[0] as ItemInstance
	t.check(not c.store.can_admit(griddle.def), "食材仓库不收锅具")
	var disk := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, GameFlow.load_meta_rules())
	t.eq(disk.canteen.to_dict(), c.to_dict(), "读回来一样：摆着的在原位，收着的还收着")
	t.check(disk.allocate_uid() > c.wares.map(func(it: ItemInstance) -> int: return it.uid).max(), "编号不会撞")
	t.eq([f.cookware(&"stow", &"", griddle.uid), c.pot.item_count(), Cookware.owned(c, Cookware.GRIDDLE)], ["", 1, 2], "收起一块，还是两件")
	f.meta.funds = 10
	var g := _flow()
	g.meta.funds = 10
	t.eq(g.cookware(&"buy", Cookware.LADLE), Cookware.WHY_POOR, "钱不够")
	Support.cleanup(PREFIX)


static func run_numbers(t: TestCase) -> void:
	t.begin("POT-01 · 三样各煮一锅：挨着的算、斜着的不算，挨着两件只取大的，向下取整，饱腹不跟着涨")
	var db := T110._db()
	var c := Canteen.new()
	# 蒸屉竖在 (0,0)-(0,1)；山薯横在它右边，野葱在右下、另一根斜着
	t.check(_ware(c, Cookware.STEAMER, 90, Vector2i(0, 0)), "摆蒸屉")
	t.check(_food(c, db, &"mountain_yam", 1, Vector2i(1, 0)) and _food(c, db, &"golden_wheat", 2, Vector2i(2, 0)), "一根山薯挨着，金穗麦隔着")
	t.check(_food(c, db, &"mint_bundle", 3, Vector2i(0, 2)) and _food(c, db, &"mint_bundle", 4, Vector2i(1, 2)), "一束薄荷在正下，一束斜着")
	var meal := c.current_meal()
	t.eq(Cookware.boosts_in(c.pot), {1: 25, 3: 25}, "只有共边的两件")
	t.eq(float(meal["flat"][CARRY]), 7.0, "负重 3 + 4，多的 0.75 舍掉")
	t.check(is_equal_approx(float(meal["pct"][REGEN]), 5.62), "耐力回复 2.5%% 两份，多 0.625 取到 0.62（%s）" % meal["pct"][REGEN])
	t.eq([int(meal["satiety"]), int(meal["count"])], [11 + 12, 4], "饱腹照旧，锅具不算一份")
	# 多出来的先加起来再取整
	t.check(_food(c, db, &"sour_wheat", 5, Vector2i(0, 3)), "再放一把不挨着的酸麦")
	t.eq(float(c.current_meal()["flat"][CARRY]), 8.0, "3 + 4 + 1")
	# 铁板
	c = Canteen.new()
	t.check(_ware(c, Cookware.GRIDDLE, 90, Vector2i(1, 1)), "铁板放正中")
	t.check(_food(c, db, &"beast_haunch", 1, Vector2i(3, 0)) == false and _food(c, db, &"spider_leg_meat", 1, Vector2i(3, 1)), "蛛腿肉贴着")
	t.check(_food(c, db, &"meat_scrap", 2, Vector2i(0, 0)) and _food(c, db, &"golden_wheat", 3, Vector2i(0, 1)), "肉碎斜着，麦子贴着")
	t.eq(float(c.current_meal()["flat"][STAMINA]), 6.0 + 1.0 + 3.0, "肉 +50%，斜着的不算")
	t.eq(float(c.current_meal()["flat"][CARRY]), 4.0, "铁板不管主食")
	# 挨着两件：两块铁板夹一块肉只算一次
	c = Canteen.new(Vector2i(6, 6), Vector2i(5, 5))
	t.check(_ware(c, Cookware.GRIDDLE, 90, Vector2i(0, 0)) and _ware(c, Cookware.GRIDDLE, 91, Vector2i(3, 0)) and _ware(c, Cookware.STEAMER, 92, Vector2i(2, 2)), "两块铁板、一只蒸屉")
	t.check(_food(c, db, &"spider_leg_meat", 1, Vector2i(2, 0)), "肉夹在中间")
	t.eq([Cookware.boosts_in(c.pot), float(c.current_meal()["flat"][STAMINA])], [{1: 50}, 9.0], "只取 50%")
	# 长柄勺
	c = Canteen.new(Vector2i(6, 6), Vector2i(6, 6))
	t.check(_ware(c, Cookware.LADLE, 90, Vector2i(0, 0)) and _ware(c, Cookware.LADLE, 91, Vector2i(1, 0)), "两把勺")
	for row in [[&"sour_wheat", 1, 5], [&"meat_scrap", 2, 5], [&"mint_bundle", 3, 5], [&"wild_berry", 4, 7]]:
		t.check(_food(c, db, row[0], row[1], Vector2i(int(row[1]) + 1, 5)), "放 %s" % row[0])
		t.eq(int(c.current_meal()["satiety"]), row[2], "四类齐了才 +2，两把也只 +2")
	# 器官的特性不加
	c = Canteen.new()
	t.check(_ware(c, Cookware.GRIDDLE, 90, Vector2i(0, 0)) and _food(c, db, &"wolf_heart", 1, Vector2i(2, 0)), "狼心贴着铁板")
	t.eq(c.current_meal()["traits"], Canteen.meal_of([T355._inst(db, &"wolf_heart", 1)])["traits"], "特性照旧")


static func run_worth(t: TestCase) -> void:
	t.begin("POT-01 · 4×4 的锅：铁板围一圈肉比全放肉略多；混着煮时不放铁板更好")
	var db := T110._db()
	var ring := Canteen.new()
	_ware(ring, Cookware.GRIDDLE, 90, Vector2i(1, 1))
	var plain := Canteen.new()
	var seats := [[0, 0, 0], [3, 0, 0], [0, 2, 0], [3, 2, 0], [1, 0, 1], [1, 3, 1]]
	for i in seats.size():
		t.check(_food(ring, db, &"spider_leg_meat", i + 1, Vector2i(seats[i][0], seats[i][1]), seats[i][2]), "围第 %d 块" % i)
	while plain.pot.try_add(T355._inst(db, &"spider_leg_meat", plain.pot.item_count() + 1), true):
		pass
	t.eq([float(ring.current_meal()["flat"][STAMINA]), float(plain.current_meal()["flat"][STAMINA])], [54.0, 48.0], "54 对 48")
	var mixed := Canteen.new()
	_ware(mixed, Cookware.GRIDDLE, 90, Vector2i(0, 0))
	_food(mixed, db, &"spider_leg_meat", 1, Vector2i(2, 0))
	t.check(float(mixed.current_meal()["flat"][STAMINA]) < 6.0 * 3, "只配一块肉：同样四格放两块肉更多")


static func run_menus(t: TestCase) -> void:
	t.begin("POT-01 · 配方连锅具位置一起记；煮完锅具留在原位；缺了锅具照样能煮、写明缺什么；旧配方照常读")
	var f := _flow()
	var c := f.meta.canteen
	var db := f.items
	f.cookware(&"buy", Cookware.GRIDDLE)
	var griddle := c.wares[0]
	t.check(c.pot.place(griddle, Vector2i(2, 1)) and _food(c, db, &"spider_leg_meat", 9001, Vector2i(1, 1)), "铁板和肉")
	t.eq(c.save_menu("烤肉"), 0, "记下")
	t.check((c.menus[0]["cells"] as Array).any(func(e: Dictionary) -> bool: return e == {"id": "pot_griddle", "x": 2, "y": 1, "rot": 0}), "铁板的位置在里面")
	c.eat()
	t.eq(f.cookware(&"stow", &"", griddle.uid), Cookware.WHY_EATEN, "开过饭：锅具也拿不出来")
	c.record_eaten()
	c.cook_off()
	c.eaten = false
	t.eq([c.food_count(), c.pot.has_item(griddle.uid), griddle.origin], [0, true, Vector2i(2, 1)], "煮完：食材没了，铁板在原位")
	t.eq([c.save_menu(), c.eat(), c.plan()["state"]], [-1, false, Canteen.PLAN_MENU_SHORT], "只剩锅具 = 空锅")
	t.eq(c.plan()["gaps"], 1, "缺的是肉")
	t.check(c.store.try_add(T355._inst(db, &"spider_leg_meat", 9002)), "补一块")
	t.eq([float(c.plan()["meal"]["flat"][STAMINA]), c.plan()["state"]], [9.0, Canteen.PLAN_MENU], "不动锅先算：9")
	# 铁板挪开、锅里另摆东西，应用配方时回到原样
	c.pot.remove(griddle.uid)
	t.check(c.pot.place(griddle, Vector2i(0, 2)), "挪到左下")
	t.eq(c.load_menu(0), [] as Array[Dictionary], "照配方摆，不缺")
	t.eq([griddle.origin, float(c.current_meal()["flat"][STAMINA]), c.ware_gaps().size()], [Vector2i(2, 1), 9.0, 0], "铁板回到配方里的位置")
	# 没有这件锅具的存档
	c.pot.remove(griddle.uid)
	c.wares.clear()
	t.eq([c.gaps().size(), c.ware_gaps().size()], [0, 1], "缺的只是锅具")
	t.eq(c.load_menu(0), [] as Array[Dictionary], "食材不缺")
	c.active = 0
	t.eq([float(c.current_meal()["flat"][STAMINA]), c.plan()["state"], c.plan()["wares"]], [6.0, Canteen.PLAN_UNCONFIRMED, ["pot_griddle"]], "按没有它算：6")
	t.check(Cookware.missing_text(c.plan()["wares"]).contains(Names.of(Cookware.def(Cookware.GRIDDLE))), "写明缺铁板")
	c.empty_pot()
	t.eq([c.plan()["state"], c.plan()["wares"], float(c.plan()["meal"]["flat"][STAMINA])], [Canteen.PLAN_MENU, ["pot_griddle"], 6.0], "出征那边也照样能吃，写明缺它")
	t.eq(c.plan_menu(0)["wares"], ["pot_griddle"], "应用配方也写")
	# 旧存档：没有锅具那一项，配方只有食材
	var old := c.to_dict()
	t.check(not old.has("wares") and not old["pot"]["only_tags"].has("cookware"), "没有锅具的存档不多写")
	old["menus"] = [{"name": "旧", "cells": [{"id": "spider_leg_meat", "x": 0, "y": 0, "rot": 0}]}]
	var back := Canteen.from_dict(JSON.parse_string(JSON.stringify(old)), db)
	t.eq([back.load_menu(0).size(), back.food_count(), back.ware_gaps().size()], [0, 1, 0], "旧配方照常用")
	Support.cleanup(PREFIX)


static func run_big_pots(t: TestCase) -> void:
	t.begin("POT-01 · 5×5、6×6：锅变大时锅具和食材都在原位，三样都摆得下；存不上全退回去")
	var f := _flow(50)
	var c := f.meta.canteen
	t.eq(c.pot.size, Vector2i(5, 5), "50：5×5")
	for id in Cookware.ORDER:
		t.eq([f.cookware(&"buy", id), f.cookware(&"put", id)], ["", ""], "买来摆上 %s" % id)
	t.check(c.pot.try_add(T355._inst(f.items, &"meat_scrap", 9001), true), "放一块肉")
	var before := Canteen.layout_of(c.pot)
	f.meta.commissions.rep["greylamp"] = 100
	f.sync_canteen()
	t.eq([c.pot.size, Canteen.layout_of(c.pot)], [Vector2i(6, 6), before], "100：6×6，原位没动")
	for id in Cookware.ORDER:
		t.eq([f.cookware(&"buy", id), f.cookware(&"put", id)], ["", ""], "第二件 %s 也摆得下" % id)
	t.eq(c.pot.items().filter(func(it: ItemInstance) -> bool: return Cookware.is_ware(it.def)).size(), 6, "六件")
	c.wares.pop_back()
	var was := JSON.stringify(c.to_dict())
	var funds := f.meta.funds
	f.newer_slot = 1     # 这一位写不进去
	t.eq([f.cookware(&"buy", Cookware.LADLE), f.cookware(&"stow", &"", c.wares[1].uid)], [Cookware.WHY_SAVE, Cookware.WHY_SAVE], "存不上")
	t.eq([JSON.stringify(c.to_dict()), f.meta.funds], [was, funds], "锅里、收着的、钱都没动")
	f.newer_slot = 0
	Support.cleanup(PREFIX)


static func run_same_without(t: TestCase) -> void:
	t.begin("POT-01 · 没有锅具：抽样 60 锅，给不给位置结果逐项一样")
	var db := T110._db()
	var ids: Array = Canteen.load_rules().entries.keys()
	ids.sort()
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	var off := 0
	for k in 60:
		var c := Canteen.new(Vector2i(6, 6), Vector2i(5, 5))
		for n in 12:
			c.pot.try_add(T355._inst(db, StringName(String(ids[rng.randi_range(0, ids.size() - 1)])), n + 1), true)
		off += int(JSON.stringify(c.current_meal()) != JSON.stringify(Canteen.meal_of(c.pot.items())))
	t.eq(off, 0, "一锅不差")
