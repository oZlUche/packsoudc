## MOD-606：亲近自然的首次到访加成与下一战消耗。真实游戏屏（自由模式种子 12 起点 1 / 种子 7 起点 4，奉自然之神、关猎手、体力 9999）。
## 同一路线普通 / 升级 / 无牌；重复经过、连续多个点、宝箱点；两场连续战斗；战前只预览退回；交谈跳过；随机点揭成宝箱；构造名义随机实为战斗。
extends RefCounted

const T := preload("res://tools/mod_606_near_battle_bonus.gd")


static func _steps(t: TestCase, r: Mod606Run, tag: String) -> void:
	t.check(not r.steps.is_empty(), "%s：走了" % tag)
	for s: Dictionary in r.steps:
		t.check(bool(s["ok"]) and bool(s["moved"]), "%s · %s：走成" % [tag, s["stage"]])
		t.check(bool(s["ok_gain"]), "%s · %s：加的 = 该加的（%+.0f / %+.0f）" % [tag, s["stage"], float(s["gain"]), float(s["expect"]["gain"])])
		t.check(bool(s["ok_line"]), "%s · %s：提示与加的一致" % [tag, s["stage"]])


## 开战：预览不耗、开战用 = 不含攒值 + 攒值、打完清掉、再编回到不含
static func _fight(t: TestCase, f: Dictionary, tag: String) -> void:
	var pv: Dictionary = f["preview"]
	t.check(bool(pv["same"]) and is_equal_approx(float(pv["near_before"]), float(pv["near_after"])), "%s：反复预览不耗" % tag)
	t.eq(int(pv["diff"]), int(roundf(float(f["near_before"]))), "%s：预览多出的 = 攒值" % tag)
	t.eq(int(f["used_max"]), int(pv["max_hp"][0]), "%s：开战用的 = 预览" % tag)
	t.eq(int(f["finished"]), 1, "%s：战斗结束一次" % tag)
	t.check(not bool(f["key_after"]), "%s：打完清掉" % tag)
	t.eq(int(f["after_max"]), int(pv["without"]), "%s：再编一份不含攒值" % tag)


