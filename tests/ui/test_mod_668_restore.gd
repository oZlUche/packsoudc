extends RefCounted

const Model = preload("res://core/run/mod_668/restore_check.gd")

# 基准 before：目标 uid=2 位于棋盘
static func _b() -> Dictionary:
	return {"uid": 2, "board": [[3, 1, 1, 0], [2, 0, 0, 1]], "ground": [[5, 1.5, 0.0, 0.2], [6, 2.0, 0.0, 0.0]], "selected": [3]}

# 基准精确恢复快照（棋盘按 uid 排序）
static func _s() -> Dictionary:
	return {"uid": 2, "held": false, "clean": true, "board": [[2, 0, 0, 1], [3, 1, 1, 0]], "ground": [[5, 1.5, 0.0, 0.2], [6, 2.0, 0.0, 0.0]], "selected": [3], "ends": [[2, false]], "fall": false}

static func _is(d: Array[String], w: Array) -> bool:
	return Array(d) == w

static func _mod(base: Dictionary, k: String, v: Variant) -> Dictionary:
	var c: Dictionary = base.duplicate(true)
	c[k] = v
	return c

static func run_restore(t: TestCase) -> void:
	t.begin("MOD-668 恢复快照校验")
	var b: Dictionary = _b()
	var s: Dictionary = _s()
	var b0: Dictionary = b.duplicate(true)
	var s0: Dictionary = s.duplicate(true)
	t.check(Model.check(b, s, "restore").is_empty(), "精确恢复应无差异")
	t.check(Model.check(b, _mod(s, "ends", []), "empty").is_empty(), "空结束路线应无差异")
	t.check(Model.check(b, {"uid": 2, "held": true, "ends": []}, "show").is_empty(), "show 持有且无结束应通过")
	t.check(_is(Model.check(b, {"held": true, "ends": [[2, false]]}, "show"), ["ends"]), "show 出现结束事件应报 ends")
	t.check(_is(Model.check(b, _mod(s, "clean", false), "restore"), ["clean"]), "过期 clean 应报错")
	t.check(_is(Model.check(b, _mod(s, "ends", [[2, false], [2, false]]), "restore"), ["ends"]), "重复结束事件应报 ends")
	t.check(_is(Model.check(b, _mod(s, "selected", [3, 2]), "restore"), ["selected"]), "组选择变化应报 selected")
	var dup: Dictionary = s.duplicate(true)
	dup["board"].append([5, 2, 2, 0])
	t.check(Model.check(b, dup, "restore").has("dup_uid"), "重复 UID 应报 dup_uid")
	var rot: Dictionary = s.duplicate(true)
	rot["board"][0][3] = 2
	t.check(_is(Model.check(b, rot, "restore"), ["board"]), "朝向变化应报 board")
	var ord: Dictionary = _mod(s, "ground", [[6, 2.0, 0.0, 0.0], [5, 1.5, 0.0, 0.2]])
	t.check(_is(Model.check(b, ord, "restore"), ["ground"]), "地面顺序变化应报 ground")
	var tilt: Dictionary = s.duplicate(true)
	tilt["ground"][0][3] = 0.5
	t.check(_is(Model.check(b, tilt, "restore"), ["ground"]), "地面倾斜变化应报 ground")
	var spot: Dictionary = s.duplicate(true)
	spot["ground"][1][1] = 7
	t.check(_is(Model.check(b, spot, "restore"), ["ground"]), "地面落点变化应报 ground")
	t.check(_is(Model.check(b, _mod(s, "fall", true), "restore"), ["fall"]), "掉落标记应报 fall")
	# 自动放置：目标须换位
	var au: Dictionary = _mod(s, "board", [[2, 4, 4, 1], [3, 1, 1, 0]])
	t.check(Model.check(b, au, "auto").is_empty(), "自动放置换位应通过")
	t.check(_is(Model.check(b, s, "auto"), ["target_pos"]), "源位被阻挡仍原位应报 target_pos")
	t.check(_is(Model.check(b, _mod(au, "ends", [[2, true]]), "auto"), ["ends"]), "回退路线报成功应报 ends")
	# 暂存：目标追加到地面末尾
	var st: Dictionary = _mod(s, "board", [[3, 1, 1, 0]])
	st["ground"].append([2, 0.0, 0.0, 0.0])
	t.check(Model.check(b, st, "stash").is_empty(), "暂存回退应通过")
	var st2: Dictionary = _mod(st, "ground", [[2, 0.0, 0.0, 0.0], [5, 1.5, 0.0, 0.2], [6, 2.0, 0.0, 0.0]])
	t.check(_is(Model.check(b, st2, "stash"), ["others_ground", "target_ground"]), "暂存顺序错误应报两项")
	# 丢失：missing_uid 必须位于首位
	var lo: Dictionary = _mod(s, "board", [[3, 1, 1, 0]])
	t.check(_is(Model.check(b, lo, "loss"), ["missing_uid"]), "丢失应仅报 missing_uid")
	t.check(_is(Model.check(b, _mod(lo, "clean", false), "loss"), ["missing_uid", "clean"]), "丢失时首个差异应为 missing_uid")
	t.check(_is(Model.check(b, s, "loss"), ["unexpected_return"]), "目标仍在应报意外返回")
	# 只读：输入不得被修改
	for r: String in ["restore", "empty", "show", "auto", "stash", "loss"]:
		Model.check(b, s, r)
	t.check(b == b0 and s == s0, "校验不得修改输入")
