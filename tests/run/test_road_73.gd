extends RefCounted

const RoadScript := preload("res://core/run/brutus_grit_road.gd")
const VitalityScript := preload("res://core/run/vitality.gd")
const PaymentScript := preload("res://core/run/brutus_payment.gd")


static func run_card(t: TestCase) -> void:
	_test_restore_keeps_loss(t)
	_test_actual_payment(t)
	_test_preview_and_free(t)
	_test_no_card_and_rank_lock(t)
	_test_json_roundtrip(t)
	_test_burn_and_battle_lost(t)
	_test_consume_clears(t)


static func _meta() -> Dictionary:
	return {"other": 1}


static func _record(meta: Dictionary, vitality, requested_delta: int, reason: StringName, rank: int) -> int:
	var actual: int = vitality.change(requested_delta, reason)
	RoadScript.lost(meta, actual, reason, rank)
	return actual


static func _json_roundtrip(meta: Dictionary) -> Dictionary:
	var text := JSON.stringify(meta)
	var parsed: Variant = JSON.parse_string(text)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


static func _test_restore_keeps_loss(t: TestCase) -> void:
	var meta := _meta()
	var vitality := VitalityScript.new(5, 4)
	var spent := _record(meta, vitality, -1, &"event_pay", 2)
	t.eq(spent, -1, "事件支付实际扣一颗心")
	t.eq(RoadScript.pending(meta), 10, "持两张时扣心累计10个百分点")
	var restored := _record(meta, vitality, 1, &"rest", 2)
	t.eq(restored, 1, "恢复实际回一颗心")
	t.eq(RoadScript.pending(meta), 10, "恢复不抵销已计损失")
	t.eq(meta.get("other"), 1, "不写其他布局字段")


static func _test_actual_payment(t: TestCase) -> void:
	var meta_one := _meta()
	var low := VitalityScript.new(5, 1)
	var paid_one := _record(meta_one, low, -2, &"battle_lost", 2)
	t.eq(paid_one, -1, "请求扣两心时只实付一心")
	t.eq(RoadScript.pending(meta_one), 10, "实付一心只计一次")
	var meta_two := _meta()
	var rich := VitalityScript.new(5, 3)
	var paid_two := _record(meta_two, rich, -2, &"battle_lost", 1)
	t.eq(paid_two, -2, "体力足够时实付两心")
	t.eq(RoadScript.pending(meta_two), 10, "实付两心按同场百分点相加")


static func _test_preview_and_free(t: TestCase) -> void:
	var meta := _meta()
	var vitality := VitalityScript.new(5, 3)
	var preview := _record(meta, vitality, 0, &"preview", 3)
	t.eq(preview, 0, "预览不改探索体力")
	var free := _record(meta, vitality, 0, &"free", 3)
	t.eq(free, 0, "免扣不改探索体力")
	t.eq(RoadScript.pending(meta), 0, "预览与免扣均不计入")


static func _test_no_card_and_rank_lock(t: TestCase) -> void:
	var meta := _meta()
	var vitality := VitalityScript.new(5, 4)
	_record(meta, vitality, -1, &"event_pay", 0)
	t.eq(RoadScript.pending(meta), 0, "无牌时扣心不累计")
	_record(meta, vitality, -1, &"event_pay", 1)
	t.eq(RoadScript.pending(meta), 5, "一张心按5个百分点锁定")
	_record(meta, vitality, -1, &"event_pay", 2)
	t.eq(RoadScript.pending(meta), 15, "新损失按发生时两张计10，不追溯旧损失")


static func _test_json_roundtrip(t: TestCase) -> void:
	var meta := _meta()
	var vitality := VitalityScript.new(5, 5)
	_record(meta, vitality, -1, &"erosion", 2)
	t.eq(RoadScript.pending(meta), 10, "读档前已累计")
	var loaded := _json_roundtrip(meta)
	t.eq(RoadScript.pending(loaded), 10, "JSON往返保留待用百分点")
	RoadScript.lost(loaded, -1, &"battle_lost", 1)
	t.eq(RoadScript.pending(loaded), 15, "读档后仅追加新损失")
	t.eq(RoadScript.pending(meta), 10, "往返副本不污染原字典")


static func _test_burn_and_battle_lost(t: TestCase) -> void:
	t.check(PaymentScript.REASON == &"brutus_burn", "燃命理由与支付模块一致")
	var meta := _meta()
	var vitality := VitalityScript.new(5, 3)
	var burn := _record(meta, vitality, -1, PaymentScript.REASON, 2)
	t.eq(burn, -1, "燃命实际扣一颗心")
	t.eq(RoadScript.pending(meta), 0, "燃命属于战内增益，不带入下一战")
	var defeat := _record(meta, vitality, -1, &"battle_lost", 2)
	t.eq(defeat, -1, "战败结算再实际扣一颗心")
	t.eq(RoadScript.pending(meta), 10, "仅战败后扣心带入下一战")
	RoadScript.lost(meta, -1, PaymentScript.REASON, 2)
	t.eq(RoadScript.pending(meta), 10, "燃命写账顺序不影响下一战累计")


static func _test_consume_clears(t: TestCase) -> void:
	var meta := _meta()
	var vitality := VitalityScript.new(5, 4)
	_record(meta, vitality, -1, &"event_pay", 1)
	t.eq(RoadScript.pending(meta), 5, "消耗前有累计")
	RoadScript.consume(meta)
	t.eq(RoadScript.pending(meta), 0, "正式准入后consume清空待用")
	var loaded := _json_roundtrip(meta)
	t.eq(RoadScript.pending(loaded), 0, "清空状态JSON往返仍为空")
	_record(loaded, vitality, -1, &"event_pay", 2)
	t.eq(RoadScript.pending(loaded), 10, "清空后新损失重新累计")
	var ended := _meta()
	t.eq(RoadScript.pending(ended), 0, "本趟结束或新趟无残留")
