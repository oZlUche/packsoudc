extends RefCounted

const PaymentScript := preload("res://core/run/brutus_payment.gd")
const VitalityScript := preload("res://core/run/vitality.gd")
const BattleResultScript := preload("res://core/battle/battle_result.gd")
const BURN_REASON := &"brutus_burn"


static func run_card(t: TestCase) -> void:
	_test_prepare_cases(t)
	_test_settle_paid_once(t)
	_test_settle_rejections(t)
	_test_replay_does_not_keep_payment(t)
	_test_spec_fields(t)


static func _test_prepare_cases(t: TestCase) -> void:
	var two := VitalityScript.new(5, 2)
	var me_two := _spec(true)
	PaymentScript.prepare(me_two, two, 1)
	t.check(BrutusBattle.of(me_two).burn, "两颗心且有代价时允许燃命")
	t.check(two.current == 2, "准入不改变探索体力")

	var fatal := VitalityScript.new(5, 2)
	var me_fatal := _spec(true)
	PaymentScript.prepare(me_fatal, fatal, -1)
	t.check(BrutusBattle.of(me_fatal).burn, "负数必死核心在两颗心时允许燃命")
	t.check(fatal.current == 2, "必死核心准入不扣心")

	var one := VitalityScript.new(5, 1)
	var me_one := _spec(true)
	PaymentScript.prepare(me_one, one, 1)
	t.check(not BrutusBattle.of(me_one).burn, "只有一颗心时不允许燃命")
	t.check(one.current == 1, "拒绝准入不改变体力")

	var zero := VitalityScript.new(5, 2)
	var me_zero := _spec(true)
	PaymentScript.prepare(me_zero, zero, 0)
	t.check(not BrutusBattle.of(me_zero).burn, "零代价场排除燃命")
	t.check(zero.current == 2, "零代价场不改变体力")

	var unselected := VitalityScript.new(5, 2)
	var me_unselected := _spec(false)
	PaymentScript.prepare(me_unselected, unselected, 1)
	t.check(not BrutusBattle.of(me_unselected).burn, "未选燃命保持关闭")

	var me_no_vitality := _spec(true)
	PaymentScript.prepare(me_no_vitality, null, 1)
	t.check(not BrutusBattle.of(me_no_vitality).burn, "无体力容器时关闭燃命")


static func _test_settle_paid_once(t: TestCase) -> void:
	var vit := VitalityScript.new(5, 2)
	var reasons: Array = []
	var listener := func(_current: int, _maximum: int, _delta: int, reason: StringName) -> void:
		reasons.append(reason)
	vit.changed.connect(listener)

	var result := BattleResultScript.new()
	BrutusBattle.of(result).spent_life = true
	var first: bool = PaymentScript.settle(result, vit)
	t.check(first, "有效凭据首次结算成功")
	t.check(vit.current == 1, "首次结算只扣一颗心")
	t.check(BrutusBattle.of(result).spent_life, "结算保留触发事实")
	t.check(BrutusBattle.of(result).settled, "首次结算标记已支付")
	t.check(reasons.size() == 1, "实付只发出一次体力变化")
	t.check(reasons.size() == 1 and reasons[0] == BURN_REASON, "实付理由为 brutus_burn")

	var second: bool = PaymentScript.settle(result, vit)
	t.check(not second, "重复结算被拒绝")
	t.check(vit.current == 1, "重复结算不再次扣心")
	t.check(reasons.size() == 1, "重复结算不再次发出变化")


static func _test_settle_rejections(t: TestCase) -> void:
	var no_evidence := BattleResultScript.new()
	var vit_no := VitalityScript.new(5, 2)
	t.check(not PaymentScript.settle(no_evidence, vit_no), "无触发凭据不支付")
	t.check(vit_no.current == 2, "无凭据不改变体力")
	t.check(not BrutusBattle.of(no_evidence).settled, "无凭据不标记已支付")

	var malformed := BattleResultScript.new()
	BrutusBattle.of(malformed).spent_life = true
	var vit_one := VitalityScript.new(5, 1)
	t.check(not PaymentScript.settle(malformed, vit_one), "不足两颗心的异常凭据拒绝实付")
	t.check(vit_one.current == 1, "异常凭据不扣到零心")
	t.check(not BrutusBattle.of(malformed).settled, "未实付不标记已支付")

	var valid := BattleResultScript.new()
	BrutusBattle.of(valid).spent_life = true
	t.check(not PaymentScript.settle(valid, null), "无体力容器不实付")
	t.check(not BrutusBattle.of(valid).settled, "无体力容器不标记已支付")
	t.check(not PaymentScript.settle(null, VitalityScript.new(5, 2)), "空结果不实付")


static func _test_replay_does_not_keep_payment(t: TestCase) -> void:
	var live := BattleResultScript.new()
	live.winner = 0
	live.duration = 123
	BrutusBattle.of(live).spent_life = true
	BrutusBattle.of(live).settled = true

	var saved: Dictionary = live.to_dict()
	t.check(not saved.has("brutus_paid"), "序列化不保存 brutus_paid")
	t.check(not saved.has("brutus_settled"), "序列化不保存 brutus_settled")

	var replay := BattleResultScript.from_dict(saved)
	t.check(not BrutusBattle.of(replay).spent_life, "回放恢复后无实付凭据")
	t.check(not BrutusBattle.of(replay).settled, "回放恢复后未标记已支付")

	var vit := VitalityScript.new(5, 2)
	t.check(not PaymentScript.settle(replay, vit), "回放不重复扣心")
	t.check(vit.current == 2, "回放不改变探索体力")


static func _test_spec_fields(t: TestCase) -> void:
	var me := _spec(false)
	BrutusBattle.of(me).recover = true
	BrutusBattle.of(me).ember = 5
	t.check(BrutusBattle.of(me).recover, "破甲回生字段可写")
	t.check(BrutusBattle.of(me).ember == 5, "余烬字段范围为五级")
	var empty := BattleResultScript.new()
	t.check(not BrutusBattle.of(empty).spent_life, "BattleResult 默认无燃命凭据")
	t.check(not BrutusBattle.of(empty).settled, "BattleResult 默认未支付")


static func _spec(selected_burn: bool) -> CombatantSpec:
	var me := CombatantSpec.new()
	BrutusBattle.of(me).burn = selected_burn
	return me


static func run_reentry(t: TestCase) -> void:
	t.begin("扣心回调重入")
	var v := Vitality.new(5, 4)
	var result := BattleResult.new()
	BrutusBattle.of(result).spent_life = true
	var nested_results: Array = []
	v.changed.connect(func(_a, _b, _c, _reason): nested_results.append(PaymentScript.settle(result, v)), Object.CONNECT_ONE_SHOT)
	t.check(PaymentScript.settle(result, v), "首次已付")
	t.eq(v.current, 3, "同一凭据只能扣一次")
	t.check(BrutusBattle.of(result).settled, "重入后凭据标记为已支付")
	t.check(nested_results.size() == 1, "同步回调只重入一次")
	t.check(nested_results.size() == 1 and not nested_results[0], "重入结算被拒绝")
	t.eq(v.current, 3, "重入不能再扣心")
