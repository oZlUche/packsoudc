## MOD-538：出口弧段；独立重走两侧选边、弧长上限与尾段预留，对照原 _lay_exit_arc，并核成图保留与归属
extends RefCounted

const X := preload("res://core/run/mod_538/mod538_arc.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod538Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod538Config.from({"map.exit_arc_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod538Config.from({"map.exit_arc_detail": "on"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod538Config.from({"map.exit_arc_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod538Run.restore(JSON.parse_string(JSON.stringify(Mod538Run.save(c)))).why(), "off", "存读回")
	t.check(X.look().has("rows"), "开时出明细")


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：路线、尽头、尾段、换乘弧、保护边与原 _lay_exit_arc 一致")
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r["mine"]
	var eq: Dictionary = by["两侧等长"]
	t.check(bool(eq["tie"]) and int(eq["pick"]) == 1, "两侧等长：留 +1")
	t.eq(eq["path"], [1, 2, 3], "上限 3、可用 2：入路 2 个")
	t.eq(eq["tail"], [4], "尾段留 1 个")
	var sh: Dictionary = by["较短侧能会合"]
	t.eq(int(sh["pick"]), 1, "能相遇的短边优先")
	t.eq(String(sh["minus"]["why"]), "受保护非路线点", "长边遇受保护的非路线点")
	t.eq(int(sh["take"]), 0, "只有 1 个空点：不入路")
	t.eq(int(sh["end"]), 1, "尽头 = 径向最后一个点")
	t.eq(sh["tail"], [2], "空点全给尾段")
	var im: Dictionary = by["立即相遇"]
	t.check(bool(im["immediate"]), "立即相遇")
	t.eq(im["arc"], [1, 2], "尽头直连相遇点")
	var cz: Dictionary = by["横跨零槽"]
	t.check(bool(cz["crossed"]), "跨零")
	t.eq(cz["path"], [7, 8, 1], "槽 7 → 0 入路")
	var cut: Dictionary = by["空白截断"]
	t.eq(String(cut["minus"]["why"]), "空白截断", "-1 越过跨空槽上限")
	t.eq(int(cut["meets"]), -1, "两边都没相遇")
	t.eq(cut["tail"], [], "没有尾段")
	var gd: Dictionary = by["受保护的非路线点"]
	t.eq(String(gd["plus"]["why"]), "受保护非路线点", "+1 遇受保护点")
	t.eq(String(gd["minus"]["why"]), "高危区点", "-1 遇高危区点")
	var cap: Dictionary = by["弧长上限"]
	t.check(bool(cap["capped"]), "被上限截短")
	t.eq(cap["tail"], [5, 6], "尾段留 2 个")
	var rd: Dictionary = by["绕回路线头"]
	t.eq(String(rd["plus"]["why"]), "绕回路线头", "绕一整圈回到路线头")
	t.check(not bool(rd["end_dup"]), "尽头不重复入路")


static func run_real(t: TestCase) -> void:
	t.begin("实图：每次出口弧与独立重放一致；成图弧边保留、归属一致")
	for p: Array in [[5381, ""], [5384, "large"]]:
		var r := X.real(int(p[0]), String(p[1]))
		t.eq(r["bad"], [], "%d %s" % [p[0], p[1]])
		t.check(bool(r["made"]), "%d 出图" % int(p[0]))
		for row: Dictionary in r["rows"]:
			var kp: Dictionary = row["kept"]
			if kp.is_empty():
				continue
			t.eq(kp["lost"], [], "%d 弧边都在" % int(p[0]))
			t.check(bool(kp["end_ok"]) and bool(kp["exit_ok"]) and bool(kp["meet_ok"]), "%d 尽头 / exit_ids / 相遇点" % int(p[0]))
	var s := X.scan("large", 5304, 1)
	t.eq(int(s["bad"]), 0, "large 5304 一致")
	t.check(int(s["end_dup"]) > 0, "large 5304：尽头落在合流共用点上")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
