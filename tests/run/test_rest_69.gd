extends RefCounted

const BrutusRoad = preload("res://core/run/brutus_road.gd")
const Roles = preload("res://core/run/role_rules.gd")

static func _breath(run: RunState) -> int:
	if run == null:
		return 0
	var lv := LevelModule.of(run)
	if lv == null:
		return 0
	return maxi(0, int(lv.god_state.get("brutus_breath", 0)))

static func _attach(run: RunState, maximum: int, current: int) -> Vitality:
	var v := Vitality.new(maximum, current)
	run.vitality = v
	v.changed.connect(func(_current, _maximum, delta, reason):
		BrutusRoad.restored(run, delta, reason)
	)
	return v

static func _new_run() -> RunState:
	var run := RunState.new()
	run.character_id = &"brutus"
	run.modules[LevelModule.ID] = LevelModule.new()
	LevelModule.of(run).taken["card_brutus_breath"] = 1
	return run

static func _new_spec() -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.baseline = StatSet.new()
	spec.max_hp = 100
	return spec

static func _armor(spec: CombatantSpec) -> int:
	return int(spec.baseline.ensure(BattleStats.MAX_ARMOR).base)

static func run_card(t: TestCase) -> void:
	t.begin("布鲁图斯 03P8 喘息")

	var run := _new_run()
	t.check(Roles.rank(run, "breath") > 0, "前置：应启用喘息")
	var v := _attach(run, 5, 2)
	t.eq(v.restore(2, &"rest"), 2, "rest 按实际恢复累计")
	t.eq(_breath(run), 2, "实际恢复 2 颗应记录 2")
	t.eq(v.restore(1, &"field_rest"), 1, "field_rest 按实际恢复累计")
	t.eq(_breath(run), 3, "连续恢复应累计为 3")

	var spec1 := _new_spec()
	var base1 := _armor(spec1)
	BrutusRoad.compile(run, spec1)
	t.eq(_armor(spec1) - base1, 30, "3 颗喘息给最大生命 30% 护甲")

	var spec2 := _new_spec()
	var base2 := _armor(spec2)
	BrutusRoad.compile(run, spec2)
	t.eq(_armor(spec2) - base2, 30, "重复预览仍应显示完整护甲")
	t.eq(_breath(run), 3, "compile 预览不得扣除记录")

	BrutusRoad.consume(run)
	t.eq(_breath(run), 0, "正式开战才消耗记录")
	var spec3 := _new_spec()
	var base3 := _armor(spec3)
	BrutusRoad.compile(run, spec3)
	t.eq(_armor(spec3) - base3, 0, "消耗后下一场预览不再给护甲")
	BrutusRoad.consume(run)
	t.eq(_breath(run), 0, "重复 consume 只保留一次消耗结果")

	var full_run := _new_run()
	var full_v := _attach(full_run, 5, 5)
	t.eq(full_v.restore(3, &"rest"), 0, "满心实际恢复量为 0")
	t.eq(_breath(full_run), 0, "满心不累计")

	var src_run := _new_run()
	var src_v := _attach(src_run, 5, 1)
	t.eq(src_v.restore(2, &"battle_reward"), 2, "其他来源确实恢复体力")
	t.eq(_breath(src_run), 0, "其他恢复来源不累计喘息")
	t.eq(src_v.restore(1, &"field_rest"), 1, "field_rest 仍正常恢复")
	t.eq(_breath(src_run), 1, "field_rest 应累计 1")
	BrutusRoad.restored(src_run, 0, &"rest")
	BrutusRoad.restored(src_run, -1, &"rest")
	BrutusRoad.restored(src_run, 2, &"other")
	t.eq(_breath(src_run), 1, "非正实际量及其他 reason 不改记录")

	var pause_run := _new_run()
	var pause_v := _attach(pause_run, 4, 1)
	t.eq(pause_v.restore(1, &"rest"), 1, "暂停前先累计 1")
	var lv_pause := LevelModule.of(pause_run)
	if lv_pause != null:
		lv_pause.paused = true
		t.eq(pause_v.restore(1, &"rest"), 1, "暂停期间体力仍实际恢复")
		t.eq(_breath(pause_run), 1, "暂停期间不积累且保留原记录")
		lv_pause.paused = false
		t.eq(pause_v.restore(1, &"field_rest"), 1, "解除暂停后继续实际恢复")
		t.eq(_breath(pause_run), 2, "解除暂停后继续累计")

	var fresh_run := _new_run()
	t.eq(_breath(fresh_run), 0, "喘息记录不得跨趟")
	for fixture: RunState in [run, full_run, src_run, pause_run, fresh_run]:
		fixture.dispose()
