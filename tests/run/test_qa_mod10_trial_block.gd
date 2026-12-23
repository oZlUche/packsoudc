## QA-Entrust-Coverage#qa-1848：试摆（[LayoutTrial]）按本趟物品构筑开关编译。
## 种子 5，孤王行囊只放一件带词条的小件；独行 × 词条效果四组合下，试摆详情 = 普通预览 = 战斗编译；
## 移动后的试摆 = 确认后的真实编译；撤销回到原值；取消不动原物与本趟开关。
extends RefCounted

const P := preload("res://tests/run/test_p04_flow.gd")
const W := preload("res://tests/run/test_mod_10_wiring.gd")
const A := W.A2
const K := W.K


static func _start(c, solo: bool, fx: bool) -> RunState:
	var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [&"lone_king_pack"] as Array[StringName], {},
		[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: {K.SOLO_BAGS: solo, K.AFFIX_EFFECTS: fx}})
	s.pick_spawn(s.map.entry_ids[0])
	return s


static func _stats(spec: CombatantSpec, uid: int) -> Dictionary:
	for it in spec.items:
		if it.source_uid == uid:
			var out := {}
			for key in it.stats.keys():
				out[key] = it.stats.total_of(key)
			return out
	return {}


static func _same(t: TestCase, got: Variant, want: Variant, msg: String) -> void:
	t.eq(JSON.stringify(got), JSON.stringify(want), msg)


## 试摆副本里另一个放得下的位置（同旋转）；找不到给 (-1, -1)
static func _spot(trial: RefCounted, inst: ItemInstance) -> Vector2i:
	for y in trial.board.size.y:
		for x in trial.board.size.x:
			var at := Vector2i(x, y)
			if at != inst.origin and trial.preview(inst.uid, at, inst.rotation) != null:
				return at
	return Vector2i(-1, -1)


static func run_four_switches(t: TestCase) -> void:
	t.begin("trial_block_four_switches")
	var c := P.Base._content()
	var seen := {}
	for solo in [true, false]:
		for fx in [true, false]:
			var tag := "solo=%s fx=%s" % [solo, fx]
			var s := _start(c, solo, fx)
			var it := W._add(s, A._affix_def(c.items).id)
			t.not_null(it, tag + " 放入")
			if it == null:
				s.dispose()
				continue
			ItemAffixes.stamp(it, A._affix_seed(c.items), "search", c.items)
			t.check(not ItemAffixes.of(it).is_empty(), tag + " 带词条")
			var snap := s.mod08.duplicate(true)
			var before := Mod08ItemHost.audit_rows(s.board)
			var preview := _stats(s.compile_player(true), it.uid)
			var final := _stats(s.compile_player(false), it.uid)
			_same(t, preview, final, tag + " 普通预览 = 战斗编译")
			var trial = P.Trial.new(s)
			_same(t, trial.original.values.get(it.uid, {}), final, tag + " 试摆详情 = 战斗编译")
			_same(t, trial.measure().values.get(it.uid, {}), final, tag + " 试摆重算 = 战斗编译")
			_same(t, Mod08ItemHost.audit_rows(s.board), before, tag + " 原物不动")
			_same(t, s.mod08, snap, tag + " 本趟开关不动")
			seen[[solo, fx]] = final.get(BattleStats.BLOCK, 0)
			print("%s 格挡 编译=%s 试摆=%s" % [tag, StatMath.to_float(int(final.get(BattleStats.BLOCK, 0))),
				StatMath.to_float(int(trial.original.values.get(it.uid, {}).get(BattleStats.BLOCK, 0)))])
			s.dispose()
	t.eq(seen.size(), 4, "四组合都测到")
	if seen.size() == 4:
		t.check(int(seen[[true, true]]) > int(seen[[false, true]]), "关独行格挡变低")
		t.check(int(seen[[true, true]]) > int(seen[[true, false]]), "关词条效果格挡变低")
		t.check(int(seen[[false, true]]) > int(seen[[false, false]]) and int(seen[[true, false]]) > int(seen[[false, false]]), "全关最低")


static func run_move_undo_cancel(t: TestCase) -> void:
	t.begin("trial_block_move_undo_cancel")
	var c := P.Base._content()
	for solo in [true, false]:
		for fx in [true, false]:
			var tag := "solo=%s fx=%s" % [solo, fx]
			var s := _start(c, solo, fx)
			var it := W._add(s, A._affix_def(c.items).id)
			t.not_null(it, tag + " 放入")
			if it == null:
				s.dispose()
				continue
			ItemAffixes.stamp(it, A._affix_seed(c.items), "search", c.items)
			var snap := s.mod08.duplicate(true)
			var before := Mod08ItemHost.audit_rows(s.board)
			var bag_solo := {}
			for raw in s.board.items():
				var b := raw as ItemInstance
				if b.def.is_bag:
					bag_solo[b.uid] = b.def.bag_solo.duplicate(true)
			var origin := it.origin
			var start := _stats(s.compile_player(false), it.uid)
			# 取消：移动后不确认就丢掉，原物、包定义、开关都不动
			var dropped = P.Trial.new(s)
			var at := _spot(dropped, it)
			t.check(at != Vector2i(-1, -1), tag + " 包内有别的位置")
			t.check(dropped.move(it.uid, at, it.rotation), tag + " 取消前移动")
			dropped = null
			_same(t, Mod08ItemHost.audit_rows(s.board), before, tag + " 取消后原物不动")
			t.eq(it.origin, origin, tag + " 取消后原位置")
			_same(t, s.mod08, snap, tag + " 取消后开关不动")
			for raw in s.board.items():
				var b := raw as ItemInstance
				if bag_solo.has(b.uid):
					_same(t, b.def.bag_solo, bag_solo[b.uid], tag + " 包的独行层不动")
			# 撤销：移动再撤销，试摆回到原值
			var trial = P.Trial.new(s)
			t.check(trial.move(it.uid, at, it.rotation), tag + " 移动")
			var moved: Dictionary = trial.measure().values.get(it.uid, {})
			t.check(trial.undo(), tag + " 撤销")
			_same(t, trial.measure().values.get(it.uid, {}), start, tag + " 撤销后 = 原编译")
			# 移动后确认：移动时的试摆 = 确认后真实编译
			t.check(trial.move(it.uid, at, it.rotation), tag + " 再移动")
			t.check(trial.confirm(), tag + " 确认")
			t.eq(s.board.get_item(it.uid).origin, at, tag + " 确认后到新位置")
			_same(t, moved, _stats(s.compile_player(false), it.uid), tag + " 移动时试摆 = 确认后战斗编译")
			_same(t, moved, _stats(s.compile_player(true), it.uid), tag + " 移动时试摆 = 确认后普通预览")
			_same(t, s.mod08, snap, tag + " 确认后开关不动")
			s.dispose()
