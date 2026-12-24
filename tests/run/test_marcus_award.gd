## MARCUS-03（docs/collaboration/推进/发布/2026-12-23-内容第六批.md#marcus-03）：马库斯授勋路线五张牌 ——
## 旗手、论功行赏、纵横战阵、各尽其才、军械保养，以及道具的【主属性】。走真实开局（GameFlow），军功按 HonorModule 的胜利信号记
extends RefCounted

const C256 := preload("res://tests/run/test_characters_256.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const Support := preload("res://tests/run/flow_support.gd")
const InvPanel := preload("res://ui/game/inventory_panel.gd")
const PREFIX := "m03"

const BANNER := "card_marcus_banner"
const MERIT := "card_marcus_merit"
const CROSS := "card_marcus_cross"
const EACH := "card_marcus_each"
const UPKEEP := "card_marcus_upkeep"


## 马库斯开局，清掉随身之物以外的东西，铺满小包（军功牌所在那块 2×2 不铺），军功牌留在 (3, 2)
static func _board(c: TestSupport.Content, prefix: String = PREFIX) -> GameFlow:
	var f := C256._flow(c, &"marcus", prefix)
	if f == null:
		return null
	var run := f.run
	for inst in run.board.items().duplicate():
		if not (inst as ItemInstance).is_pinned():
			run.board.remove((inst as ItemInstance).uid)
	for y in [0, 2, 4]:
		for x in [0, 2, 4, 6]:
			if Vector2i(x, y) == Vector2i(2, 2):
				continue
			run.board.place(ItemInstance.create(c.items.get_def(&"bag_small")), Vector2i(x, y), 0)
	return f


static func _put(c: TestSupport.Content, run: RunState, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var it := ItemInstance.create(c.items.get_def(id))
	return it if run.board.place(it, at, rot) else null


static func _take(run: RunState, card: String, n: int = 1) -> void:
	LevelModule.of(run).taken[card] = n


static func _win(run: RunState, type: String = "battle", won: bool = true) -> void:
	run.events.last_battle = {"type": type}
	run.events.battle_finished.emit(CS._battle_node(run), null, won)


static func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.02


static func run_primary(t: TestCase) -> void:
	t.begin("MARCUS-03 · 主属性：武器 = 直接伤害，盾 = 格挡；纱布、蛮族的项链明确不可授勋；其余没有主属性")
	var c := C256._content()
	t.eq(MarcusAward.primary_of(c.items.get_def(&"battle_axe")), BattleStats.DAMAGE, "战斧：直接伤害")
	t.eq(MarcusAward.primary_of(c.items.get_def(&"round_shield")), BattleStats.BLOCK, "圆盾：格挡")
	t.eq(c.items.get_def(&"bandage").primary_stat, MarcusAward.NONE, "纱布写明 none")
	t.eq(c.items.get_def(&"barbarian_necklace").primary_stat, MarcusAward.NONE, "蛮族的项链写明 none")
	t.eq(MarcusAward.primary_of(c.items.get_def(&"bandage")), &"", "纱布不可授勋")
	t.eq(MarcusAward.primary_of(c.items.get_def(&"barbarian_necklace")), &"", "项链不可授勋")
	t.eq(MarcusAward.primary_of(c.items.get_def(&"chain_mail")), &"", "防具这次不开")
	t.check(not MarcusAward.eligible(c.items.get_def(&"round_shield"), 0), "没有各尽其才：盾不能授勋")
	t.check(MarcusAward.eligible(c.items.get_def(&"round_shield"), 1), "有各尽其才：盾能授勋")

	t.begin("MARCUS-03 · 五张牌：只有马库斯能拿；三张质变；没拿旗手看不到各尽其才")
	var f := _board(c)
	if f == null:
		t.check(false, "开不了局")
		return
	var lv := LevelModule.of(f.run)
	var r := lv.rules()
	for id in [BANNER, MERIT, CROSS]:
		t.check(r.is_qual(StringName(id)), "%s 是质变" % id)
	for id in [EACH, UPKEEP]:
		t.check(not r.is_qual(StringName(id)), "%s 是普通专属" % id)
	for id in [BANNER, MERIT, CROSS, UPKEEP]:
		t.check(lv.eligible(StringName(id)), "马库斯能出 %s" % id)
	t.check(not lv.eligible(&"card_marcus_each"), "没拿旗手：各尽其才不出")
	_take(f.run, MERIT)
	t.check(not lv.eligible(&"card_marcus_each"), "只拿论功行赏：各尽其才也不出")
	_take(f.run, BANNER)
	t.check(lv.eligible(&"card_marcus_each"), "拿了旗手：各尽其才能出")
	_take(f.run, EACH, 3)
	t.check(lv.eligible(&"card_marcus_each"), "各尽其才可以重复选")
	var g := C256._flow(c, &"brutus", "m03b")
	if g != null:
		var lb := LevelModule.of(g.run)
		for id in [BANNER, MERIT, CROSS, EACH, UPKEEP]:
			t.check(not lb.eligible(StringName(id)), "布鲁图斯拿不到 %s" % id)
	Support.cleanup(PREFIX)
	Support.cleanup("m03b")


static func run_banner(t: TestCase) -> void:
	t.begin("MARCUS-03 · 旗手：授勋位（正上方一格）那把武器主属性 +10／15／20／25／30%；挪走立即撤销")
	var c := C256._content()
	var f := _board(c)
	if f == null:
		t.check(false, "开不了局")
		return
	var run := f.run
	var pin := C256._phalera(run)
	t.eq(MarcusAward.slot_cell(run), Vector2i(3, 1), "授勋位在 (3, 1)")
	var knife := _put(c, run, &"knife", Vector2i(3, 0))
	t.not_null(knife, "刀竖放在 (3, 0)，下端压着授勋位")
	t.eq(MarcusAward.slot_item(run), knife, "授勋位上是这把刀")
	var base := C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	t.check(not MarcusAward.shows_slot(run), "没拿牌：摆放时不标授勋位")
	_take(run, BANNER)
	t.check(MarcusAward.shows_slot(run), "拿了旗手：摆放时标出授勋位")
	var got := C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	t.check(_near(got, base * 1.10), "铜：+10%%（%.2f → %.2f）" % [base, got])
	GrowthProfile.add_honor(pin, 3)
	got = C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	t.check(_near(got, base * 1.20), "银：圈 +5%% 和旗手 +15%% 同一乘区相加 = +20%%（%.2f）" % got)
	GrowthProfile.add_honor(pin, 22)
	t.eq(GrowthProfile.stage_of(pin), 4, "桂冠")
	got = C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	t.check(_near(got, base * 1.50), "桂冠：圈 +20%% 和旗手 +30%% = +50%%（%.2f）" % got)
	t.check(InventoryService.move(run.board, knife.uid, run.board, Vector2i(0, 0)), "刀挪到角上")
	got = C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	t.check(_near(got, base), "离开授勋位与圈：回到原值（%.2f）" % got)

	t.begin("MARCUS-03 · 旗手 + 各尽其才：盾在授勋位上加格挡；没有各尽其才不加；复选每次再 +5 个百分点")
	run.board.remove(knife.uid)
	var g := _board(c, "m03s")
	var shield := _put(c, run, &"round_shield", Vector2i(2, 0))
	t.not_null(shield, "圆盾放在 (2, 0)，右下格压着授勋位")
	t.eq(MarcusAward.slot_item(run), shield, "授勋位上是圆盾")
	var plain := _put(c, g.run, &"round_shield", Vector2i(2, 0))
	var b0 := C256._stat_of(g.run, plain.uid, BattleStats.BLOCK)
	var b := C256._stat_of(run, shield.uid, BattleStats.BLOCK)
	t.check(_near(b, b0), "只有旗手：盾不加（%.2f / %.2f）" % [b0, b])
	_take(run, EACH, 1)
	b = C256._stat_of(run, shield.uid, BattleStats.BLOCK)
	t.check(_near(b, b0 * 1.30), "桂冠 + 各尽其才一选：格挡 +30%%（%.2f → %.2f）" % [b0, b])
	_take(run, EACH, 3)
	b = C256._stat_of(run, shield.uid, BattleStats.BLOCK)
	t.check(_near(b, b0 * 1.40), "各尽其才三选：+30 + 5 × 2 = +40%%（%.2f）" % b)
	Support.cleanup(PREFIX)
	Support.cleanup("m03s")


static func run_merit(t: TestCase) -> void:
	t.begin("MARCUS-03 · 论功行赏单拿：晋阶那一场授勋位的武器留下一半幅度；跟着实例走，挪位保留，同名换件不继承")
	var c := C256._content()
	var f := _board(c)
	if f == null:
		t.check(false, "开不了局")
		return
	var run := f.run
	var pin := C256._phalera(run)
	_take(run, MERIT)
	var knife := _put(c, run, &"knife", Vector2i(3, 0))
	var base := C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	_win(run, "elite")
	t.eq(GrowthProfile.stage_of(pin), 1, "精英 +3：银")
	t.check(is_equal_approx(MarcusAward.keep_of(knife), 7.5), "银阶留勋 7.5（%.2f）" % MarcusAward.keep_of(knife))
	t.check(InventoryService.move(run.board, knife.uid, run.board, Vector2i(0, 0)), "刀挪走")
	var got := C256._stat_of(run, knife.uid, BattleStats.DAMAGE)
	t.check(_near(got, base * 1.075), "挪到别处：留勋照算 +7.5%%（%.2f）" % got)
	var twin := _put(c, run, &"knife", Vector2i(3, 0))
	t.eq(MarcusAward.keep_of(twin), 0.0, "同名的新刀放上授勋位：不继承")
	_win(run)
	t.eq(MarcusAward.keep_of(twin), 0.0, "没晋阶、也没欠账：不给")
	t.check(is_equal_approx(MarcusAward.keep_of(knife), 7.5), "旧刀不变")

	t.begin("MARCUS-03 · 论功行赏：授勋位空着时这一阶入队，之后胜利补发最早一笔，不丢不重")
	run.board.remove(twin.uid)
	_win(run, "core")     # 4 + 1 + 5 = 10：金，授勋位空着
	t.eq(GrowthProfile.stage_of(pin), 2, "核心 +5：金")
	t.eq(MarcusAward.queue_of(run), [2] as Array[int], "金阶入队")
	_win(run, "battle", false)
	t.eq(MarcusAward.queue_of(run), [2] as Array[int], "输了不推进")
	_win(run)
	t.eq(MarcusAward.queue_of(run), [2] as Array[int], "授勋位还空着：不发")
	t.check(InventoryService.move(run.board, knife.uid, run.board, Vector2i(3, 0)), "旧刀回授勋位")
	t.check(f.save(), "补发前存档")
	var f2 := Support.flow(c, PREFIX, 0.0, null, true)
	t.check(f2.continue_run(), "读档")
	var run2 := f2.run
	t.eq(MarcusAward.queue_of(run2), [2] as Array[int], "读回来：队列还在")
	var k2 := MarcusAward.slot_item(run2)
	t.check(k2 != null and is_equal_approx(MarcusAward.keep_of(k2), 7.5), "读回来：留勋 7.5")
	t.check(str(ItemTooltip.describe_full(k2, run2.board)).contains("留勋："), "刀的悬浮窗写留勋 +7.5%")
	t.eq(MarcusAward.owed_names(C256._phalera(run2)), "金", "军功牌写还欠金阶")
	_win(run2)
	t.check(k2 != null and is_equal_approx(MarcusAward.keep_of(k2), 17.5), "下一胜补发金阶 10：累计 17.5（%.2f）" % MarcusAward.keep_of(k2))
	t.eq(MarcusAward.queue_of(run2), [] as Array[int], "队列清空")
	_win(run2)
	t.check(is_equal_approx(MarcusAward.keep_of(k2), 17.5), "再赢不重复发")
	var got2 := C256._stat_of(run2, k2.uid, BattleStats.DAMAGE)
	t.check(_near(got2, base * (1.0 + 0.10 + 0.175)), "金阶圈 +10%% 与留勋 +17.5%% 相加（%.2f）" % got2)

	t.begin("MARCUS-03 · 同场晋阶：先发本次，再补一笔旧记录（设计稿例：欠银、升鎏金 = 12.5 + 7.5）")
	var g := _board(c, "m03m")
	var rg := g.run
	var pg := C256._phalera(rg)
	_take(rg, MERIT)
	_win(rg, "elite")     # 银，空位
	GrowthProfile.add_honor(pg, 11)     # 14：金（不经胜利，金阶不算本卡跨过的）
	MarcusAward.phalera_of(rg).state[MarcusAward.SEEN_KEY] = 2
	t.eq(MarcusAward.queue_of(rg), [1] as Array[int], "欠银阶")
	var axe := _put(c, rg, &"knife", Vector2i(3, 0))
	_win(rg)     # 15：鎏金
	t.eq(GrowthProfile.stage_of(pg), 3, "鎏金")
	t.check(is_equal_approx(MarcusAward.keep_of(axe), 20.0), "本场留 12.5 + 7.5 = 20（%.2f）" % MarcusAward.keep_of(axe))
	t.eq(MarcusAward.queue_of(rg), [] as Array[int], "队列清空")

	t.begin("MARCUS-03 · 晚选：拿牌时已跨过的阶入队，之后每胜补发最早一笔（金阶晚选：7.5 再 10）")
	var h := _board(c, "m03l")
	var rh := h.run
	var ph := C256._phalera(rh)
	_win(rh, "elite")
	_win(rh, "core")
	t.eq(GrowthProfile.stage_of(ph), 2, "没拿牌时已到金")
	var lk := _put(c, rh, &"knife", Vector2i(3, 0))
	t.eq(MarcusAward.keep_of(lk), 0.0, "没拿牌：不留勋")
	_take(rh, MERIT)
	_win(rh)
	t.check(is_equal_approx(MarcusAward.keep_of(lk), 7.5), "晚选后第一胜补银 7.5（%.2f）" % MarcusAward.keep_of(lk))
	_win(rh)
	t.check(is_equal_approx(MarcusAward.keep_of(lk), 17.5), "第二胜补金 10（%.2f）" % MarcusAward.keep_of(lk))
	_win(rh)
	t.check(is_equal_approx(MarcusAward.keep_of(lk), 17.5), "补完不再发")

	t.begin("MARCUS-03 · 各尽其才后非武器也能留勋：按该阶含复选的幅度取半；只拿论功行赏时盾不留")
	var s := _board(c, "m03n")
	var rs := s.run
	_take(rs, MERIT)
	var sh := _put(c, rs, &"round_shield", Vector2i(2, 0))
	_win(rs, "elite")
	t.eq(MarcusAward.keep_of(sh), 0.0, "没有各尽其才：盾不留，银阶入队")
	t.eq(MarcusAward.queue_of(rs), [1] as Array[int], "银阶入队")
	_take(rs, BANNER)
	_take(rs, EACH, 2)
	_win(rs)
	t.check(is_equal_approx(MarcusAward.keep_of(sh), 10.0), "补银：(15 + 5) / 2 = 10（%.2f）" % MarcusAward.keep_of(sh))

	t.begin("MARCUS-03 · 回基地：留勋与补发记录摘掉")
	var inst := ItemInstance.create(c.items.get_def(&"knife"))
	inst.state[MarcusAward.KEEP_KEY] = 7.5
	inst.state[MarcusAward.SEEN_KEY] = 2
	inst.state[MarcusAward.QUEUE_KEY] = [1]
	inst.close_run()
	t.check(not inst.state.has(MarcusAward.KEEP_KEY) and not inst.state.has(MarcusAward.SEEN_KEY) and not inst.state.has(MarcusAward.QUEUE_KEY), "三项都摘掉")
	for p in [PREFIX, "m03m", "m03l", "m03n"]:
		Support.cleanup(p)


static func run_cross(t: TestCase) -> void:
	t.begin("MARCUS-03 · 纵横战阵：同行同列到棋盘边的武器拿当前圈加成一半；在原圈里的照原圈（取高）；铜阶没有")
	var c := C256._content()
	var f := _board(c)
	var g := _board(c, "m03c")
	if f == null or g == null:
		t.check(false, "开不了局")
		return
	var run := f.run
	var pin := C256._phalera(run)
	var inner := _put(c, run, &"knife", Vector2i(4, 2))     # 牌右边：圈里
	var outer := _put(c, run, &"knife", Vector2i(6, 2))     # 同一行隔两格：圈外
	var off := _put(c, run, &"knife", Vector2i(6, 4))     # 不在行列上
	var ref := _put(c, g.run, &"knife", Vector2i(6, 4))
	t.check(inner != null and outer != null and off != null and ref != null, "摆好")
	var base := C256._stat_of(g.run, ref.uid, BattleStats.DAMAGE)
	_take(run, CROSS)
	t.check(_near(C256._stat_of(run, outer.uid, BattleStats.DAMAGE), base), "铜：线上没有加成")
	GrowthProfile.add_honor(pin, 8)
	t.eq(GrowthProfile.stage_of(pin), 2, "金")
	t.eq(MarcusAward.cross_uids(run), [outer.uid] as Array[int], "线上圈外只有那一把")
	t.check(_near(C256._stat_of(run, outer.uid, BattleStats.DAMAGE), base * 1.05), "金：线上 +5%")
	t.check(_near(C256._stat_of(run, inner.uid, BattleStats.DAMAGE), base * 1.10), "圈里 +10%（不叠线上那份）")
	t.check(_near(C256._stat_of(run, off.uid, BattleStats.DAMAGE), base), "不在行列上：不加")
	var cost := C256._cost_factor(run, outer.uid)
	t.check(_near(cost, C256._cost_factor(g.run, ref.uid) * 0.95), "线上耗耐 −5%%（%.3f）" % cost)
	LevelModule.of(run).taken.erase(CROSS)
	t.check(_near(C256._stat_of(run, outer.uid, BattleStats.DAMAGE), base), "没有这张牌：线上不加")
	Support.cleanup(PREFIX)
	Support.cleanup("m03c")


static func run_upkeep(t: TestCase) -> void:
	t.begin("MARCUS-03 · 军械保养：每种不同的武器或盾，所有装备主属性 +1.6%（每选每种再 +1.6）；同名只算一次；非装备不受益")
	var c := C256._content()
	var f := _board(c)
	var g := _board(c, "m03u")
	if f == null or g == null:
		t.check(false, "开不了局")
		return
	var run := f.run
	var k1 := _put(c, run, &"knife", Vector2i(0, 0))
	var k2 := _put(c, run, &"knife", Vector2i(1, 0))
	var sh := _put(c, run, &"round_shield", Vector2i(6, 4))
	var ref := _put(c, g.run, &"knife", Vector2i(0, 0))
	var rsh := _put(c, g.run, &"round_shield", Vector2i(6, 4))
	t.check(k1 != null and k2 != null and sh != null and ref != null and rsh != null, "两把同名刀 + 一面圆盾")
	var base := C256._stat_of(g.run, ref.uid, BattleStats.DAMAGE)
	var b0 := C256._stat_of(g.run, rsh.uid, BattleStats.BLOCK)
	_take(run, UPKEEP)
	t.check(_near(C256._stat_of(run, k1.uid, BattleStats.DAMAGE), base * 1.032), "两种（刀、圆盾）：刀 +3.2%")
	t.check(_near(C256._stat_of(run, k2.uid, BattleStats.DAMAGE), base * 1.032), "同名第二把也是 +3.2%")
	t.check(_near(C256._stat_of(run, sh.uid, BattleStats.BLOCK), b0 * 1.032), "盾的格挡 +3.2%")
	_take(run, UPKEEP, 2)
	t.check(_near(C256._stat_of(run, k1.uid, BattleStats.DAMAGE), base * 1.064), "两选：每种 +3.2，共 +6.4%")
	run.board.remove(sh.uid)
	t.check(_near(C256._stat_of(run, k1.uid, BattleStats.DAMAGE), base * 1.032), "拿掉盾只剩一种：+3.2%")
	Support.cleanup(PREFIX)
	Support.cleanup("m03u")


static func run_slot_mark(t: TestCase) -> void:
	t.begin("MARCUS-03 · 摆放时看得出授勋位：马库斯的背包面板接上授勋位，拿了旗手或论功行赏才描；军功牌挪了跟着走")
	var c := C256._content()
	var f := _board(c)
	if f == null:
		t.check(false, "开不了局")
		return
	var run := f.run
	var panel = InvPanel.new()
	panel.setup(run, null)
	var view: InventoryView = panel.board_view
	t.not_null(view, "面板有棋盘")
	if view == null:
		panel.free()
		return
	t.eq(view.award_cell(), Vector2i(-1, -1), "没拿牌：不描")
	_take(run, MERIT)
	t.eq(view.award_cell(), Vector2i(3, 1), "拿了论功行赏：描 (3, 1)")
	t.check(InventoryService.move(run.board, C256._phalera(run).uid, run.board, Vector2i(5, 3)), "军功牌挪到 (5, 3)")
	t.eq(view.award_cell(), Vector2i(5, 2), "授勋位跟着到 (5, 2)")
	var pin := C256._phalera(run)
	t.check(view.shows_side(pin.def), "拿了牌：军功牌上画箭头")
	run.board.remove(pin.uid)
	t.check(run.board.place(pin, Vector2i(5, 3), 3), "军功牌转朝左")
	t.eq(view.award_cell(), Vector2i(4, 3), "授勋位跟着到左边")
	run.board.remove(pin.uid)
	run.board.place(pin, Vector2i(5, 3), 0)
	t.check(InventoryService.move(run.board, C256._phalera(run).uid, run.board, Vector2i(5, 0)), "军功牌挪到顶行")
	t.eq(view.award_cell(), Vector2i(-1, -1), "顶行上方出界：不描")
	panel.free()
	var g := C256._flow(c, &"brutus", "m03p")
	if g != null:
		var other = InvPanel.new()
		other.setup(g.run, null)
		t.check(other.board_view != null and not other.board_view.award_slot.is_valid(), "别的角色不接")
		other.free()
	Support.cleanup(PREFIX)
	Support.cleanup("m03p")
