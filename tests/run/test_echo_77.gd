extends RefCounted

const StarEcho = preload("res://core/run/star_echo.gd")

static func run_card(t: TestCase) -> void:
	var seq: Dictionary = {"visits": [], "ready": {}, "seen": {}}
	StarEcho.award(seq, "orion", 0)
	t.eq(StarEcho.remaining(seq, "orion"), 1, "零层余晖仍保留基础一次")
	StarEcho.award(seq, "orion", 0)
	t.eq(StarEcho.remaining(seq, "orion"), 1, "零层同名重复成座不叠加")
	t.check(StarEcho.spend(seq, "orion"), "零层应能消费基础一次")
	t.eq(StarEcho.remaining(seq, "orion"), 0, "消费后余次归零")
	t.check(not StarEcho.spend(seq, "orion"), "没有余次时消费必须失败")

	seq = {"ready": {}}
	StarEcho.award(seq, "orion", 1)
	t.eq(StarEcho.remaining(seq, "orion"), 2, "一层首次成座应连续兑现两次")
	StarEcho.award(seq, "orion", 1)
	t.eq(StarEcho.remaining(seq, "orion"), 2, "同一星座余次取较大值而不相加")
	StarEcho.award(seq, "libra", 1)
	t.eq(StarEcho.remaining(seq, "libra"), 1, "一层名额耗尽后其他星座只给基础一次")
	t.check(StarEcho.spend(seq, "orion"), "一层第一次消费应成功")
	t.eq(StarEcho.remaining(seq, "orion"), 1, "第一次消费后应剩一次")
	t.check(StarEcho.spend(seq, "orion"), "一层第二次消费应成功")
	t.eq(StarEcho.remaining(seq, "orion"), 0, "两次消费后余次归零")
	t.eq(StarEcho.remaining(seq, "libra"), 1, "消费一个星座不应影响另一个星座")

	seq = {"ready": {}}
	StarEcho.award(seq, "orion", 2)
	StarEcho.award(seq, "libra", 2)
	StarEcho.award(seq, "traveler", 2)
	t.eq(StarEcho.remaining(seq, "orion"), 2, "二层第一个星座应获得两次")
	t.eq(StarEcho.remaining(seq, "libra"), 2, "二层不同星座应各自保存两次")
	t.eq(StarEcho.remaining(seq, "traveler"), 1, "二层第三次成座超过上限后只给基础一次")

	seq = {"ready": {}}
	StarEcho.award(seq, "orion", 2)
	StarEcho.award(seq, "orion", 2)
	t.check(StarEcho.spend(seq, "orion"), "二层重复成座后仍可消费")
	t.eq(StarEcho.remaining(seq, "orion"), 1, "二层重复成座后应剩一次")
	StarEcho.award(seq, "orion", 2)
	t.eq(StarEcho.remaining(seq, "orion"), 2, "同名消费后再成座应用掉未浪费的第二名额")
	StarEcho.award(seq, "libra", 2)
	t.eq(StarEcho.remaining(seq, "libra"), 1, "二层名额全部使用后新星座只给基础一次")

	seq = {"ready": {}}
	StarEcho.award(seq, "orion", 9)
	StarEcho.award(seq, "libra", 9)
	StarEcho.award(seq, "traveler", 9)
	t.eq(StarEcho.remaining(seq, "orion"), 2, "超上限层数仍封顶为两次余次")
	t.eq(StarEcho.remaining(seq, "libra"), 2, "超上限层数第二个星座仍正常")
	t.eq(StarEcho.remaining(seq, "traveler"), 2, "超上限层数第三个星座仍正常")
	t.check(StarEcho.spend(seq, "orion"), "三层上限消费应成功")
	StarEcho.award(seq, "orion", 9)
	t.eq(StarEcho.remaining(seq, "orion"), 1, "三层名额耗尽后同名再成座不再增加到两次")

	seq = {"ready": {"orion": true, "libra": false}}
	t.eq(StarEcho.remaining(seq, "orion"), 1, "旧档布尔真应读作一次余次")
	t.eq(StarEcho.remaining(seq, "libra"), 0, "旧档布尔假应读作零次余次")
	t.check(StarEcho.spend(seq, "orion"), "旧档布尔真应可消费一次")
	t.eq(StarEcho.remaining(seq, "orion"), 0, "旧档消费后归零")
	t.check(not StarEcho.spend(seq, "orion"), "旧档消费后不能再次消费")
	t.check(not StarEcho.spend(seq, "libra"), "旧档布尔假不能消费")

	seq = {"ready": {"orion": true}}
	StarEcho.award(seq, "orion", 1)
	t.eq(StarEcho.remaining(seq, "orion"), 2, "旧档一次余次可被余晖强化为两次")
	t.check(StarEcho.spend(seq, "orion"), "旧档强化后第一次消费成功")
	t.check(StarEcho.spend(seq, "orion"), "旧档强化后第二次消费成功")
	t.check(not StarEcho.spend(seq, "orion"), "旧档强化额度用完后消费失败")

	seq = {"ready": {}}
	StarEcho.award(seq, "", 3)
	t.eq(StarEcho.remaining(seq, ""), 0, "空星座键不应创建余次")
	t.check(not StarEcho.spend(seq, "missing"), "缺失星座消费必须失败")
	StarEcho.award(seq, "traveler", 0)
	t.eq(StarEcho.remaining(seq, "traveler"), 1, "缺少ready字典时应自动建立并发放基础一次")

	seq = {"visits": [], "ready": {}, "seen": {}}
	StarEcho.award(seq, "orion", 2)
	StarEcho.award(seq, "libra", 2)
	var encoded := JSON.stringify(seq)
	t.check(not encoded.is_empty(), "余晖状态必须可序列化为JSON")
	var parsed: Variant = JSON.parse_string(encoded)
	t.check(parsed is Dictionary, "余晖状态JSON往返后仍应为字典")
	if parsed is Dictionary:
		var loaded: Dictionary = parsed
		t.eq(StarEcho.remaining(loaded, "orion"), 2, "JSON往返后猎户座余次保持两次")
		t.eq(StarEcho.remaining(loaded, "libra"), 2, "JSON往返后天秤座余次保持两次")
		t.check(StarEcho.spend(loaded, "orion"), "JSON往返后消费应成功")
		t.eq(StarEcho.remaining(loaded, "orion"), 1, "JSON往返后消费应只减一次")
		StarEcho.award(loaded, "traveler", 2)
		t.eq(StarEcho.remaining(loaded, "traveler"), 1, "JSON往返后仍记得本图强化名额已满")
		var encoded_again := JSON.stringify(loaded)
		var parsed_again: Variant = JSON.parse_string(encoded_again)
		t.check(parsed_again is Dictionary, "消费后的余晖状态仍可完成JSON往返")
		if parsed_again is Dictionary:
			var loaded_again: Dictionary = parsed_again
			t.eq(StarEcho.remaining(loaded_again, "orion"), 1, "二次JSON往返后余次保持一致")
			t.eq(StarEcho.remaining(loaded_again, "libra"), 2, "二次JSON往返后其他星座保持一致")

	var legacy_value: Variant = JSON.parse_string(JSON.stringify({"ready": {"traveler": true}}))
	t.check(legacy_value is Dictionary, "旧档布尔数据JSON往返后应为字典")
	if legacy_value is Dictionary:
		var legacy: Dictionary = legacy_value
		t.eq(StarEcho.remaining(legacy, "traveler"), 1, "旧档布尔JSON往返后仍读作一次")
		t.check(StarEcho.spend(legacy, "traveler"), "旧档布尔JSON往返后应能消费")
		t.eq(StarEcho.remaining(legacy, "traveler"), 0, "旧档布尔JSON往返消费后归零")
