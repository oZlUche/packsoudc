## MOD-243 状态转化、复制和保底层数（[Mod243Config] [Mod243Convert] [Mod243Run]）：真实中毒 / 剧毒 / 寒冷 / 麻痹 / 流血，
## 原 ConvertStatus.apply → RemoveStatus.take → ApplyStatus.give；低比例、取整、同源同目标、缺源、全部 / 部分保底、复制、系统层、双方、反应；
## 核移除与施加事件及最终层数，关明细时层数与事件相同。
extends RefCounted

const S := preload("res://tests/battle/test_status_synergy.gd")


static func _b(id: String) -> BuffDef:
	return ContentLibrary.buffs().get(StringName(id), null)


static func _setup() -> Dictionary:
	var ctx := S._ctx([], [])
	var rc := RuleContext.create(ctx, ctx.sides[0], null)
	return {"ctx": ctx, "rc": rc}


static func _give(rc: RuleContext, side: int, id: String, n: int) -> void:
	ApplyStatus.give(rc, rc.battle.sides[side], _b(id), n)


static func _cv(from: String, to: String, ratio: float = 1.0, keep: bool = false, target: int = CombatEffect.Target.OPPONENT) -> ConvertStatus:
	var e := ConvertStatus.new()
	e.from = StringName(from)
	e.to = _b(to) if to != "" else null
	e.ratio = ratio
	e.keep_from = keep
	e.target = target as CombatEffect.Target
	return e


static func _row(res: Dictionary, side: int = 1) -> Dictionary:
	for r in res.get("rows", []):
		if int(r["side"]) == side:
			return r
	return {}


static func _names(r: Dictionary) -> Array:
	return (r["events"] as Array).map(func(e: Dictionary) -> String: return "%s %d" % [String(e["name"]), int(e["payload"].get("delta", 0))])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-243 · 开关：缺省开，关 / 非布尔只停明细，未知键留着，存读")
	t.eq(Mod243Config.from({}).why(), "", "缺省开")
	t.eq(Mod243Config.from({"convert.detail": false}).why(), "off", "关")
	t.eq(Mod243Config.from({"convert.detail": "yes"}).why(), "invalid", "非布尔")
	t.eq(Mod243Config.from({"convert.detail": true, "x": 1}).unknown, {"x": 1}, "未知键留着")
	t.eq(Mod243Run.restore(Mod243Run.save(Mod243Config.from({"convert.detail": false}))).why(), "off", "存读")
	t.eq(Mod243Run.restore({}).why(), "", "旧档：开")


static func run_low_ratio_round(t: TestCase) -> void:
	t.begin("MOD-243 · 低比例与取整：3 层 × 0.1 → 请求 1（至少 1）；3 × 1.5 = 4.5 → 5；扣光源、施加事件各一条")
	var s := _setup()
	var rc: RuleContext = s["rc"]
	_give(rc, 1, "poison", 3)
	var res := Mod243Convert.run(rc, _cv("poison", "virulent", 0.1))
	var r := _row(res)
	t.eq([int(r["have"]), int(r["requested"]), int(r["removable"]), int(r["removed"]), int(r["added"])], [3, 1, 3, 3, 1], "有 3、请求 1、可扣 3、扣 3、加 1")
	t.eq(_names(r), ["status_unstacked -3", "status_stacked 1", "status_applied 1"], "先扣后加，三条事件")
	t.eq([int(r["from_after"]), int(r["to_after"])], [0, 1], "最终：中毒 0、剧毒 1")
	t.eq(Mod243Convert.check(res), [], "对账无差")
	s = _setup()
	rc = s["rc"]
	_give(rc, 1, "poison", 3)
	r = _row(Mod243Convert.run(rc, _cv("poison", "virulent", 1.5)))
	t.eq([int(r["requested"]), int(r["added"]), int(r["to_after"])], [5, 5, 5], "4.5 四舍五入 5")


