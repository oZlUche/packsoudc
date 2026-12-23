## GEAR-01：新地图材料打出来的七件装备 —— 从撤离带回材料、铁匠铺打造，到摆上棋盘开战；摆法条件、每第三下穿格挡、单面盾加格挡；造价不赚钱
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")

## 产物 → 要先带回过的那样材料
const MADE := {
	"crab_shield": "crab_shell", "pincer_shears": "crab_pincer", "ram_horn_bow": "ram_horn", "struck_staff": "struck_timber",
	"swift_darts": "swift_beak", "spore_sachet": "spore_sac", "storm_maul": "storm_core",
}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _board(db: ItemDatabase, kit: Array) -> GridInventory:
	var g := GridInventory.new(Vector2i(8, 5), 1, false)
	for row: Array in kit:
		var it := ItemInstance.create(db.get_def(StringName(String(row[0]))))
		if not (g.try_add(it, true) if row[1] == null else g.place(it, row[1], 0)):
			push_error("摆不下 %s" % row[0])
	return g


static func _near(t: TestCase, got: float, want: float, eps: float, msg: String) -> void:
	t.check(absf(got - want) <= eps, "%s（要 %.2f，得 %.2f）" % [msg, want, got])


static func _find(g: GridInventory, id: String) -> ItemInstance:
	for raw in g.items():
		if String((raw as ItemInstance).def.id) == id:
			return raw as ItemInstance
	return null


static func _damage(g: GridInventory, id: String) -> float:
	var uid := _find(g, id).uid
	for it in BattleCompiler.compile_board(g).items:
		if it.source_uid == uid:
			return StatMath.to_float(it.stats.total_of(&"damage"))
	return -1.0


## 打一场：[param foe_kit] 是对手的棋盘；两边血都很厚，看得到足够多下
static func _fight(mine: GridInventory, theirs: GridInventory, my_hp: float = 4000.0, foe_hp: float = 4000.0) -> BattleContext:
	var a := BattleCompiler.compile_board(mine)
	a.max_hp = StatMath.from_float(my_hp)
	var b := BattleCompiler.compile_board(theirs)
	b.max_hp = StatMath.from_float(foe_hp)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	BattleSim.run_context(ctx)
	return ctx


## [param uid] 打到 [param side] 身上的伤害事件
static func _hits(ctx: BattleContext, side: int, uid: int) -> Array:
	return ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == side and e.get_int(&"uid") == uid)


static func run_walk_all_seven(t: TestCase) -> void:
	t.begin("GEAR-01 · 七件各走一遍：没带回过材料看不到配方；撤离带回来就出现；凑齐能打；摆上棋盘开战会出手")
	for out: String in MADE:
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		U._ready(f)
		f.meta.facility_levels[Smithy.ID] = 3
		var rec := SmithRecipeDef.find(f.smith_recipes, StringName("smith_" + out))
		t.not_null(rec, "%s 有配方" % out)
		if rec == null:
			continue
		var key := String(MADE[out])
		t.check(not Smithy.revealed(f.meta, rec), "%s：没带回过 %s，配方不出现" % [out, key])
		t.check(Smithy.can_forge(f.meta, rec, f.items) == Smithy.need_tech_text(rec, f.meta), "%s：硬打也不行，说要先带回什么" % out)
		var res := RunResult.new()
		res.outcome = &"extracted"
		res.run_id = "gear01_" + out
		res.extracted_found = [key] as Array[String]
		f.meta.absorb(res)
		t.check(Smithy.revealed(f.meta, rec), "%s：带回过一次 %s，配方出现了" % [out, key])
		t.eq(f.forge(rec.id), UiText.t("smithy.missing"), "%s：材料没凑齐，打不了" % out)
		for id in rec.inputs:
			for i in int(rec.inputs[id]):
				f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(StringName(String(id))), f.meta.allocate_uid()), true)
		var funds := f.meta.funds
		t.eq(f.forge(rec.id), "", "%s：打出来了" % out)
		t.eq(funds - f.meta.funds, rec.funds, "%s：扣了 %d 灰币" % [out, rec.funds])
		var made: Array = f.meta.warehouse.items().filter(func(i) -> bool: return String((i as ItemInstance).def.id) == out)
		t.eq(made.size(), 1, "%s：仓库里有一件" % out)
		if made.is_empty():
			continue
		var g := GridInventory.new(Vector2i(8, 5), 1, false)
		t.check(g.place(ItemInstance.create((made[0] as ItemInstance).def), Vector2i(2, 0), 0), "%s：摆得上棋盘" % out)
		var mine := _find(g, out)
		var ctx := _fight(g, _board(f.items, [["shortsword", Vector2i(0, 0)]]), 400.0, 400.0)
		if out == "crab_shield":
			t.check(ctx.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"block") > 0), "蟹壳盾：挡掉了伤害")
		elif out == "spore_sachet":
			t.check(ctx.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.STATUS_STACKED and e.side == 1), "孢子香囊：对方中毒了")
		else:
			t.check(not _hits(ctx, 1, mine.uid).is_empty(), "%s：打中了对方" % out)
		W178._cleanup()


