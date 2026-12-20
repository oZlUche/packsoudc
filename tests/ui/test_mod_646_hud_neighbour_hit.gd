## MOD-646：首步邻点在顶栏 / 读数 / 教程 / 视口边上时，鼠标真正落在哪、实按走没走。真实游戏屏，鼠标经视口 push_input。
## 原样 = 宿主照旧；副本 = 所有可走邻点都不在安全区里时把视野平移（只改地图视图的 pan）。
extends RefCounted

const T := preload("res://tools/mod_646_hud_neighbour_hit.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关 map.neighbour_reach：缺省开；关了 / 非布尔只停本项；未知键原样留；存读一致")
	t.eq(Mod646Config.from({}).why(), "", "缺省开")
	t.eq(Mod646Config.from({Mod646Config.KEY: false}).why(), "off", "关")
	t.eq(Mod646Config.from({Mod646Config.KEY: "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod646Config.from({Mod646Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod646Run.restore(Mod646Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod646Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod646Run.look(Mod646Config.from({Mod646Config.KEY: false}), [{"a": 1}]).get("why", "")), "off", "关了只回原因")
	t.check(not Mod646Run.look(Mod646Config.from({Mod646Config.KEY: 0}), [{"a": 1}]).has("rows"), "非布尔不给明细")


static func _r(at: Vector2, hit_map: bool, coach: bool = false) -> Dictionary:
	return {"id": 1, "at": at, "view": Rect2(0, 0, 1600, 1000), "safe": Rect2(0, 100, 1600, 800), "reach": 20.0, "hit": "x", "hit_map": hit_map, "coach": coach}


static func run_reach(t: TestCase) -> void:
	t.begin("纯判：出视口 / 教程 / 读数挡 / 顶栏那条里 / 底部读数那条里 / 安全区；副本只在一个安全区邻点都没有时给平移")
	t.eq(Mod646Reach.classify(_r(Vector2(800, -5), true)), Mod646Reach.OFF, "视口外")
	t.eq(Mod646Reach.classify(_r(Vector2(800, 500), false, true)), Mod646Reach.TUTORIAL, "教程罩着、没落到地图")
	t.eq(Mod646Reach.classify(_r(Vector2(800, 500), true, true)), Mod646Reach.OK, "教程开着但落到地图 = 照算")
	t.eq(Mod646Reach.classify(_r(Vector2(800, 50), false)), Mod646Reach.HUD, "读数盖着")
	t.eq(Mod646Reach.classify(_r(Vector2(800, 50), true)), Mod646Reach.UNDER_BAR, "顶栏那条里、点击穿到地图")
	t.eq(Mod646Reach.classify(_r(Vector2(800, 950), true)), Mod646Reach.BELOW, "底部读数那条里")
	t.eq(Mod646Reach.classify(_r(Vector2(800, 500), true)), Mod646Reach.OK, "安全区")
	t.check(Mod646Reach.clickable(Mod646Reach.UNDER_BAR) and not Mod646Reach.clickable(Mod646Reach.HUD), "点得到 = 落在地图上")
	var tl := Mod646Reach.tally([_r(Vector2(800, 50), true), _r(Vector2(800, 500), true), _r(Vector2(800, 50), false)])
	t.eq([tl[Mod646Reach.OK], tl[Mod646Reach.UNDER_BAR], tl[Mod646Reach.HUD]], [1, 1, 1], "计数")
	t.eq(String(Mod646Reach.plan([]).get("why")), "no_moves", "没邻点不调")
	t.eq(String(Mod646Reach.plan([_r(Vector2(800, 50), true), _r(Vector2(800, 500), true)]).get("why")), "has_ok", "有一个在安全区就不调")
	var p := Mod646Reach.plan([_r(Vector2(700, 40), true), _r(Vector2(900, 60), false)])
	t.check(bool(p["need"]), "全不在安全区：要调")
	t.eq(p["delta"], Vector2(0, 100 + 32 - 40), "往下挪到安全区上沿 + 命中半径 + 余量")
	var wide := Mod646Reach.plan([_r(Vector2(800, 0), true), _r(Vector2(800, 1000), true)])
	t.eq((wide["delta"] as Vector2).y, 0.0, "装不下：两头对中")


static func _row(r: Mod646Run, label: String) -> Dictionary:
	for row: Dictionary in r.rows:
		if String(row["label"]) == label:
			return row
	return {}


static func _pair(t: TestCase, root: Window, scene: String) -> Array:
	var keep := UiText.lang
	var mk := T.make_game(root)
	var o := T.run_scene(mk, scene, false)
	o.close()
	var c := T.run_scene(mk, scene, true)
	c.close()
	root.size = Vector2i(1600, 1000)
	UiText.lang = keep
	t.check(o.run != null and c.run != null, scene + "：开成局")
	return [o, c]


static func _ids(rows: Array, kind: String) -> Array:
	var out: Array = []
	for row: Dictionary in rows:
		if String(row["kind"]) == kind:
			out.append(int(row["id"]))
	return out


static func _common(t: TestCase, o: Mod646Run, c: Mod646Run, scene: String) -> void:
	var jo := T.judge(o)
	var jc := T.judge(c)
	t.check(bool(jo["bar_still"]), scene + "：按顶栏空处不走步")
	t.check(bool(jo["blocked_still"]), scene + "：按被读数盖住的节点中心不走步")
	t.check(bool(jo["one_step"]) and bool(jc["one_step"]), scene + "：落在地图上的一次点选 = 恰好走一步、走到那个点")
	t.check(bool(jo["view_still"]), scene + "：拖图 / 缩放 / 重开不走步")
	t.check(bool(jo["not_dead"]) and not (jo["want"] as Array).is_empty(), scene + "：开局点不到的邻点拖图后都进了安全区（要拖图不算死局）")
	t.check(bool(jc.get("copy_opened", false)), scene + "：副本在拖到全挡后平移，安全区里又有邻点")
	t.check(not bool(jo.get("copy_opened", false)), scene + "：原样不动镜头")
	t.eq(String(_row(o, "开局副本看视野").get("kind", "")), "copy", scene + "：开局有安全区邻点时副本也看一眼")
	t.eq(String(o.plans[0].get("why", "")), "has_ok", scene + "：开局有安全区邻点 = 副本不调")


static func frame_s11(t: TestCase, root: Window) -> void:
	t.begin("种子 11 起点 1（中文 1600×1000）：倒计时盖住 10（整圈）、经验条盖住 11 的中心（边缘按得到）、2 在视口上沿外；9 / 18 在安全区")
	var p := _pair(t, root, "s11_zh")
	var o: Mod646Run = p[0]
	var c: Mod646Run = p[1]
	_common(t, o, c, "s11")
	var open: Dictionary = o.rows[0]["after"]
	t.eq(String(open["window"]), "真实 1600x1000 / 逻辑 1600x1000", "窗口与逻辑尺寸")
	t.eq([_ids(open["rows"], Mod646Reach.OFF), _ids(open["rows"], Mod646Reach.HUD), _ids(open["rows"], Mod646Reach.OK)], [[2], [10, 11], [9, 18]], "2 出视口、10 / 11 被盖、9 / 18 安全区")
	t.eq([String(_row(o, "按 10 中心（countdown_widget）").get("hit", "")), String(_row(o, "按 11 中心（xp_bar_widget）").get("hit", ""))], ["countdown_widget", "xp_bar_widget"], "中心落在倒计时 / 经验条上")
	t.eq(String(_row(o, "顶栏空处").get("hit", "")), "map_view", "顶栏本身不接鼠标：空处落到底下地图，但没压节点 = 不走")
	t.check(not _row(o, "按 10 没遮的边缘：整个圆都被挡").is_empty(), "10 的命中圆一圈都被倒计时盖住")
	t.eq(int(_row(o, "按 11 没遮的边缘")["after"]["here"]), 11, "按 11 没盖住的边缘走到 11")
	t.eq(String(_row(o, "悬停 10 上的读数后量 18").get("hit", "")), "map_view", "停在倒计时上时 18 仍落在地图上")
	var cp := _row(c, "全挡后副本调视野")
	t.check(int(cp["before"]["tally"][Mod646Reach.OK]) == 0 and int(cp["after"]["tally"][Mod646Reach.OK]) > 0, "副本：拖到全挡后平移，安全区里又有邻点")


static func frame_s11_en_narrow(t: TestCase, root: Window) -> void:
	t.begin("同一开局英文 1280×720：逻辑宽 1777、高 1000，邻点同高、分类不变")
	var p := _pair(t, root, "s11_en_narrow")
	var o: Mod646Run = p[0]
	var c: Mod646Run = p[1]
	_common(t, o, c, "s11 窄窗英文")
	var open: Dictionary = o.rows[0]["after"]
	t.eq([String(open["window"]), String(open["lang"])], ["真实 1280x720 / 逻辑 1777x1000", "en"], "窗口与逻辑尺寸、语言")
	t.eq([_ids(open["rows"], Mod646Reach.OFF), _ids(open["rows"], Mod646Reach.HUD), _ids(open["rows"], Mod646Reach.OK)], [[2], [10, 11], [9, 18]], "分类同中文宽窗")


static func frame_s28(t: TestCase, root: Window) -> void:
	t.begin("种子 28 起点 1：9 在顶栏那一条里（点击穿过顶栏、走一步），经验条盖住 10 的中心，8 在视口上沿外")
	var p := _pair(t, root, "s28")
	var o: Mod646Run = p[0]
	var c: Mod646Run = p[1]
	_common(t, o, c, "s28")
	var open: Dictionary = o.rows[0]["after"]
	t.eq([_ids(open["rows"], Mod646Reach.OFF), _ids(open["rows"], Mod646Reach.UNDER_BAR), _ids(open["rows"], Mod646Reach.HUD), _ids(open["rows"], Mod646Reach.OK)], [[8], [9], [10], [2]], "8 出视口、9 顶栏那条、10 被盖、2 安全区")
	var r9 := _row(o, "按 9 中心（under_bar）")
	t.eq([String(r9.get("hit", "")), int(r9["after"]["here"])], ["map_view", 9], "9 在顶栏那条里：点击穿过顶栏，走到 9")
	t.eq(String(_row(o, "按 10 中心（xp_bar_widget）").get("hit", "")), "xp_bar_widget", "10 的中心落在经验条上")
	t.eq(int(_row(o, "按 10 没遮的边缘")["after"]["here"]), 10, "边缘避开屏外小棋子，按到 10")


static func frame_s19(t: TestCase, root: Window) -> void:
	t.begin("种子 19 起点 2：等级读数盖住 10 的中心，按没盖住的边缘走一步；1 在视口上沿外，拖图拖得进来")
	var p := _pair(t, root, "s19")
	var o: Mod646Run = p[0]
	var c: Mod646Run = p[1]
	_common(t, o, c, "s19")
	t.eq(String(_row(o, "按 10 中心（level_widget）").get("hit", "")), "level_widget", "10 的中心落在等级读数上")
	var e := _row(o, "按 10 没遮的边缘")
	t.eq([String(e.get("hit", "")), int(e["after"]["here"]) if not e.is_empty() else -1], ["map_view", 10], "按 10 没盖住的边缘走到 10")


static func run_indicator(t: TestCase) -> void:
	t.begin("纯判：落在地图上但压着屏外小棋子 = 按了回正、不算点得到")
	var r := _r(Vector2(800, 500), true)
	r["indicator"] = true
	t.eq(Mod646Reach.classify(r), Mod646Reach.INDICATOR, "屏外小棋子")
	t.check(not Mod646Reach.clickable(Mod646Reach.INDICATOR), "不算点得到")
