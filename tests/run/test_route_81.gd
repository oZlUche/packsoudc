extends RefCounted

const Ledger := preload("res://tests/run/test_p02_ledger.gd")
const GuideRoute := preload("res://core/run/guide_route.gd")
const Guide := preload("res://core/run/star_guide.gd")
const MoveIntent := preload("res://core/run/move_intent.gd")
const MapNode := preload("res://core/map/map_node.gd")


static func run_card(t: TestCase) -> void:
	t.begin("guide_route 04P2 引星路线选定、冻结、续算与锁定")
	_test_choices_and_choose(t)
	_test_role_and_single_auto(t)
	_test_progress_load_freeze_replan(t)
	_test_locked_explicit_switch(t)
	_test_forced_same_kind_exhausted_switch(t)
	_test_holding_and_terminal(t)


static func _run() -> RunState:
	var s: RunState = Ledger.Preview._run(Ledger.Base._content(), 5)
	return s


static func _spawn(t: TestCase, s: RunState, message: String) -> void:
	t.check(s.pick_spawn(s.map.entry_ids[0]), message)


static func _test_choices_and_choose(t: TestCase) -> void:
	var s: RunState = _run()
	_spawn(t, s, "出生")
	s.character_id = &"astrologer"
	var offers: Dictionary = GuideRoute.choices(s)
	t.check(not s.map.layout_meta.has("star_guide"), "报价只读不写状态")
	t.check(offers.has("extract"), "提供归航合法报价")
	t.check(offers.has("core"), "提供征途合法报价")
	var extract_plan: Dictionary = offers.get("extract", {}) as Dictionary
	t.check(not extract_plan.is_empty(), "归航报价非空")
	t.check(not GuideRoute.refresh(s, false), "两条路线不自动选")
	t.check(not s.map.layout_meta.has("star_guide"), "不自动选时不写状态")
	t.check(not GuideRoute.choose(s, "bad"), "非法路线类别拒绝")
	t.check(not s.map.layout_meta.has("star_guide"), "拒绝后仍不写状态")
	t.check(GuideRoute.choose(s, "extract"), "显式选择归航")
	var state: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(String(state.get("kind", "")), "extract", "写入归航类别")
	t.eq(int((state.get("path", []) as Array)[0]), s.travel.current_id, "路线从当前位置出发")
	t.eq((state.get("path", []) as Array), (extract_plan.get("path", []) as Array), "选择路径与报价一致")
	t.eq(int(state.get("target", -1)), int(extract_plan.get("target", -2)), "选择终点与报价一致")
	s.dispose()


static func _test_role_and_single_auto(t: TestCase) -> void:
	var bad: RunState = _run()
	_spawn(t, bad, "负例出生")
	bad.character_id = &"not_astrologer"
	t.check(GuideRoute.choices(bad).is_empty(), "非占星师无报价")
	t.check(not GuideRoute.choose(bad, "extract"), "非占星师不可选择")
	bad.dispose()

	var one: RunState = _run()
	_spawn(t, one, "单路线出生")
	one.character_id = &"astrologer"
	for id in one.map.node_ids():
		var node: MapNode = one.map.get_node(id)
		if node.type == &"extract":
			node.type = &"search"
	one.map.layout_meta.erase("star_guide")
	var offers: Dictionary = GuideRoute.choices(one)
	t.check(offers.has("core"), "仅剩征途报价")
	t.check(not offers.has("extract"), "归航报价已消失")
	t.check(GuideRoute.refresh(one, false), "只有一条路线时自动选择")
	var state: Dictionary = one.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(String(state.get("kind", "")), "core", "自动选中征途")
	for id in one.map.node_ids():
		var node2: MapNode = one.map.get_node(id)
		if node2.type == &"core":
			node2.type = &"search"
	one.map.layout_meta.erase("star_guide")
	t.check(GuideRoute.choices(one).is_empty(), "无终点无报价")
	t.check(not GuideRoute.refresh(one, true), "无合法路线不刷新")
	one.dispose()