static func run_bow_right_clear(t: TestCase) -> void:
	t.begin("GEAR-01 · 羊角弓：右边到棋盘边都空着 +30%；放上东西马上没有，拿走又有；左边、别的行不管")
	var db := _db()
	var base := _damage(_board(db, [["ram_horn_bow", Vector2i(2, 1)], ["swift_darts", Vector2i(5, 1)]]), "ram_horn_bow")
	var g := _board(db, [["ram_horn_bow", Vector2i(2, 1)]])
	_near(t, _damage(g, "ram_horn_bow"), base * 1.3, 0.01, "右边空着")
	var far := ItemInstance.create(db.get_def(&"swift_darts"))
	g.place(far, Vector2i(7, 1), 0)
	_near(t, _damage(g, "ram_horn_bow"), base, 0.01, "同一行最右一格放了东西：没有加成")
	g.remove(far.uid)
	_near(t, _damage(g, "ram_horn_bow"), base * 1.3, 0.01, "拿走：加成回来")
	g.place(ItemInstance.create(db.get_def(&"swift_darts")), Vector2i(0, 1), 0)
	g.place(ItemInstance.create(db.get_def(&"swift_darts")), Vector2i(6, 2), 0)
	_near(t, _damage(g, "ram_horn_bow"), base * 1.3, 0.01, "左边和下一行有东西不影响")
	_near(t, _damage(_board(db, [["ram_horn_bow", Vector2i(5, 0)]]), "ram_horn_bow"), base * 1.3, 0.01, "贴着右边缘也算空着")


static func run_maul_top_row(t: TestCase) -> void:
	t.begin("GEAR-01 · 雷殿锤：占着最上一行，每下多一份 10 点雷电；挪下来一行就没有")
	var db := _db()
	for y in [0, 1]:
		var g := _board(db, [["storm_maul", Vector2i(2, y)]])
		var hits := _hits(_fight(g, _board(db, [])), 1, _find(g, "storm_maul").uid)
		var bolts := hits.filter(func(e: BattleEvent) -> bool: return e.get_name(&"type") == &"lightning")
		t.check(hits.size() - bolts.size() >= 3, "第 %d 行：锤打中了 %d 下" % [y + 1, hits.size() - bolts.size()])
		var blows := hits.size() - bolts.size()     # 打死对方的那一下，后面不再跟雷电
		t.check(bolts.size() >= blows - 1 and bolts.size() <= blows if y == 0 else bolts.is_empty(), "第 %d 行：锤 %d 下，雷电 %d 下" % [y + 1, blows, bolts.size()])


static func run_shears_third_hit(t: TestCase) -> void:
	t.begin("GEAR-01 · 蟹钳剪：只有第 3、6、9…… 下无视格挡，别的照挡")
	var db := _db()
	var g := _board(db, [["pincer_shears", Vector2i(2, 1)]])
	var hits := _hits(_fight(g, _board(db, [["round_shield", Vector2i(0, 0)]])), 1, _find(g, "pincer_shears").uid)
	t.check(hits.size() >= 6, "打中了 %d 下" % hits.size())
	var right := true
	for i in hits.size():
		var e := hits[i] as BattleEvent
		var third := (i + 1) % 3 == 0
		right = right and e.get_bool(&"pierce_block") == third and (e.get_int(&"block") == 0) == third
	t.check(right, "每第三下格挡抵 0，其余都被挡掉一截")


