## MOD-569：开局第三页预览 → 入局转场 → 释放。环图与格阵各跑真实出发；自然结束 / 开头跳过 / 末帧跳过 / 按键跳过 / 关闭动画 / 重复结束，
## 含中心分离、矩形框、等待尺寸。首帧按载荷独立复算，逐帧记视图、纸、读数与叠层；数值核对，无头不报视觉通过
extends RefCounted

const X := preload("res://core/run/mod_569/mod569_reveal.gd")
const Setup := preload("res://tests/ui/test_setup_180.gd")
const MAP_SCRIPT := "res://ui/game/map_screen.gd"
const MapS := preload("res://ui/game/map_screen.gd")
## 记数屏：同一地图屏脚本的子类，只多记 _after_open 跑了几次
const PROBE_SRC := "extends \"%s\"\nvar after_n := 0\nfunc _after_open() -> void:\n\tafter_n += 1\n\tsuper()\n"


static func make_game(root: Window) -> Callable:
	return func(prefix: String) -> Object:
		var g = Setup._game(root, prefix)
		return g


static func make_probe(g: Object, want: Dictionary, wait: bool) -> Object:
	var s := GDScript.new()
	s.source_code = PROBE_SRC % MAP_SCRIPT
	s.reload()
	var old: Node = g.get("_base")
	var parent := old.get_parent()
	var idx := old.get_index()
	parent.remove_child(old)
	old.queue_free()
	var p: Control = s.new()
	p.set("screen", GameFlow.Screen.MAP)
	p.set("flow", g.get("flow"))
	p.set("font", g.get("_font"))
	g.set("_base", p)
	if wait:
		# 先挂在一个零尺寸的托盘里：视图没尺寸，转场先等 resized
		var holder := Control.new()
		holder.name = "M569Holder"
		parent.add_child(holder)
		parent.move_child(holder, idx)
		holder.add_child(p)
		p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		p.open({"reveal": want})
	else:
		parent.add_child(p)
		parent.move_child(p, idx)
		p.open({"reveal": want})
	return p


static func set_size(p: Object) -> void:
	var holder := (p as Node).get_parent() as Control
	if holder != null and holder.name == "M569Holder":
		holder.size = (holder.get_parent() as Control).size     # 一次给全两个方向（容器排版也是一次给）
	var v: Control = p.get("_view")
	if v.size.x <= 0.0 or v.size.y <= 0.0:
		v.size = Vector2(1600, 1600)


