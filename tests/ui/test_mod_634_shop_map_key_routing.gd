## MOD-634：商店开着时地图背包与镜头快捷键的输入归属。真实游戏屏，两条真实进店路径（种子 1 / 种子 12），经视口实按 B、空格、全图键与 Esc。
## 原样：店屏不接按键、也不盖死地图，B / 空格 / 全图键漏到底下的地图（开地图自己的背包窗、锁镜头、看全图）；Esc 由导演交给店屏 = 离店。
## 副本（Mod634Guard）只拦店屏在顶层时漏到地图的按下，松开放过；不吞顶层（Esc 离店、店里上秤照常），回图后一次生效、不留锁定。
extends RefCounted

const T := preload("res://tools/mod_634_shop_map_key_routing.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 shop.map_key_guard：缺省开；关了 / 非布尔只停副本；未知键原样留；存读一致")
	t.eq(Mod634Config.from({}).why(), "", "缺省开")
	t.eq(Mod634Config.from({Mod634Config.KEY: false}).why(), "off", "关")
	t.eq(Mod634Config.from({Mod634Config.KEY: 2}).why(), "invalid", "非布尔只停本项")
	var c := Mod634Config.from({Mod634Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod634Run.restore(Mod634Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod634Run.restore({}).why(), "", "没存过 = 缺省")


static func _k(code: int, down: bool = true, echo: bool = false) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code as Key
	k.pressed = down
	k.echo = echo
	return k


static func test_guard(t: TestCase) -> void:
	t.begin("副本判断：店屏在顶层才拦；只拦按下与长按重复；松开、别的键、Esc 放过")
	var shop := [true]
	var g := Mod634Guard.make(func() -> bool: return shop[0], [KEY_B, KEY_SPACE, KEY_F])
	t.eq(g.decide(_k(KEY_B)), "block", "店里 B 拦")
	t.eq(g.decide(_k(KEY_SPACE, true, true)), "block", "长按重复也拦")
	t.eq(g.decide(_k(KEY_SPACE, false)), "release", "松开放过")
	t.eq(g.decide(_k(KEY_ESCAPE)), "other_key", "Esc 放过（导演交给店屏离店）")
	t.eq(g.decide(_k(KEY_Q)), "other_key", "别的键放过")
	shop[0] = false
	t.eq(g.decide(_k(KEY_B)), "not_shop", "不在店里放过")
	g.on = false
	shop[0] = true
	t.eq(g.decide(_k(KEY_B)), "off", "关掉放过")
	g.free()


static func _scene(t: TestCase, mk: Callable, route: String, scene: String, copy: bool) -> Dictionary:
	var r := T.run_scene(mk, route, scene, copy)
	t.check(not r.rows.is_empty() and String(r.rows[0]["after"]["screen"]) == "shop", "%s·%s·%s：真实走进店" % [route, scene, "副本" if copy else "原样"])
	var j := T.judge(r, scene)
	j["run"] = r
	return j


static func _done(j: Dictionary) -> void:
	(j["run"] as Mod634Run).close()


static func frame_b(t: TestCase, root: Window) -> void:
	t.begin("B：原样店里开 / 关的是地图自己的背包窗（被店屏盖着、连 run.board）；副本拦下，回图后一次生效")
	var mk := T.make_game(root)
	for route in ["A", "B"]:
		var o := _scene(t, mk, route, "b", false)
		var ro: Mod634Run = o["run"]
		var mb: Dictionary = ro.rows[1]["after"]["map_bag"]
		t.check(bool(mb["open"]) and String(mb["board"]) == "board", "%s 原样：店里 B 开了地图的背包窗，连的是这一局的背包" % route)
		t.check(String(ro.rows[1]["after"]["screen"]) == "shop" and not (ro.rows[1]["after"]["shop_inv"] as Dictionary).is_empty(), "%s 原样：店屏还在顶层、店里自己那块背包还在（两块面板同一块背包）" % route)
		t.eq((o["leaks"] as Array).size(), 2, "%s 原样：两下都漏到地图" % route)
		t.check(bool(o["left"]) and bool(o["store_same"]), "%s 原样：Esc 离店、秤盘余额没被按键改" % route)
		_done(o)
		var c := _scene(t, mk, route, "b", true)
		var rc: Mod634Run = c["run"]
		t.eq((c["leaks"] as Array).size(), 0, "%s 副本：店里不漏" % route)
		t.eq(int(c["blocked"]), 2, "%s 副本：拦下两下" % route)
		t.check(bool(c["left"]), "%s 副本：Esc 照常离店（不吞顶层）" % route)
		t.eq(int(c["closed"]), 1, "%s 副本：关店一次" % route)
		t.check(bool(c["map_b_once"]), "%s 副本：回图第一下 B 就开" % route)
		t.check(not bool(rc.rows[-1]["after"]["map_bag"]["open"]), "%s 副本：回图第二下 B 收起" % route)
		_done(c)


static func frame_space_fit(t: TestCase, root: Window) -> void:
	t.begin("空格与全图键：原样店里锁地图镜头 / 看全图；副本不动镜头，店里按下离店后松开不留锁定")
	var mk := T.make_game(root)
	for route in ["A", "B"]:
		var o := _scene(t, mk, route, "space", false)
		var ro: Mod634Run = o["run"]
		t.check(bool(ro.rows[1]["after"]["cam"]["lock"]), "%s 原样：店里按住空格，地图镜头锁上" % route)
		t.check(bool(ro.rows[4]["after"]["cam"]["lock"]), "%s 原样：按着空格离店，回图镜头还锁着" % route)
		t.check(not bool(ro.rows[5]["after"]["cam"]["lock"]), "%s 原样：回图松开才解锁" % route)
		_done(o)
		var c := _scene(t, mk, route, "space", true)
		var rc: Mod634Run = c["run"]
		t.eq((c["leaks"] as Array).size(), 0, "%s 副本：店里镜头不动" % route)
		t.eq(int(c["blocked"]), 5, "%s 副本：按下 2 + 长按重复 3" % route)
		t.check(not bool(rc.rows[4]["after"]["cam"]["lock"]) and not bool(rc.rows[5]["after"]["cam"]["lock"]), "%s 副本：离店后不锁" % route)
		t.check(bool(rc.rows[6]["after"]["cam"]["lock"]) == false and String(rc.rows[6]["after"]["screen"]) == "map", "%s 副本：回图按一下空格，按下锁、松开解，最后不锁" % route)
		_done(c)
		var fo := _scene(t, mk, route, "fit", false)
		var rfo: Mod634Run = fo["run"]
		t.check(float(rfo.rows[1]["after"]["cam"]["zoom"]) < float(rfo.rows[1]["before"]["cam"]["zoom"]), "%s 原样：店里全图键把地图缩成全图" % route)
		_done(fo)
		var fc := _scene(t, mk, route, "fit", true)
		var rfc: Mod634Run = fc["run"]
		t.eq((fc["leaks"] as Array).size(), 0, "%s 副本：店里全图键不动镜头" % route)
		t.check(float(rfc.rows[3]["after"]["cam"]["zoom"]) < float(rfc.rows[3]["before"]["cam"]["zoom"]), "%s 副本：回图全图键一次生效" % route)
		_done(fc)


static func frame_edges(t: TestCase, root: Window) -> void:
	t.begin("离店当帧、灰色成交后、首访提示挂着、重入")
	var mk := T.make_game(root)
	for route in ["A", "B"]:
		for copy in [false, true]:
			var v := "副本" if copy else "原样"
			var e := _scene(t, mk, route, "esc_frame", copy)
			var re: Mod634Run = e["run"]
			t.check(String(re.rows[1]["after"]["screen"]) == "map" and bool(re.rows[1]["after"]["map_bag"]["open"]), "%s %s：同一帧 Esc 再 B，离店后那下 B 开地图背包（离店那一刻起放行）" % [route, v])
			t.eq(int(e["blocked"]), 0, "%s %s：离店当帧不拦" % [route, v])
			_done(e)
			var g := _scene(t, mk, route, "grey", copy)
			var rg: Mod634Run = g["run"]
			t.check(String(rg.rows[1]["after"]["scale"]) != String(rg.rows[1]["before"]["scale"]), "%s %s：双击货上秤照常（店内合法操作不被拦）" % [route, v])
			t.check(bool(rg.rows[2].get("grey", false)), "%s %s：钱不够成交灰着" % [route, v])
			t.eq(int(rg.rows[2]["after"]["counts"]["dealt"]), 0, "%s %s：灰着按下去没成交" % [route, v])
			t.check(bool(g["store_same"]), "%s %s：秤盘余额没被按键改" % [route, v])
			t.eq((g["leaks"] as Array).size(), 0 if copy else 2, "%s %s：灰色成交后 B / 全图键%s" % [route, v, "不漏" if copy else "漏到地图"])
			t.check(bool(g["map_b_once"]) == copy, "%s %s：回图第一下 B %s" % [route, v, "就开" if copy else "收起了店里漏开的那个"])
			_done(g)
			var p := _scene(t, mk, route, "popup", copy)
			t.eq((p["leaks"] as Array).size(), 0 if copy else 1, "%s %s：首访提示挂着按 B%s" % [route, v, "不漏" if copy else "漏到地图"])
			t.check(bool(p["left"]), "%s %s：Esc 离店" % [route, v])
			_done(p)
			var q := _scene(t, mk, route, "reenter", copy)
			t.eq(int(q["closed"]), 2, "%s %s：两次进店两次关店" % [route, v])
			t.eq((q["leaks"] as Array).size(), 0 if copy else 2, "%s %s：重入前后店里 B%s" % [route, v, "都不漏" if copy else "都漏"])
			t.check(bool(q["map_b_once"]) == copy, "%s %s：回图第一下 B %s" % [route, v, "就开" if copy else "收起了漏开的那个"])
			_done(q)


static func frame_switch(t: TestCase, root: Window) -> void:
	t.begin("开关关 / 写坏：副本不挂，和原样一样漏")
	var mk := T.make_game(root)
	for raw in [{Mod634Config.KEY: false}, {Mod634Config.KEY: "on"}]:
		var r := T.run_scene(mk, "B", "b", true, raw)
		var j := T.judge(r, "b")
		t.check(r.guard == null, "%s：副本没挂" % JSON.stringify(raw))
		t.eq((j["leaks"] as Array).size(), 2, "%s：照原样漏" % JSON.stringify(raw))
		r.close()


static func frame_artifact(t: TestCase, root: Window) -> void:
	t.begin("B 键差异定位：同步驱动不替引擎做帧末删除时，A 路线途中事件屏（已排删除）还在树上、排在地图后面，先把 B 收走")
	var mk := T.make_game(root)
	var a := T.run_scene(mk, "A", "none", false, {}, false)
	var left := a.screens()
	t.check(left.has("event_screen*"), "A：根下还挂着已排删除的事件屏 %s" % str(left))
	var b1 := a.press(KEY_B, "店里 B")
	t.check(not bool(b1["after"]["map_bag"]["open"]), "A：不删时 B 到不了地图")
	a.flush()
	var b2 := a.press(KEY_B, "删掉后店里 B")
	t.check(bool(b2["after"]["map_bag"]["open"]), "A：替引擎删掉后 B 到地图（和 B 路线一样）")
	a.close()
