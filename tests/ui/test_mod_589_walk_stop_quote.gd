## MOD-589：连走遇到可重进节点的分段报价。真实游戏屏（自由模式、进阶九、种子 7、关猎手、体力 9999）。
## 自然：普通点、经商店、撤离点「再整理一下」；构造：精英宝箱没开 / 已开；布置：倒计时剩 2。动画关一次走完；动画开只看同步那一步与右键打断。
extends RefCounted

const T := preload("res://tools/mod_589_walk_stop_quote.gd")


static func _hover_clean(t: TestCase, op: Dictionary) -> void:
	var h: Dictionary = op["hover"]
	t.check(bool(h["repeat_same"]) and bool(h["save_same"]) and bool(h["rng_same"]) and bool(h["flags_same"]) and bool(h["shop_same"]) and bool(h["screen_same"]),
		"%s：悬停三次文字一致，存档 / 随机流 / 重访标记 / 店 / 屏都不动" % op["name"])


static func _quote_ok(t: TestCase, op: Dictionary) -> void:
	var q: Dictionary = op["quote"]
	t.eq(int(q["stop"]), int(op["stop_actual"]), "%s：报价停点 = 实际" % op["name"])
	t.check(bool(op["seg_match"]), "%s：这一段的行动 / 倒计时 = 实际" % op["name"])


