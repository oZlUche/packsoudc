## BREW-01（docs/plans/2026-12-24-brewing.md）：酿桶 —— 摆法定种类、封开和陈酿、照方子摆、一趟三瓶、卖掉不赚、读档不变、存不上退回；酒水在战斗里的效果和喝掉
extends RefCounted

const T355 := preload("res://tests/meta/test_canteen_355.gd")
const Support := preload("res://tests/run/flow_support.gd")
const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const PREFIX := "brew_01"

const V := &"wild_scallion"
const F := &"wild_berry"
const G := &"glowcap"
const J := &"honey_jar"
const M := &"meat_scrap"
const W := &"wooden_stick"     # 竖着两格
const A := &"dried_herbs"
const B := &"mint_bundle"
const D := &"datura_flower"
const S := &"snow_down"
const O := &""
## 种类 → 九格从左上往右下（木棍写在它上面那格）
const MIX := {
	&"berry_wine": [F, F, V, F, F, V],
	&"mushroom_brew": [G, G, G, V, V, V],
	&"honey_mead": [V, V, V, V, J, V],
	&"smoked_stout": [M, W, V, M, O, V],
	&"herb_bitters": [A, O, B, O, D, O, V, V, V],
	&"frost_cider": [S, V, S, O, V, O, S, O, S],
	&"sour_failure": [V, V, V, V, V, V],
}
## 每种差一点点的摆法，都是酸了
const NEAR := {
	"水果三格": [F, F, V, F, V, V],
	"蘑菇没排齐": [G, G, V, G, V, V],
	"蜂蜜不在正中": [J, V, V, V, V, V],
	"肉只有一格": [M, W, V, V, O, V],
	"肉和木头没挨着": [M, V, W, M, V, O],
	"草药挨着": [A, D, B, O, O, O, V, V, V],
	"草药只有两种": [A, O, B, O, A, O, V, V, V],
	"只有三个角冷": [S, V, S, O, V, O, S, O, V],
}


static func _flow() -> GameFlow:
	var f := Support.flow(TestSupport.load_content("free_mode"), PREFIX)
	Support.pass_tutorials(f)
	T355._open(f)
	f.sync_canteen()
	return f


static func _lay(f: GameFlow, mix: Array) -> void:
	var g := f.meta.canteen.barrel.grid
	for it: ItemInstance in g.items():
		g.remove(it.uid)
	for i in mix.size():
		if mix[i] != O:
			var it := T355._inst(f.items, mix[i], f.meta.allocate_uid())
			assert(g.place(it, Vector2i(i % 3, floori(i / 3.0)), 0))


static func _trips(f: GameFlow, n: int) -> void:
	for k in n:
		LogisticsDeals.on_return(f.meta, "brew_trip_%d_%d" % [BrewBarrel.now(f.meta), k])


static func _have(f: GameFlow, id: StringName) -> int:
	return (f.meta.warehouse.items() + f.meta.canteen.store.items()).filter(func(it: ItemInstance) -> bool: return it.def.id == id).size()


static func run_layouts(t: TestCase) -> void:
	t.begin("BREW-01 · 八种的摆法：各认得出，差一格就是酸了；两种都满足取表里靠前的；换一头、竖着排也算")
	var f := _flow()
	var b := f.meta.canteen.barrel
	for k: StringName in MIX:
		_lay(f, MIX[k])
		t.eq([BrewBarrel.judge(b.grid), BrewBarrel.filled(b.grid) >= BrewBarrel.MIN_CELLS], [k, true], "%s" % k)
	for why: String in NEAR:
		_lay(f, NEAR[why])
		t.eq(BrewBarrel.judge(b.grid), BrewBarrel.SOUR, why)
	_lay(f, [F, F, O, O, J, O, F, V, V])
	t.eq(BrewBarrel.judge(b.grid), &"berry_wine", "蜂蜜也是水果，又在正中：浆果酒靠前")
	_lay(f, [G, V, O, G, J, O, G, V, V])
	t.eq(BrewBarrel.judge(b.grid), &"mushroom_brew", "竖着一排蘑菇，蜂蜜在正中：菌子酒靠前")
	_lay(f, [A, O, B, O, J, O, D, V, V])
	t.eq(BrewBarrel.judge(b.grid), &"honey_mead", "蜜酒在药草苦酒前面")
	for id: StringName in [&"ale", &"salve", &"iron_ingot", &"shortsword"]:
		t.check(not BrewBarrel.accepts(f.items.get_def(id)), "%s 放不进桶" % id)
	Support.cleanup(PREFIX)


