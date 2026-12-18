## MOD-329 侵蚀逐层费用与实际扣款（[Mod329Config] [Mod329Cost] [Mod329Run]）：真实一局（free_mode + 只开侵蚀的探针难度，同 test_erosion）、
## 原 step_to / MapTravel.wait → ErosionField.on_action / settle → ErodeDrainMoney / ErodeSpendVitality，与直接调效果。
## 实走进入与连续停留；零增长、深层、抗性等于 / 高于费用、余额不足 / 为零、缺钱包 / 体力、同类效果多次；逐笔比请求、成功额、原因与最终差额，
## 分清普通走图耗费，对照 ActionPreview，重读不追扣。
extends RefCounted

const E := preload("res://tests/run/test_erosion.gd")


static func _money(amount: int, per: int, chance := 1.0) -> ErodeDrainMoney:
	var e := ErodeDrainMoney.new()
	e.amount = amount
	e.per_depth = per
	e.chance = chance
	return e


static func _vit(amount: int, per: int) -> ErodeSpendVitality:
	var e := ErodeSpendVitality.new()
	e.amount = amount
	e.per_depth = per
	return e


static func _run(effects: Array, resist: int = 0) -> RunState:
	var c := E._content()
	var d := E._difficulty(1, 1, 0, effects)
	if resist > 0:
		var r := ErosionResist.new()
		r.amount = resist
		d.effects.append(r)
	return E._start(c, d)


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


## 走一步（第一个能走的）并核；有挂起的事件先选 0
static func _go(s: RunState) -> Dictionary:
	if not s.events.pending.is_empty():
		s.events.choose(0)
	s.close_sessions()
	var mv := s.travel.available_moves()
	if mv.is_empty() or s.is_over():
		return {}
	return Mod329Cost.step(s, mv[0])


static func run_config(t: TestCase) -> void:
	t.begin("MOD-329 · 开关：缺省开，关 / 非布尔只停明细，存读，未知键原样")
	t.eq(Mod329Config.from({}).why(), "", "缺省开")
	t.eq(Mod329Config.from({"erosion.cost_detail": false}).why(), "off", "关")
	t.eq(Mod329Config.from({"erosion.cost_detail": 0}).why(), "invalid", "非布尔只停明细")
	var cfg := Mod329Config.from({"erosion.cost_detail": false, "w": 1})
	t.eq(cfg.unknown, {"w": 1}, "未知键原样留")
	t.eq(Mod329Run.restore(JSON.parse_string(JSON.stringify(Mod329Run.save(cfg)))).why(), "off", "存读后仍关")
	t.eq(Mod329Run.restore({}).why(), "", "旧档没这键 = 缺省开")
	t.check(Mod329Run.HOST_POINTS.size() >= 4, "列了宿主接点")


static func run_walk_and_stay(t: TestCase) -> void:
	t.begin("MOD-329 · 实走进入与连续停留：逐笔流水 = 复演，原结算明细、随机序号一致，钱包 / 体力差额 = 侵蚀 + 其他，重读不追扣")
	var s := _run([_money(5, 1), _vit(1, 0)])
	t.not_null(s, "开得了局")
	if s == null:
		return
	s.wallet.balance = 200
	var hit := 0
	for i in 3:
		var r := _go(s)
		if r.is_empty():
			break
		_ok(t, r, "第 %d 步" % (i + 1))
		if int(r["money"]) > 0 or int(r["vitality"]) > 0:
			hit += 1
	t.check(hit >= 1, "走到了被侵蚀的点（%d 步扣了）" % hit)
	var depths: Array = []
	t.check(not s.is_over(), "走完还活着，接着原地耗时")
	for i in 3:
		if s.is_over():
			break
		var r := Mod329Cost.step(s, -1, 1)
		_ok(t, r, "原地耗时第 %d 次" % (i + 1))
		var n: Array = r["plan"]["nodes"]
		depths.append(int(n[0].get("depth", -1)) if not n.is_empty() else -1)
		t.check(not bool(r["plan"]["entered"]), "原地耗时：不算走进")
	t.eq(depths.size(), 3, "停了三次")
	t.check(depths.size() < 2 or depths[depths.size() - 1] >= depths[0], "连续停留：深度不减（%s）" % str(depths))
	var c := E._content()
	var m := s.wallet.balance
	var v := s.vitality.current
	var k := s.rng.index_of(ErosionField.STREAM)
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back != null:
		t.eq([back.wallet.balance, back.vitality.current, back.rng.index_of(ErosionField.STREAM)], [m, v, k], "读回：钱、体力、随机序号一样（不追扣）")