static func _back_ok(t: TestCase, op: Dictionary) -> void:
	t.check(op.has("back"), "%s：切屏后回地图" % op["name"])
	if not op.has("back"):
		return
	var b: Dictionary = op["back"]
	t.check(bool(b["back"]), "回到地图屏")
	t.check(not bool(b["walking"]), "余路已清（要重新确认）")
	t.check(bool(b["clock_same"]) and bool(b["countdown_same"]) and bool(b["bands_same"]), "回地图不再扣行动 / 倒计时 / 侵蚀")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	t.eq(String(Mod589Run.look(Mod589Config.from({}), null, [] as Array[int]).get("why", "")), "", "缺省开")
	t.eq(String(Mod589Run.look(Mod589Config.from({Mod589Config.KEY: false}), null, [] as Array[int]).get("why", "")), "off", "关")
	t.eq(String(Mod589Run.look(Mod589Config.from({Mod589Config.KEY: "1"}), null, [] as Array[int]).get("why", "")), "invalid", "非布尔")
	t.eq(Mod589Config.from({Mod589Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	var back := Mod589Run.restore(Mod589Run.save(Mod589Config.from({Mod589Config.KEY: false})))
	t.eq(back.why(), "off", "存读后仍关")
	t.eq(Mod589Run.restore({}).why(), "", "旧档缺省开")


static func frame_ordinary(t: TestCase, root: Window) -> void:
	t.begin("普通点三步（对照）：报价、浮窗、实际全对上；动画关时右键打断进不来（同步走完）")
	var mk := T.make_game(root)
	var r := Mod589Run.ordinary(mk, false)
	t.check(r.ok() and r.ops.size() == 1, "走了")
	var op: Dictionary = r.ops[0]
	_quote_ok(t, op)
	t.check(bool(op["full_match"]), "整条路浮窗 = 实际")
	t.eq(String(op["quote"]["why"]), Mod589Quote.END, "走到终点")
	_hover_clean(t, op)
	r.close()
	var r2 := Mod589Run.ordinary(mk, false, 1)
	var o2: Dictionary = r2.ops[0]
	t.check(not bool(o2["interrupt_took"]), "动画关：walk_to 当场走完，打断没生效")
	t.eq((o2["trace"] as Array).size(), 3, "走满三步")
	r2.close()


static func frame_shop(t: TestCase, root: Window) -> void:
	t.begin("经商店（自然）：报价停在店；整条路浮窗多报；回地图余路重报")
	var r := Mod589Run.shop(T.make_game(root), false)
	t.check(r.ops.size() == 1, "走了")
	var op: Dictionary = r.ops[0]
	_quote_ok(t, op)
	t.eq(String(op["quote"]["why"]), Mod589Quote.SHOP, "报价：回到商店会再开店")
	t.eq(String(op["screen_name"]), "SHOP", "实际：开店")
	t.check(not bool(op["full_match"]), "第一处偏差：整条路浮窗按走完报，实际停在店")
	_hover_clean(t, op)
	_back_ok(t, op)
	t.check(not (op["back"]["rest"] as Array).is_empty(), "余路还在，按新起点重报")
	r.close()


static func frame_extract(t: TestCase, root: Window) -> void:
	t.begin("撤离点「再整理一下」（自然）：宿主不记走过，路线只能以它为终点；报价写终点会再弹事件")
	var r := Mod589Run.extract(T.make_game(root), false)
	t.check(r.ops.size() == 1, "走了")
	var op: Dictionary = r.ops[0]
	_quote_ok(t, op)
	t.eq(String(op["quote"]["end_open"]), Mod589Quote.EVENT, "报价：终点会再弹事件")
	t.check(Mod589Quote.text(op["quote"]).contains("终点会再开屏"), "报价文字写了")
	t.eq(String(op["screen_name"]), "EVENT", "实际：再弹事件")
	_hover_clean(t, op)
	_back_ok(t, op)
	r.close()


static func frame_elite(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("精英宝箱没开（构造）：报价停在精英点，实际开宝箱屏；已开（对照）不停")
	var r := Mod589Run.elite(mk, false, false)
	t.check(r.ops.size() == 1, "走了")
	var op: Dictionary = r.ops[0]
	_quote_ok(t, op)
	t.eq(String(op["quote"]["why"]), Mod589Quote.CHEST, "报价：精英宝箱还没开")
	t.eq(String(op["screen_name"]), "CHEST", "实际：宝箱屏")
	_hover_clean(t, op)
	_back_ok(t, op)
	r.close()
	var e := Mod589Run.elite(mk, false, true)
	var oe: Dictionary = e.ops[0]
	_quote_ok(t, oe)
	t.check(bool(oe["full_match"]), "已开：走到终点")
	e.close()


static func frame_countdown(t: TestCase, root: Window) -> void:
	t.begin("倒计时剩 2（布置）连走三步：报价停在第 2 步（倒计时归零），实际行动失败")
	var r := Mod589Run.countdown(T.make_game(root), false)
	t.check(r.ops.size() == 1, "走了")
	var op: Dictionary = r.ops[0]
	_quote_ok(t, op)
	t.eq(String(op["quote"]["why"]), Mod589Quote.COUNTDOWN, "报价：倒计时归零")
	t.eq(String(op["screen_name"]), "RESULT", "实际：结算屏")
	t.check(not bool(op["full_match"]), "整条路浮窗按走完报")
	r.close()


static func frame_anim(t: TestCase, root: Window) -> void:
	var mk := T.make_game(root)
	t.begin("动画开：第一步同步走、后面等棋子站定；右键打断停在当步；已走那段代价 = 报价逐步前缀")
	var r := Mod589Run.ordinary(mk, true)
	var op: Dictionary = r.ops[0]
	t.eq((op["trace"] as Array).size(), 1, "同步只走第一步")
	t.check(bool(op["pending_timer"]), "余下等计时器")
	r.close()
	var s := Mod589Run.ordinary(mk, true, 1)
	var o2: Dictionary = s.ops[0]
	t.check(bool(o2["interrupt_took"]), "打断生效")
	t.check(not bool(o2["pending_timer"]), "打断后不再走")
	t.check(bool(o2["interrupt_match"]), "已走那一步的行动 / 倒计时 = 报价第 1 步")
	t.eq(int(o2["actions"]), 1, "只扣一步")
	s.close()
	var p := Mod589Run.shop(mk, true)
	var o3: Dictionary = p.ops[0]
	t.eq((o3["trace"] as Array).size(), 1, "经商店：动画开时同步也只第一步")
	p.close()