static func _test_progress_load_freeze_replan(t: TestCase) -> void:
	var s: RunState = _run()
	_spawn(t, s, "续算出生")
	s.character_id = &"astrologer"
	var offers: Dictionary = GuideRoute.choices(s)
	var chosen_kind: String = "core"
	var best_size: int = -1
	for kind_variant in ["extract", "core"]:
		var candidate_kind: String = String(kind_variant)
		if not offers.has(candidate_kind):
			continue
		var candidate_plan: Dictionary = offers[candidate_kind] as Dictionary
		var candidate_path: Array = candidate_plan.get("path", []) as Array
		if candidate_path.size() > best_size:
			best_size = candidate_path.size()
			chosen_kind = candidate_kind
	t.check(GuideRoute.choose(s, chosen_kind), "选择较长实际路线")
	var state: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	var original_target: int = int(state.get("target", -1))
	var original_path: Array = (state.get("path", []) as Array).duplicate()
	t.check(original_path.size() >= 3, "实际路线含推进空间")
	var from_id: int = int(original_path[0])
	var to_id: int = int(original_path[1])
	var next_node: MapNode = s.map.get_node(to_id)
	next_node.content["recharted"] = true
	t.check(GuideRoute.refresh(s, false), "改星后路线仍有效")
	t.eq(int(state.get("target", -1)), original_target, "改星不改原终点")
	t.eq((state.get("path", []) as Array).size(), original_path.size(), "改星不改原路径")

	s.travel.current_id = to_id
	var gained_result: Dictionary = Guide.arrive(state, MoveIntent.step(from_id, to_id, 1))
	t.eq(int(gained_result.get("gained", 0)), 1, "沿指定边实际点亮一星")
	t.eq(int(state.get("stars", 0)), 1, "累计一星")
	t.check(bool(state.get("locked", false)), "首步后锁定")
	state["paid_milestones"] = [3]
	state["pending_reward"] = 6

	var reloaded: RunState = Ledger._reload(s)
	var loaded_state: Dictionary = reloaded.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(int(loaded_state.get("stars", 0)), 1, "读档保留星数")
	t.check(bool(loaded_state.get("locked", false)), "读档保留锁定")
	t.eq(((loaded_state.get("paid_milestones", []) as Array)[0] as int), 3, "读档保留已发里程")
	s.dispose()

	loaded_state["deviation"] = true
	var frozen_path: Array = (loaded_state.get("path", []) as Array).duplicate()
	t.check(GuideRoute.refresh(reloaded, false), "自愿偏航冻结不报错")
	t.eq(int(loaded_state.get("lit", -1)), 1, "偏航冻结保留点亮进度")
	t.eq((loaded_state.get("path", []) as Array).size(), frozen_path.size(), "偏航冻结不改路径")

	t.check(GuideRoute.refresh(reloaded, true), "强制失效后重排")
	var replanned: Dictionary = reloaded.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(int(replanned.get("target", -1)), original_target, "优先续算至原终点")
	t.eq(int((replanned.get("path", []) as Array)[0]), reloaded.travel.current_id, "从当前位置续算")
	t.eq(int(replanned.get("stars", 0)), 1, "重排保留星数")
	t.check(bool(replanned.get("locked", false)), "重排保留锁定")
	t.eq(((replanned.get("paid_milestones", []) as Array)[0] as int), 3, "重排保留已发里程字段")
	t.eq(int(replanned.get("pending_reward", 0)), 6, "重排保留待用奖励")
	t.eq(int(replanned.get("lit", -1)), 0, "新路径从当前点重新计步")
	t.check(not bool(replanned.get("deviation", false)), "重排清除偏航标记")
	reloaded.dispose()


static func _test_locked_explicit_switch(t: TestCase) -> void:
	var s: RunState = _run()
	_spawn(t, s, "换类出生")
	s.character_id = &"astrologer"
	var offers: Dictionary = GuideRoute.choices(s)
	t.check(offers.has("extract"), "锁定用例有归航报价")
	t.check(offers.has("core"), "锁定用例有征途报价")
	var chosen_kind: String = "core"
	var best_size: int = -1
	for kind_variant in ["extract", "core"]:
		var candidate_kind: String = String(kind_variant)
		if not offers.has(candidate_kind):
			continue
		var candidate_plan: Dictionary = offers[candidate_kind] as Dictionary
		var candidate_path: Array = candidate_plan.get("path", []) as Array
		if candidate_path.size() > best_size:
			best_size = candidate_path.size()
			chosen_kind = candidate_kind
	var other_kind: String = "extract" if chosen_kind == "core" else "core"
	t.check(GuideRoute.choose(s, chosen_kind), "先选较长路线")
	var state: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	var path: Array = state.get("path", []) as Array
	t.check(path.size() >= 3, "锁定用例有足够推进空间")
	state["lit"] = 1
	state["stars"] = 2
	state["locked"] = true
	state["paid_milestones"] = [6]
	state["pending_reward"] = 3
	var before: Dictionary = state.duplicate(true)
	t.check(not GuideRoute.choose(s, other_kind), "锁定且有效时换类必须拒绝")
	var after_other: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(after_other, before, "换类被拒后全状态不变")
	t.check(not GuideRoute.choose(s, chosen_kind), "已锁定不可同类重选")
	var after_same: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(after_same, before, "同类重选被拒后全状态不变")
	t.eq(int(after_same.get("lit", -1)), 1, "同类重选不重置lit")
	s.dispose()


