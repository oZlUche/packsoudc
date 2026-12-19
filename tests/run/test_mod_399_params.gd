## MOD-399：说明占位键的字段来源、同名遮蔽与原 TextParams.of 逐键对照（自造资源 + 仓内事件选项构件；不改定义或模板）
extends RefCounted

const X := preload("res://core/run/mod_399/mod399_params.gd")


class Inner extends Resource:
	@export var amount: int = 5
	@export var rate: float = 4.0


class SubFirst extends Resource:
	@export var sub: Inner = Inner.new()
	@export var amount: int = 9


class OuterFirst extends Resource:
	@export var amount: int = 9
	@export var sub: Inner = Inner.new()


class Mixed extends Resource:
	@export var flag: bool = true
	@export var half: float = 2.5
	@export var whole: float = 3.0
	@export var nums: Array = [1, 2, 3]
	@export var table: Dictionary = {"max_hp": 40, "on": false, "name": "x", "pct": 0.5}
	@export var parts: Array = []
	var hidden_num: int = 77


class L5 extends Resource:
	@export var f5: int = 5


class L4 extends Resource:
	@export var f4: int = 4
	@export var next: L5 = L5.new()


class L3 extends Resource:
	@export var f3: int = 3
	@export var next: L4 = L4.new()


class L2 extends Resource:
	@export var f2: int = 2
	@export var next: L3 = L3.new()


class L1 extends Resource:
	@export var f1: int = 1
	@export var next: L2 = L2.new()


class L0 extends Resource:
	@export var f0: int = 0
	@export var next: L1 = L1.new()


class IntKey extends Resource:
	@export var table: Dictionary = {3: 1, "ok": 2}


static func _money(n: int) -> ChangeMoney:
	var m := ChangeMoney.new()
	m.amount = n
	return m