static func run_each(t: TestCase) -> void:
	t.begin("BREW-01 · 八种各酿一次：差一趟开是普通的一瓶，正好开出三瓶，两倍开是陈酿；封上以后动不了")
	var f := _flow()
	var b := f.meta.canteen.barrel
	t.eq(f.brew(&"seal")["why"], BrewBarrel.WHY_THIN, "空桶封不上")
	_lay(f, [V, V, V, V, V])
	t.eq(f.brew(&"seal")["why"], BrewBarrel.WHY_THIN, "五格封不上")
	for k in BrewBarrel.KINDS:
		var need: int = BrewBarrel.TURNS[k]
		var bottles := 1 if k == BrewBarrel.SOUR else 3
		for wait in [0, need - 1, need, need * 2 - 1, need * 2]:
			_lay(f, MIX[k])
			t.eq(f.brew(&"seal")["why"], "", "%s 封上" % k)
			t.eq([f.brew(&"seal")["why"], f.brew(&"take", b.grid.items()[0].uid)["why"], f.brew(&"relay", k)["why"]],
				[BrewBarrel.WHY_SEALED, BrewBarrel.WHY_SEALED, BrewBarrel.WHY_SEALED], "封着时别的都做不了")
			_trips(f, wait)
			var id: StringName = BrewBarrel.EARLY if wait < need else (k if wait < need * 2 else BrewBarrel.aged_id(k))
			var before := _have(f, id)
			var got: Dictionary = f.brew(&"open")["got"]
			t.eq([got["id"], got["count"], _have(f, id) - before], [id, 1 if wait < need else bottles, 1 if wait < need else bottles], "%s 放 %d 趟" % [k, wait])
			for it: ItemInstance in f.meta.warehouse.items().duplicate():     # 麦酒一瓶四格，量完就收走，仓库别满
				if it.def.id == id:
					f.meta.warehouse.remove(it.uid)
			t.eq([b.grid.item_count(), b.is_sealed(), b.brewed(k)], [0, false, wait >= need], "桶空了；放够了才记进方子")
			t.eq(f.meta.codex_lit(id), wait >= need or f.meta.codex_lit(BrewBarrel.EARLY), "图鉴")
	t.check(b.brewed(BrewBarrel.AGED), "陈酿也记下")
	t.eq(f.brew(&"open")["why"], BrewBarrel.WHY_EMPTY, "没封的桶开不了")
	Support.cleanup(PREFIX)


static func run_relay(t: TestCase) -> void:
	t.begin("BREW-01 · 照方子一键摆好：食材仓库、主仓库、桶里的都算；缺一件不动；多出来的退回仓库；锁着的不拿")
	var f := _flow()
	var b := f.meta.canteen.barrel
	_lay(f, MIX[&"smoked_stout"])
	var layout := b.layout()
	f.brew(&"seal")
	_trips(f, 4)
	f.brew(&"open")
	t.eq([int(b.supply(f.meta, &"smoked_stout")["miss"]), f.brew(&"relay", &"smoked_stout")["why"]], [5, BrewBarrel.WHY_SHORT], "没材料：缺五件")
	T355.give(f, M, 2)
	T355.give(f, V, 1)
	T355.give(f, W, 1)
	_lay(f, [F, V])
	t.eq([f.brew(&"relay", &"smoked_stout")["why"], b.layout().size()], ["", 5], "桶里那根葱也用上")
	t.eq(b.layout().all(func(c: Dictionary) -> bool: return layout.has(c)), true, "照原样")
	t.eq([_have(f, F), _have(f, W), _have(f, M)], [1, 0, 0], "野莓退回仓库，木棍从主仓库拿走")
	var stick: ItemInstance = b.grid.items().filter(func(it: ItemInstance) -> bool: return it.def.id == W)[0]
	t.eq([f.brew(&"take", stick.uid)["why"], _have(f, W)], ["", 1], "拿出来回主仓库")
	t.eq([f.brew(&"put", stick.uid)["why"], _have(f, W)], ["", 0], "再放进去")
	t.eq(f.brew(&"relay", &"honey_mead")["why"], BrewBarrel.WHY_SHORT, "没酿过的没有方子")
	Support.cleanup(PREFIX)


