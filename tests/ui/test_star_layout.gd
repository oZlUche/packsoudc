extends RefCounted

const Scene := preload("res://ui/game/star_trial.tscn")
const Snapshot := preload("res://core/inventory/star_snapshot.gd")
const Layout := preload("res://core/battle/star_layout.gd")


static func frame_layout(t: TestCase, root: Window) -> void:
	t.begin("实物布局对战与空盘保护")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.reset("fork")
	scene.selected = "A"
	scene.edit(Vector2i(0, 1))
	scene.edit(Vector2i(1, 1))
	t.check(scene.battle_layout() == null, "只有符号不能开战")
	t.eq(scene.distance._last_ids[0], "", "失败不提交")
	scene.reset("fork")
	scene.selected = "shortsword"
	scene.edit(Vector2i.ZERO)
	scene.selected = "turn"
	scene.edit(Vector2i.ZERO)
	scene.selected = "whetstone"
	scene.edit(Vector2i(3, 0))
	scene.edit(Vector2i.ZERO)
	t.eq(scene.identities.size(), 2, "冲突不留实物")
	var snap := Snapshot.capture(scene.board, scene.identities, scene.db)
	t.eq(snap.weight, ItemWeight.of(scene.db.get_def(&"shortsword")) + ItemWeight.of(scene.db.get_def(&"whetstone")), "多格只计一次")
	var spec := Layout.compile_layout(scene.db, scene.board.size, snap.entries)
	t.eq(spec.item_of(ItemInstance.PREVIEW_UID_BASE + 1).stats.total_of(BattleStats.DAMAGE), 9 * StatMath.ONE, "旋转后剑尖接石")
	var first: BattleResult = scene.battle_layout()
	t.check(first != null and scene.result.text.contains("盘面负重"), "盘面对战可达")
	scene.stone_button.button_pressed = true
	t.eq(scene.battle_layout().to_dict(), first.to_dict(), "固定开关不干扰盘面")
	scene.selected = "erase"
	scene.edit(Vector2i(3, 1))
	t.eq(scene.identities.size(), 1, "从第二格移除整件")
	var plain: BattleResult = scene.battle_layout()
	t.check(plain.duration != first.duration or plain.final != first.final, "撤石影响战局")
	scene.selected = "knife"
	scene.edit(Vector2i(1, 1))
	var pair: BattleResult = scene.battle_layout()
	var shots := pair.log.filter(func(e): return e.side == 0 and e.name == BattleEvent.ITEM_FIRED)
	t.check(shots.size() > 1 and shots[0].time < StatMath.ONE, "多武器匕首先出手")
	t.check(Layout.compile_layout(scene.db, scene.board.size, snap.entries + snap.entries) == null, "重复实例拒绝")
	scene.identities[1] = &"knife"
	t.check(Snapshot.capture(scene.board, scene.identities, scene.db).is_empty(), "错误形状拒绝")
	scene.reset("ruler")
	t.check(scene.identities.is_empty(), "换盘清除身份")
	scene.free()


static func frame_weight(t: TestCase, root: Window) -> void:
	t.begin("负重前行读取实物重量")
	var scene = Scene.instantiate()
	root.add_child(scene)
	scene.reset("fork")
	for i in 3:
		scene.selected = "B" if i == 1 else "A"
		scene.edit(Vector2i(i, 1))
	scene.selected = "knife"
	scene.edit(Vector2i(3, 2))
	var fight: BattleResult = scene.battle_layout()
	var weight := ItemWeight.of(scene.db.get_def(&"knife"))
	scene.selected = "erase"
	scene.edit(Vector2i(1, 1))
	scene.battle_layout()
	t.eq(scene.distance.locked_id(0), "AA", "成功试战后换名锁线")
	t.eq(fight.initial.sides[0].resources.armor[0], StatMath.to_int(StatMath.from_float(weight * 0.3)), "符号不计重")
	scene.free()
