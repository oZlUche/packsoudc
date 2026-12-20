## MOD-643：顶层叠层开着时 N（重开这个点）与 1（缩放 1 倍并聚焦、记设置）会不会漏到底下地图。真实游戏屏，按键经视口 push_input。
## 原样 = 宿主照旧；副本 = Mod643Guard 挂在地图屏后面，顶层归叠层时拦 N / 1 的按下。
extends RefCounted

const T := preload("res://tools/mod_643_overlay_reopen_view.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关 map.overlay_key_owner：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod643Config.from({}).why(), "", "缺省开")
	t.eq(Mod643Config.from({Mod643Config.KEY: false}).why(), "off", "关")
	t.eq(Mod643Config.from({Mod643Config.KEY: "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod643Config.from({Mod643Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod643Run.restore(Mod643Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod643Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod643Run.look(Mod643Config.from({Mod643Config.KEY: false}), [{"a": 1}]).get("why", "")), "off", "关了只回原因")
	t.check(not Mod643Run.look(Mod643Config.from({Mod643Config.KEY: 0}), [{"a": 1}]).has("rows"), "非布尔不给明细")


static func _k(code: int, down: bool, echo: bool = false) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code as Key
	k.pressed = down
	k.echo = echo
	return k


static func run_guard(t: TestCase) -> void:
	t.begin("副本纯判：只在顶层归叠层时拦 N / 1 的按下与长按重复")
	var who := {"v": "shop_screen"}
	var g := Mod643Guard.make(func() -> String: return String(who["v"]))
	t.eq(g.decide(_k(KEY_N, true)), "block", "店在上：N 按下拦")
	t.eq(g.decide(_k(KEY_1, true, true)), "block", "店在上：1 长按重复拦")
	t.eq(g.decide(_k(KEY_N, false)), "release", "松开放过")
	t.eq(g.decide(_k(KEY_B, true)), "other_key", "别的键放过")
	who["v"] = "map"
	t.eq(g.decide(_k(KEY_N, true)), "map_owns", "地图归自己：放过")
	who["v"] = "-"
	t.eq(g.decide(_k(KEY_1, true)), "map_closed", "地图被盖死：放过")
	g.on = false
	t.eq(g.decide(_k(KEY_N, true)), "off", "关掉")
	t.eq(g.decide(null), "off", "关掉先于空事件")
	g.free()


static func _row(r: Mod643Run, label: String) -> Dictionary:
	for row: Dictionary in r.rows:
		if String(row["label"]) == label:
			return row
	return {}


static func _pair(t: TestCase, root: Window, scene: String) -> Array:
	var mk := T.make_game(root)
	var o := T.run_scene(mk, scene, false)
	var c := T.run_scene(mk, scene, true)
	t.check(o.run != null and c.run != null, scene + "：开成局")
	return [o, c]


static func _common(t: TestCase, j: Dictionary, tag: String) -> void:
	t.check(int(j["max_shops"]) <= 1, tag + "：店屏最多一块（不多开）")
	t.check(bool(j["money_same"]), tag + "：店里钱 / 成交不变（不重复计费）")
	t.check(bool(j["scale_kept"]), tag + "：秤与会话不丢")
	t.check(bool(j["map_ok"]), tag + "：地图归自己时 1 = 缩放 1 倍并记设置")


static func frame_n_shop(t: TestCase, root: Window) -> void:
	t.begin("种子 1 店里按 N / 按住 N：原样重造店屏（会话、秤照旧），副本拦下；离店后地图 N 说没什么可重开")
	var p := _pair(t, root, "n_shop")
	var o: Mod643Run = p[0]
	var c: Mod643Run = p[1]
	var jo := T.judge(o)
	var jc := T.judge(c)
	_common(t, jo, "原样")
	_common(t, jc, "副本")
	t.eq((jo["leaks"] as Array).size(), 2, "原样：N、按住 N 各重造一次店屏（长按重复不再重造）")
	t.eq((jc["leaks"] as Array).size(), 0, "副本：没漏")
	var on := _row(o, "店里 N")
	t.check(String(on["before"]["overlay"]) != String(on["after"]["overlay"]), "原样：店屏换了实例")
	t.eq(int(on["after"]["session"]), int(on["before"]["session"]), "原样：会话还是那一个")
	t.eq(int(c.guard.blocked.size()), 5, "副本：拦下 N 1 下 + 按住 N 1 下 + 3 下重复")
	for r: Mod643Run in [o, c]:
		t.eq(String(_row(r, "地图 N")["after"]["say"]), UiText.t("notice.nothing_to_reopen"), "离店后地图 N：提示没什么可重开")
	o.close()
	c.close()


static func frame_one_shop(t: TestCase, root: Window) -> void:
	t.begin("种子 1 店里按 1：原样底下地图缩放 1 倍并写进设置，副本不动；离店后地图 1 照常")
	var p := _pair(t, root, "one_shop")
	var o: Mod643Run = p[0]
	var c: Mod643Run = p[1]
	var ro := _row(o, "店里 1")
	t.eq([float(ro["before"]["zoom"]), float(ro["after"]["zoom"]), float(ro["after"]["saved_zoom"])], [0.6, 1.0, 1.0], "原样：店后面镜头 0.6 → 1，设置记 1")
	var rc := _row(c, "店里 1")
	t.eq([float(rc["after"]["zoom"]), float(rc["after"]["saved_zoom"])], [0.6, 0.0], "副本：镜头与设置不动")
	t.eq([float(_row(c, "地图 1")["after"]["zoom"]), float(_row(c, "地图 1")["after"]["saved_zoom"])], [1.0, 1.0], "副本：回图后 1 照常")
	_common(t, T.judge(o), "原样")
	_common(t, T.judge(c), "副本")
	o.close()
	c.close()


static func frame_scale_reenter(t: TestCase, root: Window) -> void:
	t.begin("种子 12 秤上有货按 N / 1；种子 1 离店重入后按 N / 1")
	var p := _pair(t, root, "scale_n")
	var o: Mod643Run = p[0]
	var c: Mod643Run = p[1]
	var rn := _row(o, "秤上有货按 N")
	t.check(String(rn["before"]["scale"]).begins_with("买 ") and String(rn["after"]["scale"]) == String(rn["before"]["scale"]), "原样：重造后秤上那件还在")
	t.eq((T.judge(o)["leaks"] as Array).size(), 2, "原样：N 重造、1 改缩放")
	t.eq((T.judge(c)["leaks"] as Array).size(), 0, "副本：没漏")
	o.close()
	c.close()
	var q := _pair(t, root, "reenter")
	o = q[0]
	c = q[1]
	t.eq((T.judge(o)["leaks"] as Array).size(), 2, "重入后原样照漏")
	t.eq((T.judge(c)["leaks"] as Array).size(), 0, "重入后副本没漏")
	t.check(int(_row(o, "重入")["after"]["session"]) != int(_row(o, "进店")["after"]["session"]), "重入是新会话")
	o.close()
	c.close()


static func frame_esc_frame(t: TestCase, root: Window) -> void:
	t.begin("同一帧 Esc 再 N / N 再 Esc / Esc 再 1：离店那一下之后按键归地图")
	var p := _pair(t, root, "esc_frame")
	for r: Mod643Run in p:
		var a := _row(r, "同一帧 Esc 再 N")
		t.eq([String(a["after"]["screen"]), String(a["after"]["say"])], ["map", UiText.t("notice.nothing_to_reopen")], "Esc 先离店，N 落在地图上")
		var b := _row(r, "同一帧 N 再 Esc")
		t.eq([String(b["after"]["screen"]), int(b["after"]["shops"])], ["map", 0], "N 再 Esc：回到地图、没留下店屏")
		t.eq(float(_row(r, "同一帧 Esc 再 1")["after"]["saved_zoom"]), 1.0, "Esc 再 1：1 落在地图上")
	var o: Mod643Run = p[0]
	var c: Mod643Run = p[1]
	var bo := _row(o, "同一帧 N 再 Esc")
	t.eq(int(bo["after"]["counts"]["made"]) - int(bo["before"]["counts"]["made"]), 1, "原样：N 先重造一次店屏再被 Esc 离开")
	t.eq(c.guard.blocked.size(), 1, "副本：只拦了店还在上时那一下 N")
	o.close()
	c.close()


static func frame_direct(t: TestCase, root: Window) -> void:
	t.begin("直接调用（不经按键）：reopen() / reopen_node() 两边都重造店屏，副本只管按键")
	var p := _pair(t, root, "direct")
	for r: Mod643Run in p:
		var a := _row(r, "店里直接调 reopen()")
		t.eq(a["ret"], true, "reopen() 返回真")
		t.check(String(a["before"]["overlay"]) != String(a["after"]["overlay"]), "店屏换了实例")
		t.eq(int(a["after"]["shops"]), 1, "只有一块店屏")
		var s := _row(r, "秤上有货直接调 reopen()")
		t.eq(String(s["after"]["scale"]), String(s["before"]["scale"]), "秤上那件还在")
		_common(t, T.judge(r), "直接调用")
	t.eq((p[1] as Mod643Run).guard.blocked.size(), 0, "副本：直接调用不经它")
	for r: Mod643Run in p:
		r.close()


static func frame_rest_nothing(t: TestCase, root: Window) -> void:
	t.begin("种子 9 休息点：营地盖死地图，数字键归营地；没用完离开后地图 N 重开营地；种子 12 出生点没什么可重开")
	var p := _pair(t, root, "rest")
	for r: Mod643Run in p:
		t.eq(String(_row(r, "进休息点")["after"]["owner"]), "-", "营地开着：地图被盖死")
		var n := _row(r, "地图按 N")
		t.eq(String(n["after"]["overlay"]).get_slice("#", 0), "rest_camp_screen", "没用完离开后 N 重开营地")
		t.check(String(_row(r, "营地按住 1（3 下重复）")["after"]["todo"]).contains("used_rest"), "营地数字 1 选了第一项（休息）")
		t.check(bool(T.judge(r)["top_legal"]), "营地数字键照常")
		t.eq(float(_row(r, "营地再按 1")["after"]["saved_zoom"]), 0.0, "营地里按 1 没动地图设置")
	t.eq((p[1] as Mod643Run).guard.blocked.size(), 0, "副本：地图被盖死时不拦")
	for r: Mod643Run in p:
		r.close()
	var q := _pair(t, root, "nothing")
	for r: Mod643Run in q:
		t.eq(String(_row(r, "地图按 N")["after"]["say"]), UiText.t("notice.nothing_to_reopen"), "出生点 N：提示没什么可重开")
		t.eq(int(_row(r, "按住 N（3 下重复）")["after"]["counts"]["made"]), 0, "按住 N 不开任何屏")
		t.eq([float(_row(r, "地图按 1")["after"]["zoom"]), float(_row(r, "地图按 1")["after"]["saved_zoom"])], [1.0, 1.0], "出生点 1：缩放 1 倍并记设置")
		t.eq(_row(r, "直接调 reopen()")["ret"], false, "直接调 reopen() 返回假")
		r.close()


static func frame_zoom_memory(t: TestCase, root: Window) -> void:
	t.begin("缩放记忆：手动放大（zoom_at）当场写进设置，店里也写；1 写 1")
	var p := _pair(t, root, "wheel")
	for r: Mod643Run in p:
		var a := _row(r, "店里手动放大一格（zoom_at）")
		t.eq(float(a["after"]["saved_zoom"]), float(a["after"]["zoom"]), "放大后设置跟着记")
		t.eq(float(_row(r, "地图 1")["after"]["saved_zoom"]), 1.0, "地图 1 记 1")
		r.close()
