## MOD-629：休息点未结事件与同点重复首访奖励。真实游戏屏（自由模式种子 9、起点 1：出生在 4，5 = 休息点）。
## 固定 5 ↔ 4 两次折返 35 → 70 → 105；先结清、异点、战后再入、新局同编号、无牌、升级；副本同一局同一地点只奖一次；两轮隔离重放。
extends RefCounted

const T := preload("res://tools/mod_629_rest_arrival_credit.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 faith.near_arrival_credit：缺省开；关了 / 非布尔只停明细；未知键原样留；存读一致")
	t.eq(Mod629Config.from({}).why(), "", "缺省开")
	t.eq(Mod629Config.from({Mod629Config.KEY: false}).why(), "off", "关")
	t.eq(Mod629Config.from({Mod629Config.KEY: "on"}).why(), "invalid", "非布尔只停本项")
	var c := Mod629Config.from({Mod629Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod629Run.restore(Mod629Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod629Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod629Run.look(Mod629Config.from({Mod629Config.KEY: 1}), [])["why"]), "invalid", "坏值只回原因")


static func _row(run: String, node: int, give: bool, hp: float = 35.0, cleared: bool = false) -> Dictionary:
	return {"run": run, "node": node, "gate": {"give": give, "hp": hp if give else 0.0, "why": "" if give else Mod629Credit.WHY_NOT_FIRST}, "cleared_before": cleared}


static func test_replay(t: TestCase) -> void:
	t.begin("副本：同一局同一地点只奖一次；换点照奖；新局重算；战后清零后同点不再奖")
	var q := Mod629Credit.replay([_row("a", 5, true), _row("a", 4, false), _row("a", 5, true), _row("a", 5, true)])
	t.eq((q["rows"] as Array).map(func(x: Dictionary) -> float: return float(x["copy_near"])), [35.0, 35.0, 35.0, 35.0], "折返：35 → 35 → 35")
	t.eq(String(q["rows"][2]["copy_why"]), Mod629Credit.WHY_SEEN, "第二次到 5：这一局奖过")
	t.eq(float(Mod629Credit.replay([_row("a", 5, true), _row("a", 6, true)])["near"]), 70.0, "异点照奖")
	t.eq(float(Mod629Credit.replay([_row("a", 5, true), _row("b", 5, true)])["near"]), 35.0, "新局同编号：各局各奖一次（新局从 0 起）")
	t.eq(float(Mod629Credit.replay([_row("a", 5, true), _row("a", 6, true), _row("a", 5, true, 35.0, true)])["near"]), 0.0, "战后清零后回到 5：不再奖")
	t.eq(Mod629Credit.line({"source": Mod629Credit.SRC_AGAIN, "gain": 35.0, "near_after": 70.0}, "zh"), "折返又算首访 +35 · 累计 70", "中文一行")
	t.eq(Mod629Credit.line({"source": "", "gain": 0.0, "near_after": 70.0}, "en"), "no bonus · total 70", "英文一行")


static func _rests(h: Dictionary) -> Array:
	return (h["rows"] as Array).filter(func(x: Dictionary) -> bool: return int(x["node"]) == T.REST)


static func _common(t: TestCase, h: Dictionary) -> void:
	var s := String(h["name"])
	for x: Dictionary in h["rows"]:
		t.check(bool(x["ok"]), "%s：第 %d 次到达是地图屏真实走的" % [s, int(x["k"])])
	t.check(bool(h["look_same"]), "%s：重算两次相同，随机流与累计不动" % s)
	t.eq(String(h["look_off"]["why"]), "off", "%s：开关关只回原因" % s)
	t.eq(String(h["look_bad"]["why"]), "invalid", "%s：写坏只停本项" % s)
	t.check(not (h["adjust"] as Array).is_empty(), "%s：人工调整单列" % s)


static func frame_shuttle(t: TestCase, root: Window) -> void:
	t.begin("固定 5 ↔ 4 两次折返：宿主 35 → 70 → 105，副本只奖一次；先结清只奖一次")
	var mk := T.make_game(root)
	var h := T.run_scene(mk, "shuttle")
	_common(t, h)
	var rs := _rests(h)
	t.eq(rs.map(func(x: Dictionary) -> float: return float(x["near_after"])), [35.0, 70.0, 105.0], "宿主累计 35 → 70 → 105")
	t.eq(rs.map(func(x: Dictionary) -> bool: return bool(x["first_visit"])), [true, true, true], "三次都当首访")
	t.eq(rs.map(func(x: Dictionary) -> bool: return bool(x["before"]["visited"])), [false, false, false], "「不算用掉」离开后 5 一直没标走过")
	t.eq(float(h["look"]["copy"]["near"]), 35.0, "副本：只奖一次")
	t.check(String(rs[2]["hint"]).contains("105"), "第三次提示共 105")
	t.eq((h["rows"] as Array).map(func(x: Dictionary) -> int: return int(x["actions"])), [1, 1, 1, 1, 1], "每步 1 行动")
	t.eq((h["rows"] as Array).map(func(x: Dictionary) -> int: return int(x["countdown"])), [35, 34, 33, 32, 31], "倒计时逐步 −1")
	t.check((rs[2]["options"] as Array).has("PassTime+Proceed+RestoreVitality") and (rs[2]["options"] as Array).has("OpenAltar"), "回来休息与神坛机会都还在")
	t.check(bool(h["extra"]["finished"]) and bool(h["extra"]["after_finish"]["visited"]), "最后休息 + 献祭结清后标走过")
	var sf := T.run_scene(mk, "settle_first")
	_common(t, sf)
	var r2 := _rests(sf)
	t.eq([bool(r2[1]["first_visit"]), float(r2[1]["near_after"])], [false, 35.0], "先结清：回来不是首访、不再加")
	t.eq(float(sf["look"]["copy"]["near"]), 35.0, "先结清：宿主与副本一致")


static func frame_paths(t: TestCase, root: Window) -> void:
	t.begin("异点 / 战后再入 / 新局同编号 / 无牌 / 升级")
	var mk := T.make_game(root)
	var o := T.run_scene(mk, "other_node")
	_common(t, o)
	t.eq([float(o["near"]), float(o["look"]["copy"]["near"])], [105.0, 70.0], "异点：宿主 105，副本 70（5 一次 + 6 一次）")
	t.check((o["extra"]["search_options"] as Array).has("PassTime+OpenSearch"), "搜索机会在")
	var b := T.run_scene(mk, "after_battle")
	_common(t, b)
	t.eq(float(b["extra"]["fight"]["near_after"]), 0.0, "战后清零")
	var last: Dictionary = (b["rows"] as Array)[-1]
	t.eq([int(last["node"]), bool(last["first_visit"]), float(last["gain"])], [T.REST, true, 35.0], "战后回到 5：宿主又当首访加 35")
	t.eq(float(b["look"]["copy"]["near"]), 0.0, "副本：5 这一局奖过，不再奖")
	var n := T.run_scene(mk, "new_run")
	_common(t, n)
	t.check(bool(n["extra"]["same_node"]) and String(n["extra"]["run_ids"][0]) != String(n["extra"]["run_ids"][1]), "新局同编号：同一个点 5、不同局号")
	t.eq((n["rows"] as Array).map(func(x: Dictionary) -> float: return float(x["gain"])), [35.0, 35.0], "新局照奖")
	t.eq(((n["look"]["copy"]["rows"]) as Array).map(func(x: Dictionary) -> bool: return bool(x["copy_give"])), [true, true], "副本新局也奖")
	var nc := T.run_scene(mk, "no_card")
	_common(t, nc)
	t.eq([float(nc["near"]), float(nc["look"]["copy"]["near"])], [0.0, 0.0], "无牌：都不加")
	t.eq(String(nc["rows"][0]["gate"]["why"]), Mod629Credit.WHY_NO_CARD, "无牌原因")
	var u := T.run_scene(mk, "upgrade")
	_common(t, u)
	t.eq(_rests(u).map(func(x: Dictionary) -> float: return float(x["gain"])), [35.0, 70.0], "升级后回来按升级版再加 70")
	t.eq(float(u["look"]["copy"]["near"]), 35.0, "副本：5 只奖一次（不因升级补差）")


static func frame_replay(t: TestCase, root: Window) -> void:
	t.begin("两轮隔离重放：同一场景两局逐行相同")
	var mk := T.make_game(root)
	var r := T.replay(mk, "shuttle")
	t.check(bool(r["same"]), "折返两轮相同（首个差异 %d）" % int(r["first_diff"]))
	var b := T.replay(mk, "after_battle")
	t.check(bool(b["same"]), "战后再入两轮相同（首个差异 %d）" % int(b["first_diff"]))
