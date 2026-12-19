extends RefCounted
## MOD-487：条件与后果同时阻止事件时的首条原因。真实 NodeEvents（option_state / 副本 choose）+ 可记录的通用条件与后果，对照独立判定。

const K := preload("res://core/run/mod_487/mod487_keys.gd")
const P := preload("res://core/run/mod_487/mod487_probe.gd")
const B := preload("res://core/run/mod_487/mod487_bench.gd")


## 一行：宿主 option_state 与独立判定逐项对照；返回两边
static func _row(t: TestCase, label: String, spec: Dictionary) -> Dictionary:
	var b := B.make(spec)
	var h := b.state(0)
	var o := b.own()
	t.eq([h.why, h.order], [o.why, o.order], label + "：原因与查询先后一致")
	return {"h": h, "o": o, "b": b}


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")


## 空槽：null 条件与 null 后果跳过
static func run_blank_slots(t: TestCase) -> void:
	var r := _row(t, "空槽", {"c": [null, ["a", true, "A"]], "o": [null, ["x", ""]]})
	t.eq([r.h.ok, r.h.order], [true, ["check:a", "blocked:x"]], "空槽不查，余下照查，可选")


## 多项失败：停在首条失败的条件，后面的条件和后果都不查
static func run_multi_fail(t: TestCase) -> void:
	var r := _row(t, "两条件都不过 + 后果阻止", {"c": [["a", false, "need A"], ["b", false, "need B"]], "o": [["x", "no X"]]})
	t.eq([r.h.ok, r.h.why, r.h.order], [false, "need A", ["check:a", "describe:a"]], "首条条件原因，提前结束")
	var s := _row(t, "首条过、次条不过", {"c": [["a", true, "need A"], ["b", false, "need B"]], "o": [["x", "no X"]]})
	t.eq(s.h.order, ["check:a", "check:b", "describe:b"], "条件先于后果")


## 条件通过，两项后果都禁止：取第一项后果的说明
static func run_two_outcomes(t: TestCase) -> void:
	var r := _row(t, "两项后果都禁止", {"c": [["a", true, "A"]], "o": [["x", "no X"], ["y", "no Y"]]})
	t.eq([r.h.ok, r.h.why, r.h.order], [false, "no X", ["check:a", "blocked:x"]], "第一项后果的说明，第二项不查")
	t.eq(r.o.stage, "outcome", "独立账：停在后果")


## 切换顺序：首条原因跟着变
static func run_swap(t: TestCase) -> void:
	var a := _row(t, "A 在前", {"c": [["a", false, "need A"], ["b", false, "need B"]]})
	var b := _row(t, "B 在前", {"c": [["b", false, "need B"], ["a", false, "need A"]]})
	t.eq([a.h.why, b.h.why], ["need A", "need B"], "首条原因随次序")
	var c := _row(t, "后果 Y 在前", {"o": [["y", "no Y"], ["x", "no X"]]})
	t.eq(c.h.why, "no Y", "后果同理")


## 说明为空：宿主把空说明当成能选
static func run_empty_reason(t: TestCase) -> void:
	var spec := {"c": [["a", false, ""]], "o": [["x", "no X"]]}
	var b := B.make(spec)
	var h := b.state(0)
	var o := b.own()
	t.eq([h.ok, h.why, h.order], [true, "", ["check:a", "describe:a"]], "条件不过但说明为空：宿主立即返回空串 = 可选，连会阻止的后果也不再查")
	t.eq([o.eligible, o.stage], [false, "cond"], "独立账：不可选（停在条件）")
	var c := b.choose_copy(0)
	t.eq([c.ret, c.order, c.pending], [true, ["check:a", "describe:a", "apply:x"], false], "副本 choose 照样执行本应阻止的后果、事件了结（宿主发现）")
	var spec2 := {"c": [["a", false, ""], ["b", false, "need B"]]}
	var h2 := B.make(spec2).state(0)
	t.eq([h2.ok, h2.why], [true, ""], "后面还有带说明的失败条件也不查：仍判可选")


## 重新满足：同一选项从被拒到可选
static func run_refill(t: TestCase) -> void:
	var b := B.make({"c": [["a", false, "need A"]], "o": [["x", ""]]})
	t.eq(b.state(0).ok, false, "先被拒")
	(b.opt.requires[0] as P.Cond).pass_ = true
	var h := b.state(0)
	t.eq([h.ok, h.why, h.order], [true, "", ["check:a", "blocked:x"]], "条件改过后重新取值：可选")


## 被拒无副作用；索引越界
static func run_refused(t: TestCase) -> void:
	var b := B.make({"c": [["a", true, "A"]], "o": [["x", "no X"], ["y", ""]]})
	var c := b.choose_copy(0)
	t.eq([c.ret, c.pending, c.steps], [false, true, 0], "后果阻止：choose 返回假，事件仍挂，不耗行动点")
	t.check(not c.order.has("apply:x") and not c.order.has("apply:y"), "被拒时一项后果都没执行")
	var ok := b.choose_copy(1)
	t.eq([ok.ret, ok.pending], [true, false], "无条件那项照选")
	for i in [-1, 2, 99]:
		var st := b.state(i)
		t.eq([st.ok, st.order], [false, []], "越界 %d：不可选，不查任何条件" % i)
		t.eq(b.choose_copy(i).ret, false, "越界 %d：choose 返回假" % i)
	t.eq(b.state(-1).why, UiText.t("node.no_option"), "越界原因是固定一句")


## 中英 label_for 与 hint_for 回退；提示不进资格
static func run_texts(t: TestCase) -> void:
	var spec := {"c": [["a", false, "need A"]], "label": "Go", "labels": {"zh": "前进"}, "hint": "base hint", "hints": {"en": "en hint"}}
	var b := B.make(spec)
	t.eq([b.opt.label_for("zh"), b.opt.label_for("en")], ["前进", "Go"], "label_for：zh 有译文，en 回落 label")
	t.eq([b.opt.hint_for("zh"), b.opt.hint_for("en")], ["base hint", "en hint"], "hint_for：zh 回落 hint_when_hidden，en 有译文")
	t.eq(b.state(0).why, "need A", "option_state 的原因仍是条件说明，不是隐藏提示")
	var c := B.make({"c": [["a", true, "need A"]], "label": "Go", "labels": {}, "hint": "base hint", "hints": {}})
	t.eq(c.state(0).ok, true, "写了提示也不影响资格")
	t.eq([b.opt.hide_when_locked, c.opt.hide_when_locked], [false, false], "只记录隐藏配置（默认灰掉），不推断界面")


## 明细关：宿主结果不变；两轮隔离重放
static func run_off_replay(t: TestCase) -> void:
	var spec := {"c": [["a", true, "A"], ["b", false, "need B"]], "o": [["x", "no X"]]}
	var outs: Array = []
	for raw in [{}, {K.KEY: false}, {K.KEY: 0.0}]:
		var b := B.make(spec, raw)
		outs.append([b.state(0), b.choose_copy(0), b.choose_copy(1)])
		t.eq(b.own().is_empty(), not raw.is_empty(), "明细 %s" % str(raw))
	t.eq([outs[1], outs[2]], [outs[0], outs[0]], "开、关、非布尔宿主结果一致")
	var reps: Array = []
	for _n in 2:
		var b := B.make(spec)
		reps.append(JSON.stringify([b.state(0), b.own(), b.choose_copy(0)]))
	t.eq(reps[0], reps[1], "两轮隔离重放逐字一致")