static func run_reload(t: TestCase) -> void:
	t.begin("BREW-01 · 读档不变：封着的桶、几趟、方子都在；没用过不写；编号不撞；存不上整份退回")
	var f := _flow()
	t.check(not f.meta.canteen.to_dict().has("barrel"), "没用过：存档里没有")
	_lay(f, MIX[&"berry_wine"])
	f.brew(&"seal")
	_trips(f, 2)
	f.brew(&"open")
	_lay(f, MIX[&"frost_cider"])
	f.brew(&"seal")
	_trips(f, 3)
	var disk := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, GameFlow.load_meta_rules())
	var b := disk.canteen.barrel
	t.eq(b.to_dict(), f.meta.canteen.barrel.to_dict(), "整桶一样")
	t.eq([b.kind(), b.waited(disk), b.brewed(&"berry_wine")], [&"frost_cider", 3, true], "几趟、方子")
	t.check(disk.allocate_uid() > b.grid.items().map(func(it: ItemInstance) -> int: return it.uid).max(), "编号不撞")
	t.eq(disk.uid_count(b.grid.items()[0].uid), 1, "桶里的也数得到")
	_trips(f, 1)
	var plain := func() -> Dictionary:     # 序号计数往后走了没关系，别的逐项一样
		return JSON.parse_string(RegEx.create_from_string("\"place_seq\":\\d+").sub(JSON.stringify(f.meta.to_dict()), "\"place_seq\":0", true))
	var old: Dictionary = plain.call()
	var wall := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	DirAccess.make_dir_recursive_absolute(wall)
	t.eq(f.brew(&"open"), {"why": BrewBarrel.WHY_SAVE, "got": {}}, "存不上：没开成")
	var now: Dictionary = plain.call()
	for key in ["canteen", "warehouse", "codex", "lore", "reward_pending"]:
		t.eq(now.get(key), old.get(key), "%s 没动" % key)
	DirAccess.remove_absolute(wall)
	t.eq(f.brew(&"open")["got"]["count"], 3, "能存了：照样开出三瓶")
	Support.cleanup(PREFIX)


static func run_carry(t: TestCase) -> void:
	t.begin("BREW-01 · 每趟最多带三瓶，不分种类；出征页写原因，开局那一刻也拦")
	var f := _flow()
	var d := f.items.get_def(&"berry_wine")
	var e := f.items.get_def(&"aged_honey_mead")
	var ch := CharacterDef.new()
	t.eq([ch.carry_problem([d, d, e]), ch.carry_problem([d, d, e, e])], ["", UiText.t("brew.carry") % 3], "三瓶能带，四瓶不行")
	var chapter: ChapterDef = f.chapters.filter(func(c: ChapterDef) -> bool: return c.id == &"free_mode")[0]
	var row := func(n: int) -> Array: return range(n).map(func(i: int) -> Dictionary: return {"id": "berry_wine", "x": i, "y": 0, "rot": 0})
	t.eq([f.start_refusal(chapter, row.call(3), null), f.start_refusal(chapter, row.call(4), null) != ""], ["", true], "开局")
	Support.cleanup(PREFIX)


## 凑满六格最少要多少（[param cost]：一件 → 数）
static func _cheapest(f: GameFlow, cost: Callable) -> int:
	var best: Array = [0]
	for cells in range(1, BrewBarrel.MIN_CELLS + 1):
		var low := 1 << 30
		for id in f.items.ids(true):
			var d := f.items.get_def(id)
			if BrewBarrel.accepts(d):
				low = mini(low, int(best[maxi(0, cells - d.cell_count())]) + int(cost.call(ItemInstance.create(d, 0))))
		best.append(low)
	return best[-1]