static func run_skip_cases(t: TestCase) -> void:
	t.begin("MOD-243 · 不做的情形：同源同目标、缺源、系统层、全部保底 —— 不发事件、层数不动，原因分开写")
	var s := _setup()
	var rc: RuleContext = s["rc"]
	_give(rc, 1, "poison", 3)
	var res := Mod243Convert.run(rc, _cv("poison", "poison"))
	t.eq([String(_row(res)["why"]), (res["events"] as Array).size(), rc.battle.sides[1].stacks_of(&"poison")], ["same", 0, 3], "同源同目标：不做")
	res = Mod243Convert.run(rc, _cv("bleed", "virulent"))
	t.eq([String(_row(res)["why"]), (res["events"] as Array).size()], ["absent", 0], "缺源：没有流血")
	t.eq(String(_row(Mod243Convert.run(rc, _cv("", "virulent")))["why"]), "no_from", "没写源")
	t.eq(String(_row(Mod243Convert.run(rc, _cv("poison", "")))["why"]), "no_to", "没写目标状态")
	var sys := S._buff("decay_like", 0, true)
	rc.battle.sides[1].apply_buff(sys, 2, 0)
	res = Mod243Convert.run(rc, _cv("decay_like", "virulent"))
	t.eq([String(_row(res)["why"]), rc.battle.sides[1].stacks_of(&"decay_like"), rc.battle.sides[1].stacks_of(&"virulent")], ["system", 2, 0], "系统层不可转")
	s = _setup()
	rc = s["rc"]
	rc.battle.sides[1].guard_buff(rc.battle, _b("poison"), 3)
	res = Mod243Convert.run(rc, _cv("poison", "virulent"))
	var r := _row(res)
	t.eq([String(r["why"]), int(r["guard"]), int(r["removable"]), int(r["removed"]), int(r["added"])], ["locked", 3, 0, 0, 0], "全部保底：扣不掉 → 不转")
	t.eq([rc.battle.sides[1].stacks_of(&"poison"), rc.battle.sides[1].stacks_of(&"virulent")], [3, 0], "最终层数不动")
	t.eq(Mod243Convert.check(res), [], "对账无差")


static func run_partial_guard(t: TestCase) -> void:
	t.begin("MOD-243 · 部分保底：中毒 5（保底 2）→ 只扣 3、留 2；新层仍按 5 换算（疑似规则差异，单列不改）")
	var s := _setup()
	var rc: RuleContext = s["rc"]
	_give(rc, 1, "poison", 5)
	rc.battle.sides[1].guard_buff(rc.battle, _b("poison"), 2)
	var res := Mod243Convert.run(rc, _cv("poison", "virulent"))
	var r := _row(res)
	t.eq([int(r["have"]), int(r["guard"]), int(r["removable"]), int(r["requested"])], [5, 2, 3, 5], "有 5、保底 2、可扣 3、请求 5")
	t.eq([int(r["removed"]), int(r["added"]), int(r["from_after"]), int(r["to_after"]), int(r["guard_after"])], [3, 5, 2, 5, 2], "扣 3、加 5；留中毒 2（保底 2）")
	t.eq(r["suspect"], ["partial_guard_full_n"], "单列：按全部层数换算")
	t.eq(Mod243Convert.check(res), [], "与原规则一致（对账无差）")


static func run_copy(t: TestCase) -> void:
	t.begin("MOD-243 · 复制：源不动、不发扣层事件；按比例加；带保底的源也照样按全部层数复制（单列）")
	var s := _setup()
	var rc: RuleContext = s["rc"]
	_give(rc, 1, "poison", 4)
	var res := Mod243Convert.run(rc, _cv("poison", "virulent", 0.5, true))
	var r := _row(res)
	t.eq([int(r["requested"]), int(r["will_remove"]), int(r["removed"]), int(r["added"]), int(r["from_after"])], [2, 0, 0, 2, 4], "请求 2、不扣、加 2、中毒仍 4")
	t.eq(_names(r), ["status_stacked 2", "status_applied 2"], "只有施加事件")
	t.eq(r["suspect"], [], "无保底：不单列")
	rc.battle.sides[1].guard_buff(rc.battle, _b("poison"), 4)
	res = Mod243Convert.run(rc, _cv("poison", "virulent", 1.0, true))
	r = _row(res)
	t.eq([int(r["removable"]), int(r["added"]), int(r["to_after"])], [0, 4, 6], "全部保底也复制 4 → 剧毒 6")
	t.eq(r["suspect"], ["copy_ignores_guard"], "单列：复制不看保底")
	t.eq(Mod243Convert.check(res), [], "对账无差")