static func _opt(order: Array) -> EventOption:
	var o := EventOption.new()
	var outs: Array[EventOutcome] = []
	for x in order:
		outs.append(x)
	o.outcomes = outs
	return o


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原键表照出；未知键留；存读回")
	var o := OuterFirst.new()
	t.eq(String(X.look(o)["why"]), "", "缺省开")
	var off := X.look(o, {"text.param_source_detail": false})
	t.check(off["why"] == "off" and off["params"]["amount"] == 9 and not off.has("rows"), "关：原键表照出")
	t.eq(String(X.look(o, {"text.param_source_detail": 0})["why"]), "invalid", "非布尔")
	var c := Mod399Config.from({"text.param_source_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod399Run.restore(JSON.parse_string(JSON.stringify(Mod399Run.save(c)))).why(), "off", "存读回")


static func run_shadow(t: TestCase) -> void:
	t.begin("外层与子资源同键：谁先声明谁赢（子资源声明在前时子资源的值进说明）")
	var a := X.compare(SubFirst.new())
	t.check(bool(a["same"]), "与原一致：%s" % str(a))
	t.eq(a["host"]["amount"], 5, "子资源在前：amount = 子资源的 5（外层 9 被遮）")
	var sh := X.shadows(X.trace(SubFirst.new()))
	t.check(sh.size() == 1 and sh[0]["path"] == "amount" and sh[0]["shadowed_by"] == "sub.amount", "遮蔽：外层 amount 被 sub.amount 遮")
	var b := X.compare(OuterFirst.new())
	t.check(bool(b["same"]) and b["host"]["amount"] == 9, "外层在前：amount = 9")
	t.eq(b["host"]["rate"], 4, "4.0 → 4（整数显示）")


static func run_types(t: TestCase) -> void:
	t.begin("字典数值与布尔、普通数组多个元素、数字数组、整数浮点、没导出的变量")
	var m := Mixed.new()
	var i1 := Inner.new()
	i1.amount = 11
	var i2 := Inner.new()
	i2.amount = 22
	m.parts = [i1, i2]
	var r := X.compare(m)
	t.check(bool(r["same"]), "与原一致：%s" % str(r))
	var h: Dictionary = r["host"]
	t.check(not h.has("flag") and not h.has("on"), "布尔字段、字典里的布尔都不进")
	t.check(h["max_hp"] == 40 and h["pct"] == 0.5 and not h.has("name"), "字典数值直接用键名（不加前缀），文字值不进")
	t.check(h["half"] == 2.5 and typeof(h["whole"]) == TYPE_INT and h["whole"] == 3, "2.5 照旧，3.0 → 3")
	t.check(not h.has("nums"), "数字数组整列不进")
	t.eq(h["amount"], 11, "普通对象数组只取第一个元素的字段（11），第二个（22）不进")
	var later := X.trace(m).filter(func(x): return x["skip"] == "later_plain")
	t.eq(later.size(), 1, "第二个普通元素记为没进来")
	t.eq(h.get("hidden_num"), 77, "没导出的脚本变量也进了键表")
	var hid := X.trace(m).filter(func(x): return x["path"] == "hidden_num")
	t.check(hid.size() == 1 and not bool(hid[0]["exported"]), "独立记下它没导出")


static func run_registered(t: TestCase) -> void:
	t.begin("注册类型前缀：同类型出现几次取第一个；交换次序后换成另一个值")
	var p := PassTime.new()
	p.actions = 2
	var o := _opt([_money(7), _money(9), p])
	var r := X.compare(o)
	t.check(bool(r["same"]), "与原一致：%s" % str(r))
	t.eq(r["host"]["change_money_amount"], 7, "change_money_amount = 第一个 7")
	t.eq(r["host"]["pass_time_actions"], 2, "pass_time_actions = 2")
	t.eq(r["host"]["change_money_reward_price_mult"], 1, "倍率 1.0 → 1")
	t.check(not r["host"].has("amount"), "注册构件的字段不落无前缀键")
	var o2 := _opt([p, _money(9), _money(7)])
	var r2 := X.compare(o2)
	t.check(bool(r2["same"]) and r2["host"]["change_money_amount"] == 9, "交换次序：change_money_amount → 9")
	var sh := X.shadows(X.trace(o2)).map(func(x): return x["path"])
	t.check(sh.has("outcomes[2].amount"), "被遮的是 outcomes[2].amount：%s" % str(sh))


static func run_depth(t: TestCase) -> void:
	t.begin("递归上限两侧：第 4 层进、第 5 层不进")
	var r := X.compare(L0.new())
	t.check(bool(r["same"]), "与原一致：%s" % str(r))
	t.check(r["host"].has("f4") and not r["host"].has("f5"), "f4 进、f5 不进：%s" % str(r["host"].keys()))
	t.check(X.trace(L0.new()).any(func(x): return x["skip"] == "too_deep"), "独立记下超深")


static func run_render(t: TestCase) -> void:
	t.begin("渲染：自己字段给的、样式、外部上下文才有的、未解析的分列；空值不填")
	var p := PassTime.new()
	p.actions = 3
	var o := _opt([_money(-12), p])
	var e := X.explain("{b}花{change_money_amount|abs}{/b}，等{pass_time_actions}步，{reward_name}{nothing}", o)
	var kinds := {}
	for x in e["tokens"]:
		kinds[x["token"]] = x["kind"]
	t.eq(kinds, {"b": "format", "change_money_amount|abs": "own", "/b": "format", "pass_time_actions": "own", "reward_name": "outside", "nothing": "outside"}, "四类分列")
	t.check(String(e["rendered"]).contains("[b]花12[/b]") and String(e["rendered"]).contains("等3步"), "取绝对值、取值都对：%s" % e["rendered"])
	t.eq(e["left"], ["reward_name", "nothing"], "只靠自己字段时，外部键原样留着")
	t.eq(e["tokens"][1]["from"], "outcomes[0].amount", "来源路径")
	var ctx := TextTemplate.option_context({"change_money_amount": 99}, o)
	t.eq(ctx["change_money_amount"], 99, "事件屏上下文与选项字段同名：屏上下文赢（选项自己的 -12 被遮）")
	t.eq(TextTemplate.render("{x}", {"x": null}), "{x}", "空值：原样留下")


static func run_hazard(t: TestCase) -> void:
	t.begin("字典整数键：原 TextParams 会报脚本错（只预测，不实调）")
	t.eq(X.hazards(IntKey.new()), ["table{3}"], "标出 table{3}")
	t.check(X.hazards(Mixed.new()).is_empty(), "字符串键没事")