static func run_economy(t: TestCase) -> void:
	t.begin("BREW-01 · 酿出来卖掉、炼掉都不赚：每种一桶的钱和尘，不超过最便宜的六格食材；酸酒卖 8 金")
	var f := _flow()
	var sell := func(it: ItemInstance) -> int: return MetaState.sell_price_of(it, f.sell_ratio())
	var dust := func(it: ItemInstance) -> int: return Alchemy.dust_of_one(it, Alchemy.loss(f.meta, Alchemy.load_rules()), f.items)
	var floor_sell := _cheapest(f, sell)
	var floor_dust := _cheapest(f, dust)
	t.check(floor_sell > 0 and floor_dust > 0, "六格食材最少 %d 金、%d 尘" % [floor_sell, floor_dust])
	for k in BrewBarrel.KINDS:
		for id: StringName in [k, BrewBarrel.aged_id(k)]:
			var it := ItemInstance.create(f.items.get_def(id), 0)
			var n := 1 if k == BrewBarrel.SOUR else 3
			t.check(int(sell.call(it)) * n <= floor_sell, "%s 一桶卖 %d" % [id, int(sell.call(it)) * n])
			t.check(int(dust.call(it)) * n <= floor_dust, "%s 一桶炼 %d" % [id, int(dust.call(it)) * n])
			t.eq([it.def.cell_count(), it.def.has_tag(&"remedy"), it.def.is_no_random_source(), it.def.description], [1, true, true, ""], "%s 的数据" % id)
	t.eq(sell.call(ItemInstance.create(f.items.get_def(BrewBarrel.SOUR), 0)), 8, "酸酒 8 金")
	Support.cleanup(PREFIX)


#region 战斗里
static func _stacks(r: BattleResult, name: StringName, side: int, buff: StringName) -> Array:
	return r.log.filter(func(e: BattleEvent) -> bool: return e.name == name and e.side == side and e.get_name(&"buff") == buff)