static func run_both_targets(t: TestCase) -> void:
	t.begin("MOD-243 · 双方：按目标分组，各算各的请求、可扣与新层，事件按方归")
	var s := _setup()
	var rc: RuleContext = s["rc"]
	_give(rc, 0, "poison", 2)
	_give(rc, 1, "poison", 3)
	rc.battle.sides[0].guard_buff(rc.battle, _b("poison"), 1)
	var res := Mod243Convert.run(rc, _cv("poison", "virulent", 1.0, false, CombatEffect.Target.BOTH))
	var g := Mod243Convert.by_target(res)
	t.eq(g.keys().size(), 2, "两方各一行")
	t.eq([int(g[0]["requested"]), int(g[0]["removable"]), int(g[0]["removed"]), int(g[0]["added"])], [2, 1, 1, 2], "自己：有 2 保底 1 → 扣 1 加 2")
	t.eq([int(g[1]["requested"]), int(g[1]["removable"]), int(g[1]["removed"]), int(g[1]["added"])], [3, 3, 3, 3], "对手：扣 3 加 3")
	t.eq([rc.battle.sides[0].stacks_of(&"virulent"), rc.battle.sides[1].stacks_of(&"virulent")], [2, 3], "最终剧毒 2 / 3")
	t.eq(Mod243Convert.check(res), [], "对账无差")


static func run_reaction(t: TestCase) -> void:
	t.begin("MOD-243 · 转成元素印先过反应：剧毒 3 → 麻痹，对手身上寒冷 1 → 实加少于请求，写原因")
	var s := _setup()
	var rc: RuleContext = s["rc"]
	_give(rc, 1, "virulent", 3)
	_give(rc, 1, "chill", 1)
	var res := Mod243Convert.run(rc, _cv("virulent", "numb"))
	var r := _row(res)
	t.eq([int(r["have"]), int(r["requested"]), int(r["removed"])], [3, 3, 3], "请求 3、扣剧毒 3")
	t.check(int(r["added"]) < int(r["requested"]), "实加 %d < 请求 3" % int(r["added"]))
	t.eq(String(r["note"]), "reacted_or_capped", "原因：过了反应")
	t.eq(int(r["to_after"]), rc.battle.sides[1].stacks_of(&"numb"), "最终麻痹 = 身上")
	t.eq(Mod243Convert.check(res), [], "对账无差（有原因不算差）")


static func run_off_same(t: TestCase) -> void:
	t.begin("MOD-243 · 关明细：层数、保底与事件序号同开着时；已有 trace 照收原事件且换回")
	var out := []
	for cfg in [Mod243Config.from({}), Mod243Config.from({"convert.detail": false}), Mod243Config.from({"convert.detail": 3})]:
		var s := _setup()
		var rc: RuleContext = s["rc"]
		_give(rc, 1, "poison", 5)
		rc.battle.sides[1].guard_buff(rc.battle, _b("poison"), 2)
		var res := Mod243Convert.run(rc, _cv("poison", "virulent"), cfg)
		out.append([rc.battle.sides[1].stacks_of(&"poison"), rc.battle.sides[1].stacks_of(&"virulent"), rc.battle.event_seq, rc.battle.log.size(), String(res["why"])])
	t.eq(out[1].slice(0, 4), out[0].slice(0, 4), "关：结果同开")
	t.eq(out[2].slice(0, 4), out[0].slice(0, 4), "非布尔：结果同开")
	t.eq([out[1][4], out[2][4]], ["off", "invalid"], "原因")
	var s2 := _setup()
	var rc2: RuleContext = s2["rc"]
	var prev := BattleTrace.new()
	rc2.battle.trace = prev
	_give(rc2, 1, "poison", 2)
	var before := prev.of_kind(BattleTrace.EVENT).size()
	Mod243Convert.run(rc2, _cv("poison", "virulent"))
	t.check(rc2.battle.trace == prev, "trace 换回原来的")
	t.eq(prev.of_kind(BattleTrace.EVENT).size() - before, 3, "原 trace 照收这一下的 3 条事件")
