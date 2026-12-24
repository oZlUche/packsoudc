extends RefCounted

# 单件拖放事件流核对：仅接受三种完整序列，合法返回空串，否则返回含下标的错误说明。
# 序列1: start A, finish A ok
# 序列2: start A, finish A true, start B, displaced [B] true, finish B ok
# 序列3: start A, finish A true, displaced [B, C, ...] false（至少两个受害者）

static func check(events: Array, hands: Array) -> String:
	var n: int = events.size()
	if n != 2 and n != 3 and n != 5:
		return "事件数量非法: %d（应为 2、3 或 5）" % n
	if hands.size() != n:
		return "hands 数量 %d 与事件数量 %d 不一致" % [hands.size(), n]

	var kinds: PackedStringArray = _kinds(n)

	# 逐个事件校验结构及回调时的手持 UID
	for i: int in n:
		var err: String = _check_shape(events[i], i, kinds[i])
		if err != "":
			return err
		err = _check_hand(events[i] as Array, hands[i], i, kinds[i])
		if err != "":
			return err

	# 语义校验
	var start_a: Array = events[0]
	var finish_a: Array = events[1]
	var a: int = start_a[1]
	if int(finish_a[1]) != a:
		return "事件[1] finish 的 UID %d 与 start 的 %d 不一致" % [int(finish_a[1]), a]
	if n == 2:
		return ""
	if not bool(finish_a[2]):
		return "事件[1] finish 必须成功才可继续后续事件"

	if n == 5:
		return _check_displace_one(events, a)
	return _check_displace_many(events, a)

# 根据事件数量返回期望的事件类型序列
static func _kinds(n: int) -> PackedStringArray:
	match n:
		2:
			return PackedStringArray(["start", "finish"])
		3:
			return PackedStringArray(["start", "finish", "displaced"])
		_:
			return PackedStringArray(["start", "finish", "start", "displaced", "finish"])

static func _is_uid(v: Variant) -> bool:
	return typeof(v) == TYPE_INT and int(v) > 0

# 校验单个事件的形状与字段类型
static func _check_shape(ev_v: Variant, i: int, kind: String) -> String:
	if typeof(ev_v) != TYPE_ARRAY:
		return "事件[%d] 不是数组" % i
	var ev: Array = ev_v
	var want: int = 2 if kind == "start" else 3
	if ev.size() != want:
		return "事件[%d] 长度应为 %d，实际 %d" % [i, want, ev.size()]
	if typeof(ev[0]) != TYPE_STRING or String(ev[0]) != kind:
		return "事件[%d] 类型应为 %s" % [i, kind]

	match kind:
		"start":
			if not _is_uid(ev[1]):
				return "事件[%d] start 的 UID 不是正整数" % i
		"finish":
			if not _is_uid(ev[1]):
				return "事件[%d] finish 的 UID 不是正整数" % i
			if typeof(ev[2]) != TYPE_BOOL:
				return "事件[%d] finish 的成功标记不是布尔值" % i
		_:
			if typeof(ev[1]) != TYPE_ARRAY:
				return "事件[%d] displaced 的受害者列表不是数组" % i
			var victims: Array = ev[1]
			if victims.is_empty():
				return "事件[%d] displaced 的受害者列表为空" % i
			for v: Variant in victims:
				if not _is_uid(v):
					return "事件[%d] displaced 含非正整数 UID" % i
			if typeof(ev[2]) != TYPE_BOOL:
				return "事件[%d] displaced 的标记不是布尔值" % i
	return ""

# 校验回调时手持 UID
static func _check_hand(ev: Array, hand: Variant, i: int, kind: String) -> String:
	if typeof(hand) != TYPE_INT:
		return "hands[%d] 不是整数" % i
	var expect: int = 0
	if kind == "start":
		expect = int(ev[1])
	elif kind == "displaced" and bool(ev[2]):
		var victims: Array = ev[1]
		expect = int(victims[0])
	if int(hand) != expect:
		return "hands[%d] 应为 %d，实际 %d" % [i, expect, hand]
	return ""


static func _check_displace_one(events: Array, a: int) -> String:
	var b: int = events[2][1]
	if b == a:
		return "事件[2] 不能接手拖入件自身"
	if not events[3][2] or events[3][1] != [b]:
		return "事件[3] 顶替列表或接手标记错误"
	if events[4][1] != b:
		return "事件[4] 结束的 UID 与接手件不同"
	return ""


static func _check_displace_many(events: Array, a: int) -> String:
	var victims: Array = events[2][1]
	if events[2][2] or victims.size() < 2:
		return "事件[2] 多件顶替应有至少两件且不接手"
	var seen := {}
	seen[a] = true
	for uid in victims:
		if seen.has(uid):
			return "事件[2] 顶替 UID 重复或包含拖入件"
		seen[uid] = true
	return ""