static func run_effects(t: TestCase) -> void:
	t.begin("BREW-01、BREW-02 · 七种喝下去各有各的用处，陈酿多四成")
	var db := U1._db()
	var swings := func(id: StringName) -> int:
		var rows := [[&"greatsword", Vector2i(0, 0)]]
		if id != O:
			rows.append([id, Vector2i(7, 5)])
		var me := H._kit(db, rows, 100000.0, 12.0, 0.0)
		return H._fires(U1._fight(me, U1._dummy(), 14.0), me, &"greatsword").size()
	t.check(swings.call(O) < swings.call(&"berry_wine"), "浆果酒：耐力多了，多挥几下（%d → %d）" % [swings.call(O), swings.call(&"berry_wine")])
	for row: Array in [["wine_warmth", 3.0, 12.0], ["aged_wine_warmth", 4.2, 17.0]]:
		var b := ReactionResolver.mark_buff(StringName(row[0]))
		t.eq([b.duration_sec, b.mods[0].stat, b.mods[0].amount, b.mods[1].stat, b.mods[1].amount], [15.0, &"regen_stamina", row[1], &"haste", row[2]], "%s" % row[0])
	for row: Array in [[&"mushroom_brew", 2, 36.0, 20.0], [&"aged_mushroom_brew", 3, 50.0, 28.0]]:
		var me := H._kit(db, [[row[0], Vector2i(0, 0)]], 500.0)
		t.eq(StatMath.to_float(me.max_hp), 500.0 + float(row[2]), "%s：生命上限" % row[0])
		var both := H._kit(db, [[&"mushroom_brew", Vector2i(0, 0)], [&"aged_mushroom_brew", Vector2i(1, 0)]], 500.0)
		t.check(StatMath.to_float(both.max_hp) in [536.0, 550.0], "带两瓶只算一瓶的上限（%s）" % StatMath.to_float(both.max_hp))
		t.eq(db.get_def(row[0]).combat.rules[0].effects[1].amount, row[3], "挡一次回多少")
		var r := U1._fight(me, H._kit(db, [[&"poisoned_knife", Vector2i(0, 0)]]), 20.0)
		var took := _stacks(r, BattleEvent.STATUS_UNSTACKED, 0, &"poison").filter(func(e: BattleEvent) -> bool: return String(e.payload.get("reason", "")) == "removed")
		t.eq(took.size(), row[1], "%s：挡掉 %d 次毒" % row.slice(0, 2))
		t.eq(took[0].get_int(&"stacks"), 0, "一层不剩")
	var healed := func(ids: Array) -> float:
		var rows := [[&"salve", Vector2i(0, 0)]]
		for i in ids.size():
			rows.append([ids[i], Vector2i(i, 5)])
		var r := U1._fight(H._kit(db, rows, 200.0), H._kit(db, [[&"shortsword", Vector2i(0, 0)]]), 30.0)
		var sum := 0
		for e: BattleEvent in r.log:
			if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.get_name(&"key") == BattleStats.RES_HP and e.get_int(&"delta") > 0:
				sum += e.get_int(&"delta")
		return StatMath.to_float(sum)
	var plain: float = healed.call([])
	for row: Array in [[&"honey_mead", 6.0, 40], [&"aged_honey_mead", 8.0, 56]]:
		var d := db.get_def(row[0])
		var b := ReactionResolver.mark_buff(StringName(String(row[0]).replace("honey_mead", "mead_balm")))
		t.eq([d.combat.rules[1].effects[0].amount, b.heal_boost], [row[1], row[2]], "%s 的数" % row[0])
		var drip := healed.call([row[0]]) as float
		t.check(drip > plain * (1.0 + int(row[2]) / 100.0), "%s：伤药多了，自己还慢慢回（%s → %s）" % [row[0], plain, drip])
	t.check(is_equal_approx(healed.call([&"sour_failure"]), plain + 10.0) and is_equal_approx(healed.call([&"aged_sour_failure"]), plain + 14.0), "酸酒回 10、陈的 14")
	for row: Array in [[&"smoked_stout", 60.0], [&"aged_smoked_stout", 84.0]]:
		var me := H._kit(db, [[&"shortsword", Vector2i(0, 0)], [row[0], Vector2i(7, 5)]])
		var bare := H._kit(db, [[&"shortsword", Vector2i(0, 0)]])
		var r := U1._fight(me, U1._dummy(), 10.0)
		var gain := U1._effect(r, "change_resource").filter(func(e: BattleEvent) -> bool: return e.get_name(&"key") == BattleStats.RES_ARMOR)
		t.eq([gain.size(), StatMath.to_float(gain[0].get_int(&"amount"))], [1, row[1]], "%s：护甲" % row[0])
		var slow := H._fires(r, me, &"shortsword")
		var fast := H._fires(U1._fight(bare, U1._dummy(), 10.0), bare, &"shortsword")
		t.check(float(slow[1]) > float(fast[1]), "头几下慢（%s / %s）" % [slow[1], fast[1]])
		var late := func(a: Array) -> float: return float(a[-1]) - float(a[-2])
		t.check(absf(late.call(slow) - late.call(fast)) < 0.01, "五秒以后一样快")
	for row: Array in [[&"herb_bitters", 2.8, 3], [&"aged_herb_bitters", 2.8, 4]]:
		var r := U1._fight(H._kit(db, [[row[0], Vector2i(0, 0)]]), H._kit(db, [[&"poisoned_knife", Vector2i(0, 0)]]), 20.0)
		var took := _stacks(r, BattleEvent.STATUS_UNSTACKED, 0, &"poison").filter(func(e: BattleEvent) -> bool: return String(e.payload.get("reason", "")) == "removed")
		t.check(took.size() >= 2 and took.all(func(e: BattleEvent) -> bool: return e.get_int(&"delta") == -row[2] or (e.get_int(&"delta") < 0 and e.get_int(&"stacks") == 0)), "%s：一次最多 %d 层" % [row[0], row[2]])
		t.check(absf(H._sec(took[1].time) - H._sec(took[0].time) - float(row[1])) < 0.05, "隔 %s 秒" % row[1])
		var heals := func(res: BattleResult) -> Array: return U1._effect(res, "change_resource").filter(func(e: BattleEvent) -> bool: return e.side == 0 and e.get_name(&"key") == BattleStats.RES_HP).map(func(e: BattleEvent) -> float: return StatMath.to_float(e.get_int(&"amount")))
		var sick: Array = heals.call(U1._fight(H._kit(db, [[row[0], Vector2i(0, 0)]]), H._kit(db, [[&"poisoned_knife", Vector2i(0, 0)]]), 9.0))
		var well: Array = heals.call(U1._fight(H._kit(db, [[row[0], Vector2i(0, 0)]]), H._kit(db, [[&"shortsword", Vector2i(0, 0)]]), 9.0))
		t.check(sick.size() >= 3 and sick.all(func(v: float) -> bool: return v == 10.0), "有减益：去一层回 10（%s）" % [sick])
		t.check(well.size() >= 3 and well.all(func(v: float) -> bool: return v == 5.0), "没有减益：回 5（%s）" % [well])
	for row: Array in [[&"frost_cider", 3, 9.0], [&"aged_frost_cider", 4, 13.0]]:
		var r := U1._fight(H._kit(db, [[row[0], Vector2i(0, 0)]]), U1._dummy(), 40.0)
		var cold := _stacks(r, BattleEvent.STATUS_STACKED, 1, &"chill")
		t.eq(cold.map(func(e: BattleEvent) -> Array: return [H._sec(e.time), e.get_int(&"delta")]), [[5.0, row[1]], [10.0, row[1]], [15.0, row[1]], [20.0, row[1]]], "%s：每五秒一次，共四次" % row[0])
		var numb := String(row[0]).replace("frost_cider", "cider_numb")
		t.eq(_stacks(r, BattleEvent.STATUS_STACKED, 1, StringName(numb)).size(), 1, "开战就冻手")
		var b := ReactionResolver.mark_buff(StringName(numb))
		t.eq([b.duration_sec, b.is_debuff, b.mods[0].stat, b.mods[0].amount], [15.0, true, &"haste", -float(row[2])], "15 秒内出手慢 %d%%" % row[2])