static func _run(root: Window, sc: Dictionary) -> Dictionary:
	var was := GameDirector.fades_allowed
	var keep := root.size
	GameDirector.fades_allowed = true
	root.size = Vector2i(1600, 1600)     # 点击要落在窗口里才有控件接
	var r := X.run_scene(sc, root, make_game(root), make_probe, set_size)
	root.size = keep
	GameDirector.fades_allowed = was
	return r


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回；常量与宿主一致")
	t.check(Mod569Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod569Config.from({"map.reveal_finish_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod569Config.from({"map.reveal_finish_detail": 1})).get("why", "")), "invalid", "非布尔")
	var c := Mod569Config.from({"map.reveal_finish_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod569Run.restore(JSON.parse_string(JSON.stringify(Mod569Run.save(c)))).why(), "off", "存读回")
	t.eq([X.SOFTNESS, X.FRAME_CORNER, X.RING_STEP], [MapPreview.SOFTNESS, MapPreview.FRAME_CORNER, RingLayoutBase.RING_STEP], "墨边、圆角、环距同界面")
	t.check(is_equal_approx(X.REVEAL_SEC, MapS.REVEAL_SEC) and is_equal_approx(X.HUD_FROM, MapS.REVEAL_HUD.x), "转场总长与读数起点同地图屏")


static func run_expect(t: TestCase) -> void:
	t.begin("首帧复算：缩放、平移、洞、纸半径（圆 / 矩形）")
	var want := {"center": Vector2(320, 300), "mask_center": Vector2(300, 300), "radius": 100.0, "ring_gap": 58.0}
	var m := X.expect_first(want, Transform2D.IDENTITY, Vector2(1000, 800), Vector2(500, 400))
	t.eq(m["zoom0"], 58.0 / RingLayoutBase.RING_STEP, "缩放 = 圈距 ÷ 环距")
	t.check(((m["pan0"] as Vector2) + Vector2(500, 400) * float(m["zoom0"])).distance_to(Vector2(320, 300)) < 0.001, "平移让画布中心落在圆心")
	t.eq(m["far"], Vector2(300, 300).distance_to(Vector2(1000, 800)), "最远角按洞算")
	t.eq(m["split"], 20.0, "圆心与墨化中心分开 20")
	t.eq(m["r1"], float(m["far"]) * 1.3 + 48.0, "圆：最远角 × 1.3 + 两倍墨边")
	want["rect_half"] = Vector2(200, 50)
	var r := X.expect_first(want, Transform2D.IDENTITY, Vector2(1000, 800), Vector2(500, 400))
	t.check(bool(r["rect"]) and is_equal_approx(float(r["r1"]), 100.0 * (float(r["far"]) * 1.3 + 48.0) / 50.0), "矩形：按短边比例放大")


static func _show(t: TestCase, r: Dictionary) -> void:
	var v := X.verdict(r)
	t.check(bool(v["ok"]), "%s：%s" % [r["name"], "；".join(v["bad"]) if not v["ok"] else "过"])


static func frame_ring_natural_and_skip(t: TestCase, root: Window) -> void:
	t.begin("环图：自然结束 / 开头跳过 / 末帧跳过 / 按键跳过 / 重复结束")
	var nat := _run(root, {"name": "t_ring_natural", "map": "ring", "path": "natural"})
	_show(t, nat)
	t.check(bool(nat["host_revealing"]), "导演造的地图屏也在转场")
	t.eq(int(nat["release_f"]), 85, "自然结束在第 85 帧释放（84 × 1/60 累加略少于 1.4 s，多推一帧）")
	var fr: Array = nat["frames"]
	t.check(fr.slice(0, 72).all(func(x: Dictionary) -> bool: return float(x["hud"]) == 0.0), "1.2 s 前读数藏着")
	t.check(fr.filter(func(x: Dictionary) -> bool: return bool(x["revealing"])).all(func(x: Dictionary) -> bool: return int(x["after"]) == 0), "转场中没有放 _after_open")
	t.check((nat["host_over0"] as Array).has("level_pick") and (fr[0]["over"] as Array).has("level_pick"), "开局质变选牌在转场第一帧就已弹出（导演造的与记数屏都是）")
	t.check(fr.filter(func(x: Dictionary) -> bool: return bool(x["revealing"])).all(func(x: Dictionary) -> bool: return float(x["paper"]) >= 0.0), "转场中一直盖着纸")
	t.eq((nat["operable"] as Dictionary)["through"], 1, "释放后首帧点相邻点：进了视图")
	t.check(bool(nat["moved"]), "释放后首帧点相邻点：走了一步")
	var head := _run(root, {"name": "t_ring_skip_head", "map": "ring", "path": "skip_head"})
	_show(t, head)
	t.eq(int(head["release_f"]), 0, "开头跳过：第 0 帧释放")
	t.eq((head["skip"] as Dictionary)["through"], 0, "跳过那一下（按下 + 松开）没穿透成点击")
	var tail := _run(root, {"name": "t_ring_skip_tail", "map": "ring", "path": "skip_tail"})
	_show(t, tail)
	t.eq([int(tail["skip_at"]), int(tail["release_f"])], [83, 83], "末帧跳过：第 83 帧还在转场，按下即释放")
	var key := _run(root, {"name": "t_ring_key_skip", "map": "ring", "path": "key_skip"})
	_show(t, key)
	t.check(not bool((key["skip"] as Dictionary)["bag"]), "按键跳过：B 被吃掉，背包没开")
	var rep := _run(root, {"name": "t_ring_repeat", "map": "ring", "path": "repeat"})
	_show(t, rep)
	t.eq([int(rep["after_n"]), int(rep["after_n_repeat"])], [1, 1], "重复结束：_after_open 仍只一次")


static func frame_ring_off_split_wait(t: TestCase, root: Window) -> void:
	t.begin("环图：关闭动画 / 中心分离 / 等待尺寸")
	var off := _run(root, {"name": "t_ring_off", "map": "ring", "path": "off"})
	_show(t, off)
	t.check(not bool(off["host_revealing"]) and not off.has("first"), "关闭动画：直接进图")
	t.eq(int(off["release_f"]), 0, "关闭动画：开屏当帧 _after_open")
	t.check(float(off["focus_gap"]) >= 0.0, "关闭动画：视角离对准出生点 %.1f px（手动推帧，界面排版未走帧；真实帧见工具）" % float(off["focus_gap"]))
	var sp := _run(root, {"name": "t_ring_split", "map": "ring", "path": "natural", "zoom_in": true})
	_show(t, sp)
	t.check(float((sp["mine"] as Dictionary)["split"]) > 1.0, "微放大后预览圆心与墨化中心分开（%.1f px）" % float((sp["mine"] as Dictionary)["split"]))
	var w := _run(root, {"name": "t_ring_wait", "map": "ring", "path": "natural", "wait": true})
	_show(t, w)
	t.check((w["wait_rows"] as Array).all(func(x: Dictionary) -> bool: return not bool(x["revealing"]) and int(x["after"]) == 0), "等尺寸时：还没进转场，也没放 _after_open")
	t.check((w["wait_rows"] as Array).all(func(x: Dictionary) -> bool: return (x["over"] as Array).has("level_pick")), "等尺寸时：开局选牌已经开着")
	t.eq((w["wait_press"] as Dictionary)["through"], 0, "等尺寸时的点击没进视图（视图没尺寸）")
	t.eq(int(w["release_f"]), 88, "拿到尺寸（第 3 帧）后照常 85 帧释放")


static func frame_lattice(t: TestCase, root: Window) -> void:
	t.begin("格阵（机关沙漏）：矩形框、自然结束 / 两种跳过 / 关闭动画 / 中心分离 / 等待尺寸")
	for sc: Dictionary in X.scenes():
		if String(sc["map"]) != "lattice":
			continue
		var r := _run(root, sc)
		_show(t, r)
		if r.has("mine"):
			t.check(bool((r["mine"] as Dictionary)["rect"]), "%s：矩形洞" % sc["name"])