static func test_config(t: TestCase) -> void:
	t.begin("开关 faith.near_detail：缺省开；关了 / 非布尔只停明细；未知键原样留；判法的边界")
	t.eq(Mod606Config.from({}).why(), "", "缺省开")
	t.eq(Mod606Config.from({"faith.near_detail": false}).why(), "off", "关")
	t.eq(Mod606Config.from({"faith.near_detail": 1}).why(), "invalid", "非布尔只停本项")
	var c := Mod606Config.from({"faith.near_detail": true, "a.b": "x"})
	t.eq(String(c.unknown["a.b"]), "x", "未知键留着")
	t.eq(Mod606Run.restore(Mod606Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(String(Mod606Run.look(Mod606Config.from({"faith.near_detail": "no"}), null)["why"]), "invalid", "坏值 look 只回原因")
	t.eq(String(Mod606Near.expect(null, null, true)["why"]), "no_level", "没有一局")
	t.eq(Mod606Near.card_of(null), "none", "没有等级模块 = 没牌")


static func frame_route(t: TestCase, root: Window) -> void:
	t.begin("同一路线：商店、搜索第一次各加，重复经过与战斗、宝箱不加；第一场用掉、第二场只用新攒的；升级 70、无牌 0")
	var mk := T.make_game(root)
	for card in ["near", "near_up", "none"]:
		var r: Mod606Run = T.route(mk, "mod606t_" + card, card)["run"]
		var per := {"near": 35.0, "near_up": 70.0, "none": 0.0}[card] as float
		_steps(t, r, card)
		t.eq(r.steps.size(), 9, "%s：九步" % card)
		if r.steps.size() == 9:
			t.check(is_equal_approx(float(r.steps[0]["gain"]), per) and is_equal_approx(float(r.steps[1]["gain"]), per), "%s：商店、搜索各 +%.0f" % [card, per])
			t.check(is_equal_approx(float(r.steps[2]["gain"]), 0.0), "%s：重复经过不加" % card)
			t.eq(String(r.steps[4]["expect"]["why"]), "not_calm" if card != "none" else "no_card", "%s：宝箱点不算" % card)
			t.check(is_equal_approx(float(r.steps[6]["gain"]), per), "%s：打完后休息点照加" % card)
		t.eq(r.fights.size(), 2, "%s：两场" % card)
		if r.fights.size() == 2:
			_fight(t, r.fights[0], card + " 第一场")
			_fight(t, r.fights[1], card + " 第二场")
			t.check(is_equal_approx(float(r.fights[0]["near_before"]), per * 2.0), "%s：第一场带 2 次" % card)
			t.check(is_equal_approx(float(r.fights[1]["near_before"]), per), "%s：第二场只带打完后攒的" % card)
		r.close()


static func frame_retreat_skip(t: TestCase, root: Window) -> void:
	t.begin("战前只预览就退回、交谈跳过：都不清，留到下一场开战才用掉")
	var mk := T.make_game(root)
	var r: Mod606Run = T.retreat(mk, "mod606t_ret")["run"]
	_steps(t, r, "退回")
	t.eq(r.fights.size(), 2, "退回 + 开战")
	if r.fights.size() == 2:
		var back: Dictionary = r.fights[0]
		t.eq(int(back["finished"]), 0, "退回不发战斗结束")
		t.check(bool(back["key_after"]) and is_equal_approx(float(back["near_after"]), 35.0), "退回后攒值留着")
		t.eq(int(back["used_max"]), -1, "退回没开战")
		_fight(t, r.fights[1], "退回后开战")
		t.check(is_equal_approx(float(r.fights[1]["near_before"]), 70.0), "开战带退回前后攒的")
	r.close()
	var s: Mod606Run = T.skip(mk, "mod606t_skip")["run"]
	_steps(t, s, "交谈")
	t.eq(s.fights.size(), 2, "交谈 + 开战")
	if s.fights.size() == 2:
		t.check(bool(s.fights[0]["ret"]) and int(s.fights[0]["finished"]) == 0, "交谈跳过了、没打")
		t.check(bool(s.fights[0]["key_after"]) and is_equal_approx(float(s.fights[0]["near_after"]), 35.0), "跳过后攒值留着")
		_fight(t, s.fights[1], "跳过后下一场")
		t.check(is_equal_approx(float(s.fights[1]["near_before"]), 35.0), "下一场带跳过前攒的")
	s.close()


static func frame_random(t: TestCase, root: Window) -> void:
	t.begin("名义非战斗：随机点揭成宝箱照加（自然）；名义随机实为战斗不加、停在战前屏、开战用之前攒的（构造）")
	var mk := T.make_game(root)
	var r: Mod606Run = T.natural_random(mk, "mod606t_rand")["run"]
	_steps(t, r, "随机")
	if r.steps.size() >= 2:
		t.eq(String(r.steps[1]["nominal"]), "random", "名义随机")
		t.eq(String(r.steps[1]["effective"]) in ["battle", "elite"], not is_equal_approx(float(r.steps[1]["gain"]), 35.0), "揭成战斗才不加")
	r.close()
	var p: Mod606Run = T.planted(mk, "mod606t_plant")["run"]
	_steps(t, p, "构造")
	if p.steps.size() == 2:
		t.eq(String(p.steps[1]["expect"]["why"]), "fights", "揭开后是战斗")
		t.check(bool(p.steps[1]["pending_battle"]), "停在战前屏")
	t.eq(p.fights.size(), 1, "开了一场")
	if p.fights.size() == 1:
		_fight(t, p.fights[0], "构造点")
		t.check(is_equal_approx(float(p.fights[0]["near_before"]), 35.0), "带商店攒的")
	p.close()