static func run_drunk(t: TestCase) -> void:
	t.begin("BREW-01 · 同一种一场只喝一瓶（陈的也算同一种），不同的各喝各的；打完喝掉的没了，剩下的还在")
	var c := CS._content()
	var s := CS._start(c, null)
	if s == null:
		t.check(false, "开不了局")
		return
	var board := GridInventory.new(Vector2i(6, 4), 1, true)
	U1._put(board, c.items, &"bag_small", Vector2i(0, 0))
	var one := U1._put(board, c.items, &"berry_wine", Vector2i(0, 0))
	var two := U1._put(board, c.items, &"aged_berry_wine", Vector2i(1, 0))
	var sour := U1._put(board, c.items, &"sour_failure", Vector2i(0, 1))
	s.board = board
	var spec := s.compile_player()
	t.eq(Brews.drunk(spec).size(), 2, "这一场喝两瓶")
	var node := CS._battle_node(s)
	s.events.last_battle = {"player": spec, "node": node.id}
	s.events.battle_finished.emit(node, BattleResult.new(), true)
	t.eq([int(board.has_item(one.uid)) + int(board.has_item(two.uid)), board.has_item(sour.uid)], [1, false], "浆果酒剩一瓶")
	s.events.last_battle = {"player": s.compile_player(), "node": node.id}
	s.events.battle_finished.emit(node, BattleResult.new(), true)
	t.eq([board.has_item(one.uid), board.has_item(two.uid)], [false, false], "下一场喝第二瓶")
	t.check(Glossary.strip_bbcode(str(ItemTooltip.describe_full(sour, null))).contains(UiText.t("brew.drinks")), "提示写每场一瓶")
#endregion
