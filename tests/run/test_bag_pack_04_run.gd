## BAG-PACK-04：井口袋在一局里 —— 松了的走到下一个地点掉在脚下，没松的不掉，原地等也不掉；打起来悬着的那件不在场
extends RefCounted

const Field := preload("res://tests/run/test_bag_field_01.gd")
const POSTS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(3, 1), Vector2i(1, 3), Vector2i(0, 1)]


## 一只井口袋，四边各一份口粮，洞里悬一把匕首
static func fill(run: RunState, hung_id: StringName) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for c in POSTS:
		out.append(Field._put(run, &"raw_salt", c))
	out.append(Field._put(run, hung_id, Vector2i(1, 1)))
	return out


static func _step(run: RunState) -> bool:
	for id in run.map.neighbors(run.travel.current_id):
		if not run.travel.arrivals.has(id):
			run.map.get_node(id).state = MapNode.State.VISITED     # 事不发生，只走路
			return run.step_to(id)
	return false


static func run_falls(t: TestCase) -> void:
	t.begin("井口袋：走路时松了的掉在新地点的地上，说一句；读档以后一样")
	var got := Field._start(t, "_pack04", &"well_bag")
	if got.is_empty():
		return
	var run: RunState = got[1]
	var all := fill(run, &"knife")
	t.check(not all.has(null), "摆好")
	if all.has(null):
		return
	var knife: ItemInstance = all[4]
	t.check(BattleCompiler.compile_board(run.board).item_of(knife.uid) == null, "悬着的不参战")
	var told: Array[String] = []
	PackBagModule.of(run).said.connect(func(s: String) -> void: told.append(s))
	t.check(_step(run) and run.board.has_item(knife.uid) and told.is_empty(), "四边都在：走一步不掉")
	run.board.remove(all[0].uid)
	run.stepped.emit(run.travel.current_id, &"wait")
	t.check(run.board.has_item(knife.uid), "原地等不掉")
	var back := Field._reload(run)
	t.check(back.board.has_item(knife.uid) and OddBags.loose(back.board).size() == 1, "松着读档还在")
	t.check(_step(run), "再走一步")
	t.eq([run.board.has_item(knife.uid), run.storage.has_item(knife.uid), told], [false, true, [UiText.t("tip.odd_well_fell") % Names.of_item(knife)]], "掉在脚下")
	t.check(_step(back) and back.storage.has_item(knife.uid), "读档回来的那局也掉")
