extends RefCounted

const Model = preload("res://core/run/mod_672/handoff_plan.gd")
const POS: Vector2 = Vector2(500, 80)
const PX: float = 60.0

# 构造单个受害者
static func _one(uid: int) -> Array:
	return [{"uid": uid, "origin": Vector2i(0, 0)}]

static func run_handoff(t: TestCase) -> void:
	t.begin("MOD-672 交接计划与归属审计")
	# 单换：放置的精确事件序列
	var r: Dictionary = Model.plan(1, _one(5), "place", POS, PX)
	t.check(r["events"] == [["start", 1], ["finish", 1, true], ["start", 5], ["displaced", [5], true], ["finish", 5, true]], "放置事件序列精确")
	t.check(r["ok"] == true and r["route"] == "board" and r["preview"] == [5] and (r["landing"] as Dictionary).is_empty(), "放置结果字段正确")
	# 取消/断开：未放置，路由不同
	var routes: Dictionary = {"same_cancel": "board", "space_cancel": "board", "full_cancel": "ground", "disconnected": "missing"}
	for m: String in routes.keys():
		var c: Dictionary = Model.plan(1, _one(5), m, POS, PX)
		t.check(c["events"].size() == 5 and c["events"][4] == ["finish", 5, false] and c["route"] == routes[m], "%s：未放置且路由正确" % m)
	# 双换：UID 逆序输入，原格 (2,1)/(2,2)
	var victims: Array = [{"uid": 9, "origin": Vector2i(2, 2)}, {"uid": 4, "origin": Vector2i(2, 1)}]
	var p: Dictionary = Model.plan(1, victims, "pair", POS, PX)
	t.check(p["ok"] == true and p["route"] == "ground" and p["preview"] == [4, 9], "双换成功且预览按 UID 排序")
	t.check(p["events"] == [["start", 1], ["finish", 1, true], ["displaced", [4, 9], false]], "双换事件序列精确")
	var land: Dictionary = p["landing"]
	t.check(land.size() == 2 and land[4] == Vector2(620, 140) and land[9] == Vector2(620, 200), "落点 = 棋盘原点 + 原格 * 像素")
	t.check(int(victims[0]["uid"]) == 9 and victims[0]["origin"] == Vector2i(2, 2) and victims.size() == 2, "plan 不修改输入")
	# 阻塞模式：无预览，恢复
	for m: String in ["disabled", "locked", "pinned"]:
		var b: Dictionary = Model.plan(1, victims, m, POS, PX)
		t.check(b["preview"] == [] and b["ok"] == false and b["route"] == "restore" and b["events"] == [["start", 1], ["finish", 1, false]] and (b["landing"] as Dictionary).is_empty(), "%s：阻塞无预览" % m)
	# 拒绝第二个：保留预览，但同样恢复
	var rj: Dictionary = Model.plan(1, victims, "reject_second", POS, PX)
	t.check(rj["preview"] == [4, 9] and rj["ok"] == false and rj["route"] == "restore", "reject_second 保留预览")
	t.check(rj["events"] == [["start", 1], ["finish", 1, false]] and (rj["landing"] as Dictionary).is_empty(), "reject_second 无落点无置换事件")
	# 数量不符/未知模式：明确失败
	var bad: Array = [Model.plan(1, victims, "place", POS, PX), Model.plan(1, [], "same_cancel", POS, PX), Model.plan(1, _one(5), "pair", POS, PX), Model.plan(1, _one(5), "bogus", POS, PX)]
	for x: Dictionary in bad:
		t.check(x["route"] == "invalid" and x["ok"] == false and x["preview"] == [] and x["events"] == [], "非法数量或模式返回 invalid")
	# 审计：手牌/棋盘/地面均算作归属
	t.check(Model.audit([1, 2, 3, 4], [1], [2], [3], [4]).is_empty(), "各区域归属完整无报告")
	t.check(Model.audit([1, 2, 3, 4], [1], [2], [3, 1], [4]) == ["duplicate:1"], "跨区域重复被报告")
	t.check(Model.audit([1, 2, 3, 4], [1], [2], [3], []) == ["missing:4"], "缺失被报告")
	t.check(Model.audit([1], [1], [], [7], []) == ["unexpected:7"], "意外 UID 被报告")
	# 排序：先类别，后数值 UID
	var ga: Array = [10, 10]
	var gr: Array = [11, 3]
	var out: Array[String] = Model.audit([2, 9, 10], ga, [9], [], gr)
	t.check(out == ["duplicate:10", "missing:2", "unexpected:3", "unexpected:11"], "按类别与数值 UID 稳定排序")
	t.check(ga == [10, 10] and gr == [11, 3], "audit 不修改输入")