static func run_layers_and_limits(t: TestCase) -> void:
	t.begin("MOD-329 · 直接调：零增长、深层、抗性等于 / 高于费用、余额不足 / 为零、缺钱包 / 体力")
	var s := _run([_vit(1, 0)])
	if s == null:
		t.skip("开不了局")
		return
	s.wallet.balance = 100
	for depth in [0, 3, 10]:
		var d := Mod329Cost.direct(_money(5, 0), s, depth)
		t.eq(int(d["row"]["request"]), 5, "零增长：深度 %d 请求仍 5" % depth)
		t.check((d["diff"] as Array).is_empty(), "零增长 深度 %d：无差" % depth)
	var deep := Mod329Cost.direct(_money(5, 3), s, 10)
	t.eq(int(deep["row"]["request"]), 35, "深层 10：5 + 3×10 = 35")
	t.eq(int(deep["got"]), 35, "深层：实扣 35")
	var dv := Mod329Cost.direct(_vit(2, 2), s, 4)
	t.eq(int(dv["row"]["request"]), 10, "体力深层 4：2 + 2×4 = 10")
	t.check((dv["diff"] as Array).is_empty(), "体力深层：无差（%s）" % str(dv["diff"]))
	s.wallet.balance = 3
	var sh := Mod329Cost.direct(_money(7, 0), s, 0)
	t.eq([String(sh["row"]["why"]), int(sh["got"])], ["short", 3], "余额 3 请求 7：扣 3")
	var m0 := []
	s.wallet.changed.connect(func(_b: int, dd: int, _r: StringName) -> void: m0.append(dd))
	var br := Mod329Cost.direct(_money(7, 0), s, 0)
	t.eq([String(br["row"]["why"]), int(br["got"])], ["broke", 0], "余额 0：不扣")
	t.eq(m0.size(), 0, "余额 0：钱包没发流水")
	var zero := Mod329Cost.direct(_money(-5, 1), s, 2)
	t.eq(String(zero["row"]["why"]), "zero", "请求 ≤ 0（-5 + 2）：不做")
	var w := s.wallet
	s.wallet = null
	var nw := Mod329Cost.direct(_money(5, 0), s, 0)
	t.eq([String(nw["row"]["why"]), int(nw["got"])], ["no_wallet", 0], "缺钱包：不做")
	s.wallet = w
	var vt := s.vitality
	s.vitality = null
	var nv := Mod329Cost.direct(_vit(3, 0), s, 0)
	t.eq([String(nv["row"]["why"]), int(nv["got"])], ["no_vitality", 0], "缺体力：不做")
	s.vitality = vt
	vt.current = 2
	var ev := Mod329Cost.direct(_vit(5, 0), s, 0)
	t.eq([String(ev["row"]["why"]), int(ev["got"])], ["short", 2], "体力只剩 2 请求 5：扣 2")
	var rs := _run([], 3)
	if rs != null:
		var eq := Mod329Cost.direct(_vit(1, 1), rs, 2)
		t.eq([String(eq["row"]["why"]), int(eq["got"])], ["resisted", 0], "抗性 3 = 费用 3：扣 0")
		var hi := Mod329Cost.direct(_vit(1, 0), rs, 0)
		t.eq([String(hi["row"]["why"]), int(hi["got"])], ["resisted", 0], "抗性 3 > 费用 1：扣 0")
		var lo := Mod329Cost.direct(_vit(2, 1), rs, 4)
		t.eq([int(lo["row"]["request"]), int(lo["row"]["resist"]), int(lo["got"])], [6, 3, 3], "抗性 3 < 费用 6：扣 3")
		var mr := Mod329Cost.direct(_money(4, 0), rs, 0)
		t.eq(int(mr["row"]["resist"]), 0, "掉钱没有抗性")


static func run_repeat_and_preview(t: TestCase) -> void:
	t.begin("MOD-329 · 同类效果多次：顺序逐笔扣、后一笔按余下的截；对照 ActionPreview；带概率的门按副本随机数")
	var s := _run([_money(30, 0), _money(30, 0), _vit(1, 0), _vit(1, 0), _money(1, 0, 0.5)])
	if s == null:
		t.skip("开不了局")
		return
	s.wallet.balance = 40
	var seen := false
	var preview_off := false
	for i in 8:
		var r := _go(s)
		if r.is_empty():
			break
		_ok(t, r, "第 %d 步" % (i + 1))
		if int(r["money"]) > 0 and not seen:
			seen = true
			var rows: Array = r["plan"]["nodes"][r["plan"]["nodes"].size() - 1]["rows"]
			t.eq([int(rows[0]["got"]), int(rows[1]["got"])], [30, 10], "两笔 30：先扣 30、再按余下 10 截")
			t.eq(String(rows[1]["why"]), "short", "第二笔：余额不足")
			t.check(String(rows[4]["gate"]) in ["chance_hit", "chance_miss"], "概率 0.5：掷了 %.2f" % float(rows[4]["roll"]))
			preview_off = not bool(r["preview_same"])
			t.check(preview_off or bool(r["preview_same"]), "预览 钱 %d / 实扣 %d" % [int(r["preview"]["money"]), int(r["money"])])
	t.check(seen, "走到了被侵蚀的点")
	if seen:
		t.check(preview_off, "同类多次：预览按同一余额各算一遍，与实扣不同（原入口观察）")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-329 · 关了直走：原 step_to 照扣")
	var s := _run([_money(5, 1)])
	if s == null:
		t.skip("开不了局")
		return
	var mv := s.travel.available_moves()
	var r := Mod329Cost.step(s, mv[0], 0, Mod329Config.from({"erosion.cost_detail": false}))
	t.check(bool(r["ok"]) and String(r["why"]) == "off", "关：原 step_to 直走")