static func _test_forced_same_kind_exhausted_switch(t: TestCase) -> void:
	var s: RunState = _run()
	_spawn(t, s, "强制换类出生")
	s.character_id = &"astrologer"
	t.check(GuideRoute.choose(s, "core"), "先选征途作为原类别")
	var state: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	state["stars"] = 2
	state["locked"] = true
	state["paid_milestones"] = [3]
	state["pending_reward"] = 6
	for id in s.map.node_ids():
		var node: MapNode = s.map.get_node(id)
		if node.type == &"core":
			node.type = &"search"
	var offers: Dictionary = GuideRoute.choices(s)
	t.check(offers.has("extract"), "同类无终点时仍有另一类报价")
	t.check(not offers.has("core"), "同类已无报价")
	var guarded: Dictionary = state.duplicate(true)
	t.check(not GuideRoute.refresh(s, false), "refresh(false)不因路况换路")
	var after_guard: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(after_guard, guarded, "refresh(false)拒绝后全状态不变")
	t.check(not GuideRoute.choose(s, "extract"), "未强制失效前不得显式换类")
	var after_early_choose: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(after_early_choose, guarded, "未强制失效换类被拒后全状态不变")
	t.check(GuideRoute.on_map(s), "地图发现原终点已失效")
	t.check(not GuideRoute.on_map(s), "重复刷新不再切换")
	t.check(not GuideRoute.refresh(s, true), "同类无解时不自动切类")
	t.eq(int(state.get("stars", 0)), 2, "同类无解保留已点亮数")
	t.check(bool(state.get("locked", false)), "同类无解保留锁定")
	t.eq(((state.get("paid_milestones", []) as Array)[0] as int), 3, "同类无解保留已发里程")
	t.eq(int(state.get("pending_reward", 0)), 6, "同类无解保留待用奖励")
	t.check(GuideRoute.choose(s, "extract"), "强制同类无解后显式切换另一类")
	var switched: Dictionary = s.map.layout_meta.get("star_guide", {}) as Dictionary
	t.eq(String(switched.get("kind", "")), "extract", "显式切换为归航")
	t.eq(int(switched.get("stars", 0)), 2, "切换保留已点亮数")
	t.check(bool(switched.get("locked", false)), "切换保留锁定")
	t.eq(((switched.get("paid_milestones", []) as Array)[0] as int), 3, "切换保留已发里程")
	t.eq(int(switched.get("pending_reward", 0)), 6, "切换保留待用奖励")
	var switched_path: Array = switched.get("path", []) as Array
	t.check(switched_path.size() >= 2, "切换路线非空")
	t.eq(int(switched_path[0]), s.travel.current_id, "切换路线从当前位置出发")
	t.check(not bool(switched.get("switch_ready", false)), "切换后清除待切换标记")
	s.dispose()


static func _test_holding_and_terminal(t: TestCase) -> void:
	var hold: RunState = _run()
	_spawn(t, hold, "挂起出生")
	hold.character_id = &"astrologer"
	var offers: Dictionary = GuideRoute.choices(hold)
	var core_plan: Dictionary = offers.get("core", {}) as Dictionary
	var path: Array = core_plan.get("path", []) as Array
	t.check(path.size() >= 2, "挂起测试有可走路径")
	hold.travel.arrival_gate = func(_intent, _first): return true
	t.check(hold.travel.step_to(int(path[1])), "猎手拦截进入挂起")
	t.check(hold.travel.is_holding(), "处于进点挂起")
	t.check(not GuideRoute.refresh(hold, true), "挂起时绝不刷新")
	t.check(not GuideRoute.choose(hold, "core"), "挂起时不可选择")
	t.check(hold.travel.cancel_arrival(), "取消挂起进点")
	hold.dispose()

	var terminal: RunState = _run()
	_spawn(t, terminal, "终局出生")
	terminal.character_id = &"astrologer"
	t.check(GuideRoute.choose(terminal, "extract"), "首步前可比较归航")
	t.check(GuideRoute.choose(terminal, "core"), "终局前选择征途")
	var terminal_state: Dictionary = terminal.map.layout_meta.get("star_guide", {}) as Dictionary
	var fixed_path_size: int = (terminal_state.get("path", []) as Array).size()
	terminal_state["arrived"] = true
	t.check(not GuideRoute.refresh(terminal, true), "已抵达绝不刷新")
	t.eq((terminal_state.get("path", []) as Array).size(), fixed_path_size, "抵达后路径不变")
	terminal_state["arrived"] = false
	terminal_state["taken"] = true
	t.check(not GuideRoute.refresh(terminal, true), "已回收绝不刷新")
	t.eq((terminal_state.get("path", []) as Array).size(), fixed_path_size, "回收后路径不变")
	terminal.dispose()