static func run_crab_shield(t: TestCase) -> void:
	t.begin("GEAR-01 · 蟹壳盾：护甲第一次被打空时这面盾 +3，只一次；没有护甲就一直是 4；旁边有更高的盾时只看最高")
	var db := _db()
	var foe := _board(db, [["shortsword", Vector2i(0, 0)]])
	var shield := [["crab_shield", Vector2i(2, 1)]]
	var ctx := _fight(_board(db, shield + [["leather_armor", null]]), foe, 600.0)
	var raised := ctx.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == &"raise_block")
	t.eq(raised.size(), 1, "有护甲：加了一次")
	t.eq(int(ctx.sides[0].block_layers[0]["value"]), StatMath.from_float(7.0), "战斗结束时是 7")
	var bare := _fight(_board(db, shield), foe, 600.0)
	t.eq(int(bare.sides[0].block_layers[0]["value"]), StatMath.from_float(4.0), "没有护甲：一直是 4")
	var two := _fight(_board(db, shield + [["leather_armor", null], ["tower_shield", null]]), foe, 600.0)
	var tower := float(db.get_def(&"tower_shield").combat.base_stats["block"])
	t.eq(int(two.sides[0].block_layers[0]["value"]), StatMath.from_float(maxf(tower, 7.0)), "两面盾：只取高的那面，不相加")


static func run_staff_metal(t: TestCase) -> void:
	t.begin("GEAR-01 · 雷木杖：每贴着一件金属 +2，木头不算，没贴着不算")
	var db := _db()
	var kit := [["struck_staff", Vector2i(3, 0)]]
	var base := _damage(_board(db, kit), "struck_staff")
	t.check(base > 0.0, "光杆有伤害")
	_near(t, _damage(_board(db, kit + [["brass_gear", Vector2i(2, 0)]]), "struck_staff"), base + 2.0, 0.01, "一件金属")
	_near(t, _damage(_board(db, kit + [["brass_gear", Vector2i(2, 0)], ["brass_gear", Vector2i(4, 2)]]), "struck_staff"), base + 4.0, 0.01, "两件金属")
	_near(t, _damage(_board(db, kit + [["brass_gear", Vector2i(6, 0)], ["swift_darts", Vector2i(4, 1)]]), "struck_staff"), base, 0.01, "没贴着的金属、贴着的骨头都不算")


static func run_sachet_every_third(t: TestCase) -> void:
	t.begin("GEAR-01 · 孢子香囊：每被直接打中 3 次，对方 1 层中毒")
	var db := _db()
	var ctx := _fight(_board(db, [["spore_sachet", Vector2i(2, 1)]]), _board(db, [["shortsword", Vector2i(0, 0)]]), 300.0)
	var taken := 0
	var given := 0
	var right := true
	for e: BattleEvent in ctx.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_bool(&"direct"):
			taken += 1
		elif e.name == BattleEvent.STATUS_STACKED and e.side == 1:
			given += 1
			right = right and taken == given * 3
	t.check(given >= 2 and right, "挨了 %d 下，给了 %d 次，次次在第三下" % [taken, given])


static func run_worth(t: TestCase) -> void:
	t.begin("GEAR-01 · 造出来卖掉，不比直接卖材料赚一倍以上；算上工钱不赚")
	var db := _db()
	for out: String in MADE:
		var rec := SmithRecipeDef.find(SmithRecipeDef.load_all(), StringName("smith_" + out))
		var mats := 0
		for id in rec.inputs:
			mats += int(rec.inputs[id]) * MetaState.sell_price_of(ItemInstance.create(db.get_def(StringName(String(id)))))
		var sold := MetaState.sell_price_of(ItemInstance.create(db.get_def(StringName(out))))
		t.check(sold <= mats * 2, "%s：卖 %d，材料卖 %d" % [out, sold, mats])
		t.check(sold <= mats + rec.funds, "%s：卖 %d，材料加工钱 %d" % [out, sold, mats + rec.funds])


static func run_text(t: TestCase) -> void:
	t.begin("GEAR-01 · 说明：弓和锤的摆法条件写在道具说明里；七件都没有自带的描述文字")
	var db := _db()
	for id in ["ram_horn_bow", "storm_maul"]:
		var def := db.get_def(StringName(id))
		var text := str(ItemTooltip.describe_full(ItemInstance.create(def)))
		t.check(text.contains(UiText.t("place." + def.placement_bonuses[0].when)), "%s：%s" % [id, def.placement_bonuses[0].describe()])
	t.check(str(ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"pincer_shears")))).contains("每第 3 次命中"), "蟹钳剪写出第三下无视格挡")
	t.check(str(ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"crab_shield")))).contains("护甲归零时"), "蟹壳盾写「护甲归零时」")
	for id: String in MADE:
		t.eq(db.get_def(StringName(id)).description, "", "%s 描述留空" % id)
