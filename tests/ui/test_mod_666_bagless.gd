extends RefCounted

const Model = preload("res://core/run/mod_666/bagless.gd")

static func run_bagless(t: TestCase) -> void:
	t.begin("MOD-666 无背包落地路由")
	var g: Vector2i = Vector2i(4, 4)
	var c: Vector2i = Vector2i(1, 1)
	var a: Dictionary = {"uid": 1}
	var b: Dictionary = {"uid": 2}
	var refused: Dictionary = {"uid": 2, "accepted": false}
	var locked: Dictionary = {"uid": 1, "locked": true}
	var bag: Dictionary = {"uid": 1, "bag": true}
	var payload: Dictionary = {"uid": 1, "bag": true, "payload": true}
	# 列：名称, 格子, 需背包, 覆盖, 成员, 空位, 服务, 允许, 来自地面, 取消, 阻挡, raw, bagless, effective, destination
	var rows: Array = [
		["普通空格", c, true, false, [a], 1, true, true, false, false, false, "board", true, "outside", "ground"],
		["已覆盖格", c, true, true, [a], 1, true, true, false, false, false, "board", false, "board", "board"],
		["固定件占用目标", c, true, true, [a], 1, true, true, false, false, true, "board", false, "board", "restore"],
		["网格外", Vector2i(-1, 0), true, false, [a], 1, true, true, false, false, false, "outside", false, "outside", "ground"],
		["自由网格", c, false, false, [a], 1, true, true, false, false, false, "board", false, "board", "board"],
		["组容量恰好", c, true, false, [a, b], 2, true, true, false, false, false, "board", true, "outside", "ground"],
		["容量差一", c, true, false, [a, b], 1, true, true, false, false, false, "board", false, "board", "restore"],
		["一名成员拒绝", c, true, false, [a, refused], 2, true, true, false, false, false, "board", false, "board", "restore"],
		["无服务", c, true, false, [a], 1, false, true, false, false, false, "board", false, "board", "restore"],
		["地面禁用", c, true, false, [a], 1, true, false, false, false, false, "board", false, "board", "restore"],
		["锁定且来自棋盘", c, true, false, [locked], 1, true, true, false, false, false, "board", false, "board", "restore"],
		["锁定且来自同一地面", c, true, false, [locked], 1, true, true, true, false, false, "board", true, "outside", "ground"],
		["空背包", c, true, false, [bag], 1, true, true, false, false, false, "board", false, "board", "board"],
		["载荷背包", c, true, false, [payload], 1, true, true, false, false, false, "board", false, "board", "board"],
		["模拟混合背包组", c, true, false, [bag, b], 2, true, true, false, false, false, "board", false, "board", "restore"],
		["取消", c, true, false, [a], 1, true, true, false, true, false, "board", true, "outside", "restore"],
	]
	for r: Array in rows:
		var m: Model = Model.new()
		var out: Dictionary = m.route(r[1], g, r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], r[10])
		var want: Dictionary = {"raw": r[11], "bagless": r[12], "effective": r[13], "destination": r[14]}
		t.check(out == want, "%s：路由结果符合预期" % r[0])
	# 重复 uid 返回空
	var dup: Model = Model.new()
	t.check(dup.route(c, g, true, false, [a, {"uid": 1}], 2, true, true, false, false).is_empty(), "重复 uid 应返回空")
	# 禁用模型返回空
	var off: Model = Model.new()
	off.enabled = false
	t.check(off.route(c, g, true, false, [a], 1, true, true, false, false).is_empty(), "禁用模型应返回空")
	# 输入不被修改
	var members: Array = [{"uid": 1, "bag": true}, {"uid": 2, "locked": true, "accepted": false}]
	var snap: Array = members.duplicate(true)
	var cell: Vector2i = Vector2i(2, 3)
	var keep: Model = Model.new()
	keep.route(cell, g, true, false, members, 2, true, true, false, false)
	t.check(members == snap and cell == Vector2i(2, 3), "路由不应修改输入")
