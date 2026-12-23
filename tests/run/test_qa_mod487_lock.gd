extends RefCounted
## QA-Entrust-Coverage #main487 MOD-487：选项的失败条件没写说明（describe_in 为空）时不能放行。
## 反例（检验线 1838.txt silent 组）：条件为假、说明空串 → option_state ok、choose 成功并扣 7。
## 修后回落已有的本地化通用理由 cond.not_met：灰掉、choose 拒绝、不扣费、不执行后果、事件仍挂起；
## 有说明的失败、全部通过、后果禁止三组对照不变，正常选项只执行一次。

const N := preload("res://tests/ui/test_node_screens.gd")
const S := preload("res://tests/run/flow_support.gd")


class Cond extends EventCondition:
	var good := false
	var why := ""
	var calls := 0
	func check(_ctx: EventContext) -> bool:
		calls += 1
		return good
	func describe() -> String:
		return why


class Result extends EventOutcome:
	var why := ""
	var calls := 0
	var ran := 0
	func blocked_reason(_ctx: EventContext) -> String:
		calls += 1
		return why
	func apply(_ctx: EventContext) -> void:
		ran += 1


## 一局：一个选项，条件 [param conds]，后果 b、c、扣 7 金。返回观测
static func _probe(content: TestSupport.Content, tag: String, conds: Array, b_why: String) -> Dictionary:
	var f: GameFlow = S.flow(content, "qa487" + tag)
	var run: RunState = f.begin(content.chapter, N._kit(content), 7)
	f.pick_spawn(run.map.entry_ids[0])
	var e := run.events
	var node := run.current_node()
	run.wallet.earn(50, &"qa")
	var d := EventDef.new()
	d.id = &"probe487"
	var opt := EventOption.new()
	d.options.append(opt)
	var b := Result.new()
	b.why = b_why
	var c := Result.new()
	for cond in conds:
		opt.requires.append(cond)
	opt.outcomes.append(b)
	opt.outcomes.append(c)
	var money := ChangeMoney.new()
	money.amount = -7
	opt.outcomes.append(money)
	e.event_defs[d.id] = d
	e.set_pending(node, d, &"event")
	var why := opt.locked_reason(e._event_ctx(node))
	var state := e.option_state(0)
	var before := run.wallet.balance
	var first := e.choose(0)
	var again := e.choose(0)
	return {"why": why, "state": state, "first": first, "again": again, "paid": before - run.wallet.balance,
		"pending": not e.pending.is_empty(), "b_calls": b.calls, "ran": [b.ran, c.ran]}


static func _cond(good: bool, why: String) -> Cond:
	var a := Cond.new()
	a.good = good
	a.why = why
	return a


static func _refused(t: TestCase, g: Dictionary, tag: String) -> void:
	t.eq(g["state"]["ok"], false, tag + "：选项灰掉")
	t.eq(g["first"], false, tag + "：choose 拒绝")
	t.eq(g["again"], false, tag + "：再点仍拒绝")
	t.eq(g["paid"], 0, tag + "：不扣费")
	t.eq(g["ran"], [0, 0], tag + "：后果都没执行")
	t.eq(g["pending"], true, tag + "：事件仍挂起")


static func run_silent(t: TestCase) -> void:
	t.begin("MOD-487 失败条件没写说明：回落通用理由并拒绝")
	var content := N._content()
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var generic := UiText.t("cond.not_met")
		for blank in ["", "  "]:
			var a := _cond(false, blank)
			var g := _probe(content, "silent%s%d" % [lang, blank.length()], [a], "")
			var tag := "%s 说明「%s」" % [lang, blank]
			t.eq(g["why"], generic, tag + "：locked_reason 是通用理由")
			t.eq(g["state"]["why"], generic, tag + "：option_state 同一句")
			_refused(t, g, tag)
			t.eq(g["b_calls"], 0, tag + "：条件没过就停，不再问后果")
	UiText.lang = keep
	t.eq(UiText.lang, keep, "语言复原")


static func run_first_fail_stops(t: TestCase) -> void:
	t.begin("MOD-487 首个失败即停：后面的条件不再检查")
	var content := N._content()
	var a := _cond(false, "")
	var z := _cond(false, "后面的说明")
	var g := _probe(content, "first", [a, z], "")
	t.eq(g["why"], UiText.t("cond.not_met"), "取第一条（静默）的通用理由，不取第二条的说明")
	t.eq(z.calls, 0, "第二条条件一次都没检查")
	_refused(t, g, "两条失败")
	var ok1 := _cond(true, "")
	var z2 := _cond(false, "")
	var g2 := _probe(content, "second", [ok1, z2], "")
	t.eq(g2["why"], UiText.t("cond.not_met"), "第一条过、第二条静默失败也回落通用理由")
	_refused(t, g2, "第二条静默失败")


static func run_controls(t: TestCase) -> void:
	t.begin("MOD-487 对照：有说明的失败、全部通过、后果禁止不变")
	var content := N._content()
	var r := _probe(content, "reason", [_cond(false, "no")], "forbidden")
	t.eq(r["why"], "no", "有说明的失败：照用条件自己的说明")
	_refused(t, r, "有说明的失败")
	t.eq(r["b_calls"], 0, "有说明的失败：不问后果")
	var ok := _probe(content, "ok", [_cond(true, "")], "")
	t.eq(ok["why"], "", "全部通过：能选")
	t.eq(ok["state"]["ok"], true, "全部通过：option_state ok")
	t.eq(ok["first"], true, "全部通过：choose 成功")
	t.eq(ok["again"], false, "全部通过：再点不重复")
	t.eq(ok["paid"], 7, "全部通过：只扣一次 7")
	t.eq(ok["ran"], [1, 1], "全部通过：每个后果只执行一次")
	var none := _probe(content, "none", [], "")
	t.eq(none["first"], true, "没有条件：能选")
	t.eq(none["paid"], 7, "没有条件：扣 7")
	var bl := _probe(content, "blocked", [_cond(true, "")], "forbidden")
	t.eq(bl["why"], "forbidden", "后果禁止：理由是后果的")
	_refused(t, bl, "后果禁止")


## 正式登记的条件：默认实例的说明都不为空（缺说明只出现在测试替身里）；修后即使为空也走通用理由
static func run_registered(t: TestCase) -> void:
	t.begin("MOD-487 正式条件的说明")
	var empty: Array = []
	for id in RunRegistry.EVENT_CONDITIONS:
		var script: Script = load(RunRegistry.EVENT_CONDITIONS[id])
		var c := script.new() as EventCondition
		if c == null:
			continue
		if c.describe().strip_edges() == "":
			empty.append(String(id))
	t.eq(empty, [], "登记的 %d 种条件默认实例说明非空 %s" % [RunRegistry.EVENT_CONDITIONS.size(), empty])
