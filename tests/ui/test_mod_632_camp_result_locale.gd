## MOD-632：营地使用结果在切语与重绘后的数值和文字。真实游戏屏（自由模式种子 9、起点 1，信仰自然，最近的休息点）。
## 宿主营地屏把结果存成成品文字（_note_text）；副本存消息键 + 当次参数，按当前语言重绘、数值不动、不重新结算。
extends RefCounted

const T := preload("res://tools/mod_632_camp_result_locale.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 camp.result_redraw：缺省开；关了 / 非布尔只停副本；未知键原样留；存读一致")
	t.eq(Mod632Config.from({}).why(), "", "缺省开")
	t.eq(Mod632Config.from({Mod632Config.KEY: false}).why(), "off", "关")
	t.eq(Mod632Config.from({Mod632Config.KEY: "on"}).why(), "invalid", "非布尔只停本项")
	var c := Mod632Config.from({Mod632Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	var res := Mod632Result.new()
	res.add(Mod632Result.capture("r@5@1", 5, {"restored": 2}, 2, 3, 2))
	var back := Mod632Run.restore(Mod632Run.save(c, res))
	t.eq((back["cfg"] as Mod632Config).to_dict(), c.to_dict(), "开关存读一致")
	t.eq((back["copy"] as Mod632Result).book, res.book, "副本记录存读一致")
	t.eq(((Mod632Run.restore({})["cfg"]) as Mod632Config).why(), "", "没存过 = 缺省")


static func test_result(t: TestCase) -> void:
	t.begin("副本：按键 + 参数重绘；四种情况；同一 id 只收一次；判读")
	var a := Mod632Result.capture("r@5@1", 5, {"restored": 2}, 2, 3, 2)
	t.eq([a["case"], a["key"], a["args"]], ["partial", Mod632Result.REST_KEY, [2, 2, 3]], "体力未满")
	t.eq(String(Mod632Result.capture("x", 5, {"restored": 1}, 3, 3, 2)["case"]), "clip", "截断：写 2 实回 1")
	t.eq(String(Mod632Result.capture("x", 5, {"restored": 0}, 3, 3, 1)["case"]), "full", "满值：实回 0，仍是体力那一行")
	var p := Mod632Result.capture("x", 5, {"restored": 0, "xp": 5}, 2, 3)
	t.eq([p["case"], p["key"], p["args"]], ["pray", Mod632Result.PRAY_KEY, [5]], "祷告经验")
	t.eq(Mod632Result.render(a, "zh"), "体力 +2，现在 2 / 3", "中文")
	t.eq(Mod632Result.render(a, "en"), "Vitality +2, now 2 / 3", "英文")
	t.eq(Mod632Result.render(p, "en"), "XP +5", "祷告英文")
	t.eq(UiText.lang, "zh", "重绘不动全局语言")
	var res := Mod632Result.new()
	t.check(res.add(a), "收第一次")
	t.check(not res.add(a), "同一 id 再交不收")
	t.eq([res.order.size(), res.dup.size()], [1, 1], "只一条、记一次重复")
	t.eq(String(res.last_at(5)["id"]), "r@5@1", "按点找最近一次")
	t.check(res.last_at(4).is_empty(), "别的点没有")
	t.eq(String(Mod632Result.compare("体力 +2，现在 2 / 3", a, "en")["verdict"]), "old_lang", "英文界面宿主还是中文 = 旧语言")
	t.eq(String(Mod632Result.compare("", a, "zh")["verdict"]), "host_lost", "宿主没这一行")
	t.eq(String(Mod632Result.compare("体力 +2，现在 3 / 3", a, "zh")["verdict"]), "drift", "数值对不上")
	t.eq(String(Mod632Result.compare("Vitality +2, now 2 / 3", a, "en")["verdict"]), "same", "一致")
	t.eq(String(Mod632Result.compare("", {}, "zh")["verdict"]), "no_record", "还没用")


static func _flow(t: TestCase, mk: Callable, case: String, fid: String) -> Mod632Run:
	var r := T.run_flow(mk, case, fid)
	t.check(not r.rows.is_empty() and bool(r.rows[0]["camp"]), "%s·%s：走到营地屏" % [case, fid])
	return r


static func _verdicts(r: Mod632Run) -> Array:
	return r.rows.map(func(x: Dictionary) -> String: return String(x["cmp"]["verdict"]))


static func _common(t: TestCase, r: Mod632Run, s: String) -> Dictionary:
	var j := T.judge(r)
	t.check(bool(j["copy_ok"]), "%s：副本每步是当前语言、数值等于用的那一刻" % s)
	t.check(bool(j["no_repeat"]), "%s：后面的步不再扣时、不再回体力、不再发休息 / 结算 / 升级信号" % s)
	t.check(bool(j["one_notice"]), "%s：浮字只在用的那一步冒一次" % s)
	t.check(bool(j["one_panel"]), "%s：汇总只一块" % s)
	t.eq(int(j["copies"]), 1, "%s：副本只收一条" % s)
	return j


static func frame_use_live(t: TestCase, root: Window) -> void:
	t.begin("先用后换语（局内直切）：四种结果宿主切英文后还是中文；副本跟着换、数值不变")
	var mk := T.make_game(root)
	var want := {"partial": [2, 2, 3], "clip": [1, 3, 3], "full": [0, 3, 3], "pray": [5]}
	for c: String in want:
		var r := _flow(t, mk, c, "use_live")
		var j := _common(t, r, c)
		t.eq(j["rec"]["args"], want[c], "%s：记录参数" % c)
		t.eq(String(j["rec"]["case"]), c, "%s：情况" % c)
		t.eq(_verdicts(r), ["no_record", "same", "old_lang", "same"], "%s：宿主 用后一致 → 切英文仍中文 → 切回一致" % c)
		t.check(bool(r.rows[1]["floating"]) and bool(r.rows[1]["in_summary"]), "%s：用后冒字、汇总里有这一行" % c)
		t.check(bool(r.rows[2]["in_summary"]) and String(r.rows[2]["cmp"]["mine"]) == Mod632Result.render(j["rec"], "en"), "%s：英文时宿主汇总留旧行，副本是英文" % c)
		r.close()
	t.eq(UiText.lang, "zh", "语言回中文")


static func frame_live_use(t: TestCase, root: Window) -> void:
	t.begin("先换语后用：英文里用，切回中文后宿主留英文")
	var mk := T.make_game(root)
	for c: String in ["clip", "pray"]:
		var r := _flow(t, mk, c, "live_use")
		_common(t, r, c)
		t.eq(_verdicts(r), ["no_record", "no_record", "same", "old_lang"], "%s：英文用一致，切回中文宿主还是英文" % c)
		t.eq(String(r.rows[2]["host"]), Mod632Result.render(r.rows[2]["rec"], "en"), "%s：用时是英文" % c)
		r.close()


static func frame_menu(t: TestCase, root: Window) -> void:
	t.begin("中英往返（主菜单，游戏里唯一的切法）：存档退出再继续，宿主那一行没了；副本照留、跟着换语言")
	var mk := T.make_game(root)
	for c: String in ["partial", "pray"]:
		var r := _flow(t, mk, c, "use_menu")
		_common(t, r, c)
		t.eq(_verdicts(r), ["no_record", "same", "host_lost", "host_lost"], "%s：继续后宿主没这一行" % c)
		t.eq([String(r.rows[2]["snap"]["lang"]), String(r.rows[3]["snap"]["lang"])], ["en", "zh"], "%s：主菜单真切了语言" % c)
		t.eq(String(r.rows[2]["cmp"]["mine"]), Mod632Result.render(r.rows[1]["rec"], "en"), "%s：副本英文" % c)
		t.eq(String(r.rows[2]["snap"]["screen"]), "event", "%s：继续后停在营地" % c)
		r.close()


static func frame_bag(t: TestCase, root: Window) -> void:
	t.begin("收包重绘：宿主成品行留着、数值不随当前体力漂；副本同样不漂；同一结果再交不收")
	var mk := T.make_game(root)
	for c: String in ["partial", "full", "pray"]:
		var r := _flow(t, mk, c, "bag")
		var j := _common(t, r, c)
		t.eq(_verdicts(r), ["no_record", "same", "same", "same", "same"], "%s：每次重画宿主一致" % c)
		t.check(int(r.rows[3]["d_vit"]) < 0, "%s：构造体力 −3（最低 0）生效：%d" % [c, int(r.rows[3]["d_vit"])])
		t.eq(String(r.rows[3]["host"]), String(r.rows[1]["host"]), "%s：宿主历史行不漂" % c)
		t.eq(String(r.rows[3]["cmp"]["mine"]), String(r.rows[1]["cmp"]["mine"]), "%s：副本历史行不漂" % c)
		t.eq(int(j["dup"]), 1, "%s：再交一次记重复" % c)
		t.check(not bool(r.rows[2]["floating"]), "%s：重画不再冒字" % c)
		r.close()


static func frame_reenter(t: TestCase, root: Window) -> void:
	t.begin("离开再入：宿主那一行没了；副本按点找回、切英文跟着换；不重复结算")
	var mk := T.make_game(root)
	for c: String in ["clip", "full", "pray"]:
		var r := _flow(t, mk, c, "reenter")
		_common(t, r, c)
		t.eq(_verdicts(r), ["no_record", "same", "host_lost", "host_lost"], "%s：再入后宿主没这一行" % c)
		t.eq(int(r.rows[2]["d_heard"]["rested"]), 0, "%s：再入不再休息" % c)
		t.eq(String(r.rows[3]["cmp"]["mine"]), Mod632Result.render(r.rows[1]["rec"], "en"), "%s：副本英文" % c)
		r.close()
	t.eq(UiText.lang, "zh", "语言回中文")


static func frame_replay(t: TestCase, root: Window) -> void:
	t.begin("两轮隔离重放：逐行相同")
	var mk := T.make_game(root)
	var a := T.run_flow(mk, "partial", "use_live")
	var ta := JSON.stringify(a.rows.map(func(x): return [x["host"], x["cmp"]["mine"], x["snap"]["vit"], x["snap"]["clock"]]))
	a.close()
	var b := T.run_flow(mk, "partial", "use_live")
	var tb := JSON.stringify(b.rows.map(func(x): return [x["host"], x["cmp"]["mine"], x["snap"]["vit"], x["snap"]["clock"]]))
	b.close()
	t.eq(ta, tb, "两轮相同")
