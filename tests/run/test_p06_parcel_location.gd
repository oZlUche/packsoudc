## P06-4A r2 parcel location ([P06ParcelLocation]): legal set (reachable, explorable, standalone; a
## spent search point still counts), private seeded pick over the sorted legal ids, many seeds reach
## different points, list order and exact repeats do not matter, single point, empty set, other map,
## same map in another size or difficulty, unreachable, duplicate ids with conflicting facts, this
## run's saved spot restored first (lost or mismatched spots reported, never redrawn), a new run draws
## on its own and may repeat, inputs and the global random stream untouched.
## Expected candidate lists are written by hand from the point tables below.
extends RefCounted

const L := preload("res://core/run/p06_parcel_location.gd")
const MAP_A := "standard_ruins"
const MAP_B := "frost_marsh"


static func _pt(id: Variant, reachable := true, explorable := true, standalone := true, extra := {}) -> Dictionary:
	var row := {"node_id": id, "reachable": reachable, "explorable": explorable, "standalone": standalone}
	row.merge(extra)
	return row


static func _ex(run_id: Variant = "run-7", run_seed := 1234, map_id := MAP_A) -> Dictionary:
	return {"run_id": run_id, "run_seed": run_seed, "map_id": map_id}


static func _parcel(map_id := MAP_A, event_id: Variant = "loss-41", opened := false) -> Dictionary:
	return {"map_id": map_id, "event_id": event_id, "opened": opened}


## A map with every kind of point: 4 legal ones (2, 5, 9, 12), the rest ruled out one way each
static func _mixed() -> Array:
	return [
		_pt(9),
		_pt(3, false),                                    # no path
		_pt(12, true, true, true, {"kind": "resource"}),  # resource point
		_pt(7, true, false),                              # not explorable
		_pt(5, true, true, true, {"searches_left": 0}),   # ordinary search point, searches spent
		_pt(1, true, true, false, {"kind": "main_event"}),  # main event: main line marks it not standalone
		_pt(2),
		_pt(4, true, true, false, {"kind": "spawn"}),     # spawn interaction
		_pt(8, true, true, false, {"kind": "hidden"}),    # hidden information
	]


static func _ids(n: int) -> Array:
	var out: Array = []
	for i in n:
		out.append(_pt(i))
	return out


static func run_legal_set(t: TestCase) -> void:
	t.begin("P06-4A r2 · 合法集合：可达、可探查、能单独交互；普通搜索次数用尽的点和资源点都算；主事件、出生、隐藏、不可达、不可探查的点排除；候选去重后按编号排好")
	var got := L.select(_ex(), _parcel(), null, _mixed())
	t.eq(got["candidates"], [2, 5, 9, 12], "候选 = 2、5、9、12（手写）")
	t.eq(got["reason"], L.SELECTED, "选出一点")
	t.check([2, 5, 9, 12].has(got["node_id"]), "选中的 %s 在候选里" % str(got["node_id"]))
	t.eq(got["conflicts"], [], "没有冲突")
	var spent := L.select(_ex(), _parcel(), null, [_pt(5, true, true, true, {"searches_left": 0})])
	t.eq([spent["reason"], spent["node_id"]], [L.SELECTED, 5], "唯一的点普通搜索已用尽：仍选它，包裹不取消")
	var text := L.select(_ex(), _parcel(), null, [_pt("gate"), _pt("well"), _pt("altar", false), _pt("camp")])
	t.eq(text["candidates"], ["camp", "gate", "well"], "文字编号也能用，按字面排序")
	t.check(["camp", "gate", "well"].has(text["node_id"]), "文字编号选中的在候选里")


static func run_seeds(t: TestCase) -> void:
	t.begin("P06-4A r2 · 隔离种子：同一份输入结果固定；不同本趟种子能选到不同合法点；六个点都会被选到；不写死必须换点")
	var points := _ids(6)
	var seen := {}
	var bad: Array = []
	for s in 200:
		var a := L.select(_ex("run-1", s), _parcel(), null, points)
		var b := L.select(_ex("run-1", s), _parcel(), null, points)
		if a != b or a["reason"] != L.SELECTED or not (a["candidates"] as Array).has(a["node_id"]):
			bad.append(s)
		seen[a["node_id"]] = int(seen.get(a["node_id"], 0)) + 1
	t.eq(bad, [], "200 个种子：每次都选出候选里的点，同一份输入两次结果一样")
	var keys := seen.keys()
	keys.sort()
	t.eq(keys, [0, 1, 2, 3, 4, 5], "200 个种子把 6 个点都选到过：%s" % str(seen))
	var lo := 200
	for k in seen:
		lo = mini(lo, int(seen[k]))
	t.check(lo >= 15, "最少的点也有 %d 次（大致均匀，不偏向排在前面的点）" % lo)
	t.ne(L.seed_of(_ex("run-1", 1), _parcel()), L.seed_of(_ex("run-1", 2), _parcel()), "本趟种子不同，私有种子不同")


static func run_order(t: TestCase) -> void:
	t.begin("P06-4A r2 · 顺序无关：同一批点打乱顺序、整行重复，候选和选中点都不变")
	var base := L.select(_ex(), _parcel(), null, _mixed())
	var rows := _mixed()
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var bad: Array = []
	for i in 30:
		var shuffled := rows.duplicate(true)
		for j in range(shuffled.size() - 1, 0, -1):
			var k := rng.randi_range(0, j)
			var tmp: Variant = shuffled[j]
			shuffled[j] = shuffled[k]
			shuffled[k] = tmp
		if i % 3 == 0:
			shuffled.append(shuffled[0].duplicate())
		if L.select(_ex(), _parcel(), null, shuffled) != base:
			bad.append(i)
	t.eq(bad, [], "30 种打乱（其中 10 种带整行重复）都和原顺序一样")
	var twice := _mixed()
	twice.append_array(_mixed())
	t.eq(L.select(_ex(), _parcel(), null, twice)["candidates"], [2, 5, 9, 12], "整份重复一遍：候选仍各一次")


static func run_single_empty(t: TestCase) -> void:
	t.begin("P06-4A r2 · 单点、空集、全都去不了：单点每趟都是它；没有合法点只报无结果、不造坐标")
	var single: Array = []
	for s in 20:
		var got := L.select(_ex("run-%d" % s, s), _parcel(), null, [_pt(3, false), _pt(6), _pt(1, true, false)])
		single.append(got["node_id"])
	t.check(single.all(func(n): return n == 6), "只有 6 号合法：20 趟都选 6 号")
	var empty := L.select(_ex(), _parcel(), null, [])
	t.eq([empty["reason"], empty["node_id"], empty["candidates"]], [L.NO_LOCATION, null, []], "空清单：无结果")
	var walled := L.select(_ex(), _parcel(), null, [_pt(1, false), _pt(2, false), _pt(3, false, true, false)])
	t.eq([walled["reason"], walled["node_id"]], [L.NO_LOCATION, null], "全都无路可达：无结果")
	var hidden := L.select(_ex(), _parcel(), null, [_pt(1, true, true, false), _pt(2, true, false)])
	t.eq([hidden["reason"], hidden["node_id"]], [L.NO_LOCATION, null], "只剩主事件、不可探查的点：无结果，不压主事件")


static func run_maps(t: TestCase) -> void:
	t.begin("P06-4A r2 · 地图：异图的包不在这张图放；同图换尺寸、换难度仍是这张图的包，从这张图实际的点里选")
	var other := L.select(_ex(), _parcel(MAP_B), null, _mixed())
	t.eq([other["reason"], other["node_id"]], [L.OTHER_MAP, null], "包属于 %s、这一趟在 %s：不放" % [MAP_B, MAP_A])
	var same_nodes := L.select(_ex("run-7", 1234, MAP_B), _parcel(MAP_A), null, _mixed())
	t.eq(same_nodes["reason"], L.OTHER_MAP, "换到另一张图，就算节点编号一样也不放")
	var small := L.select(_ex(), _parcel(), null, _ids(6))
	var large := L.select(_ex(), _parcel(), null, _ids(24))
	t.check(small["reason"] == L.SELECTED and int(small["node_id"]) < 6, "同图小尺寸（6 个点）：选 %s，在这张图的点里" % str(small["node_id"]))
	t.check(large["reason"] == L.SELECTED and (large["candidates"] as Array).size() == 24, "同图大尺寸（24 个点）：选 %s，候选 24 个" % str(large["node_id"]))
	var hard := _ex()
	hard["difficulty"] = 9
	hard["size"] = "large"
	t.eq(L.select(hard, _parcel(), null, _mixed()), L.select(_ex(), _parcel(), null, _mixed()), "难度、尺寸不进种子：同一份点结果一样（多出的字段不读）")
	t.ne(L.seed_of(_ex("run-7", 1234, MAP_A), _parcel(MAP_A)), L.seed_of(_ex("run-7", 1234, MAP_B), _parcel(MAP_B)), "地图编号进种子")


static func run_runs(t: TestCase) -> void:
	t.begin("P06-4A r2 · 每趟独立：新的一趟重新抽，可能换点也可能碰巧同点；本趟编号、包裹身份进种子，整数与同样数字的文字分开")
	var points := _ids(6)
	var picks: Array = []
	for i in 100:
		picks.append(L.select(_ex(i, 777), _parcel(), null, points)["node_id"])
	var moved := 0
	var stayed := 0
	for i in range(1, picks.size()):
		if picks[i] == picks[i - 1]:
			stayed += 1
		else:
			moved += 1
	t.check(moved > 0 and stayed > 0, "同种子不同趟 100 次：换点 %d 次、碰巧同点 %d 次（两种都有）" % [moved, stayed])
	t.ne(L.seed_of(_ex(3), _parcel()), L.seed_of(_ex("3"), _parcel()), "本趟编号 3 与「3」不同")
	t.ne(L.seed_of(_ex(), _parcel(MAP_A, "loss-41")), L.seed_of(_ex(), _parcel(MAP_A, "loss-42")), "包裹身份（失败事件）进种子")
	t.eq(L.seed_of(_ex(), _parcel()), L.seed_of(_ex(), _parcel()), "同样输入同一个种子")


static func run_reload(t: TestCase) -> void:
	t.begin("P06-4A r2 · 存读：本趟已有位置优先恢复（打乱顺序、哪怕这次重抽会是别处）；位置失效或记录对不上只报告、不暗中重抽；上一趟的记录不算")
	var ex := _ex()
	var pc := _parcel()
	var first := L.select(ex, pc, null, _mixed())
	var saved := L.record(ex, pc, first["node_id"])
	t.eq(saved, {"run_id": "run-7", "map_id": MAP_A, "event_id": "loss-41", "node_id": first["node_id"]}, "存下 {本趟, 地图, 包裹事件, 节点}")
	var rows := _mixed()
	rows.reverse()
	var back := L.select(ex, pc, saved.duplicate(), rows)
	t.eq([back["reason"], back["node_id"]], [L.RESTORED, first["node_id"]], "读档：恢复同一点")
	var json_back := L.select(JSON.parse_string(JSON.stringify(ex)), pc, JSON.parse_string(JSON.stringify(saved)), JSON.parse_string(JSON.stringify(rows)))
	t.eq([json_back["reason"], json_back["node_id"], typeof(json_back["node_id"])], [L.RESTORED, first["node_id"], TYPE_INT],
		"存档走 JSON（整数读回来是 9.0）：照样恢复同一点，编号还是整数")
	t.eq(L.select(JSON.parse_string(JSON.stringify(ex)), pc, null, JSON.parse_string(JSON.stringify(rows))), first, "JSON 读回的远征和点清单：抽到的也一样")
	var other: int = 2 if int(first["node_id"]) != 2 else 9
	var pinned := L.select(ex, pc, L.record(ex, pc, other), _mixed())
	t.eq([pinned["reason"], pinned["node_id"]], [L.RESTORED, other], "本趟已放在 %d 号：优先恢复它，不按种子改到 %s" % [other, str(first["node_id"])])
	var gone: Array = _mixed().map(func(r): return _pt(r["node_id"], false) if r["node_id"] == first["node_id"] else r)
	var lost := L.select(ex, pc, saved, gone)
	t.eq([lost["reason"], lost["node_id"]], [L.PLACED_LOST, null], "那一点这次去不了：报告位置失效，不暗中重抽")
	var missing := L.select(ex, pc, L.record(ex, pc, 40), _mixed())
	t.eq([missing["reason"], missing["node_id"]], [L.PLACED_LOST, null], "记录的点不在这张图的清单里：同样报告")
	var swapped := L.select(ex, _parcel(MAP_A, "loss-99"), saved, _mixed())
	t.eq([swapped["reason"], swapped["node_id"]], [L.PLACED_MISMATCH, null], "本趟记录属于另一个包：对不上，报告")
	var wrong_map := saved.duplicate()
	wrong_map["map_id"] = MAP_B
	t.eq(L.select(ex, pc, wrong_map, _mixed())["reason"], L.PLACED_MISMATCH, "本趟记录写着另一张图：对不上，报告")
	var next_run := _ex("run-8")
	var fresh := L.select(next_run, pc, saved, _mixed())
	t.eq(fresh, L.select(next_run, pc, null, _mixed()), "上一趟的记录：这一趟照常自己抽")
	t.eq(L.select(ex, pc, {"run_id": "run-7"}, _mixed())["reason"], L.INVALID, "记录缺字段：无效")
	t.eq(L.select(ex, pc, {}, _mixed()), first, "空记录 = 还没放")
	var opened := L.select(ex, _parcel(MAP_A, "loss-41", true), saved, _mixed())
	t.eq([opened["reason"], opened["node_id"]], [L.OPENED, null], "已开启的包：不再放点")


static func run_conflicts(t: TestCase) -> void:
	t.begin("P06-4A r2 · 重复编号与冲突、坏输入：整行重复合并；同号不同情况判冲突、不选；缺字段、类型错、整数和文字编号混用判无效")
	var dup := L.select(_ex(), _parcel(), null, [_pt(4), _pt(4), _pt(6)])
	t.eq([dup["reason"], dup["candidates"]], [L.SELECTED, [4, 6]], "4 号写了两遍、内容一样：合并")
	var clash := L.select(_ex(), _parcel(), null, [_pt(4), _pt(6), _pt(4, false), _pt(7, true, true, false), _pt(7)])
	t.eq([clash["reason"], clash["node_id"], clash["conflicts"], clash["candidates"]], [L.CONFLICT, null, [4, 7], [6]],
		"4 号一处可达一处不可达、7 号一处能交互一处不能：判冲突，列出 4、7，不选点")
	var bad_rows := [
		["不是数组", {"node_id": 1}],
		["行不是字典", [1, 2]],
		["缺可达", [{"node_id": 1, "explorable": true, "standalone": true}]],
		["可达写成 1", [{"node_id": 1, "reachable": 1, "explorable": true, "standalone": true}]],
		["编号是 1.5", [_pt(1.5)]],
		["编号空白", [_pt("  ")]],
		["整数和文字混用", [_pt(1), _pt("2")]],
	]
	for pair in bad_rows:
		var got := L.select(_ex(), _parcel(), null, pair[1])
		t.eq([got["reason"], got["node_id"]], [L.INVALID, null], "%s：无效" % pair[0])
	var bad_ex := [
		["远征不是字典", null],
		["缺本趟编号", {"run_seed": 1, "map_id": MAP_A}],
		["种子是小数", {"run_id": 1, "run_seed": 1.5, "map_id": MAP_A}],
		["地图空白", {"run_id": 1, "run_seed": 1, "map_id": ""}],
	]
	for pair in bad_ex:
		t.eq(L.select(pair[1], _parcel(), null, _mixed())["reason"], L.INVALID, "%s：无效" % pair[0])
	t.eq(L.select(_ex(), {"map_id": MAP_A, "event_id": "x"}, null, _mixed())["reason"], L.INVALID, "包裹缺「已开启」：无效")
	t.eq(L.select(_ex(), {"map_id": MAP_A, "event_id": "x", "opened": "no"}, null, _mixed())["reason"], L.INVALID, "「已开启」不是真假：无效")


static func run_parcel(t: TestCase) -> void:
	t.begin("P06-4A r2 · 包裹：没有包、已开启都不放；只给对应地图的未开包选点")
	for none in [null, {}]:
		var got := L.select(_ex(), none, null, _mixed())
		t.eq([got["reason"], got["node_id"], got["candidates"]], [L.NO_PARCEL, null, []], "没有包（%s）：不放" % str(none))
	t.eq(L.select(_ex(), _parcel(MAP_A, "loss-41", true), null, _mixed())["reason"], L.OPENED, "已开启：不放")
	t.eq(L.select(_ex(), _parcel(MAP_A, 41), null, _mixed())["reason"], L.SELECTED, "失败事件编号是整数也行")


static func run_purity(t: TestCase) -> void:
	t.begin("P06-4A r2 · 只读：输入原样不动；全局随机流不动；同样输入任何时候结果一样")
	var ex := _ex()
	var pc := _parcel()
	var rows := _mixed()
	var placed := L.record(ex, pc, 9)
	var copies := [ex.duplicate(true), pc.duplicate(true), rows.duplicate(true), placed.duplicate(true)]
	seed(31337)
	var before := randi()
	seed(31337)
	var outs: Array = []
	for i in 5:
		outs.append(L.select(ex, pc, null, rows))
		outs.append(L.select(ex, pc, placed, rows))
	t.eq(randi(), before, "选点 10 次，全局随机流没动")
	t.eq([ex, pc, rows, placed], copies, "远征、包裹、记录、点清单都原样")
	t.check(outs.all(func(o): return o == outs[0] or o == outs[1]), "10 次结果只有两种（抽到的、恢复的），各自一致")
	var got: Dictionary = outs[0]
	(got["candidates"] as Array).append(99)
	t.eq(L.select(ex, pc, null, rows)["candidates"], [2, 5, 9, 12], "改了返回的候选，不影响下一次")
