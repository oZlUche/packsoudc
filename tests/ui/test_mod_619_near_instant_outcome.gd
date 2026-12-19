## MOD-619：亲近自然（NEAR_KEY）在秒杀空结果、胜利、战败、战前返回后的去向。真实游戏屏，自由模式种子 9 起点 1。
## 首访 5、6 攒临时生命上限，点 6 第二次搜自然遇幼年焰狼，点 28 普通战斗点。逐步表与两轮重放见工具。
extends RefCounted

const T := preload("res://tools/mod_619_near_instant_outcome.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 faith.near_trace：缺省开；关了 / 非布尔只停明细；未知键原样留；存读一致")
	t.eq(Mod619Config.from({}).why(), "", "缺省开")
	t.eq(Mod619Config.from({Mod619Config.KEY: false}).why(), "off", "关")
	t.eq(Mod619Config.from({Mod619Config.KEY: 2}).why(), "invalid", "非布尔只停本项")
	var c := Mod619Config.from({Mod619Config.KEY: true, "x.y": "z"})
	t.eq(String(c.unknown["x.y"]), "z", "未知键留着")
	t.eq(Mod619Run.restore(Mod619Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod619Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod619Run.look(Mod619Config.from({Mod619Config.KEY: "on"}), null)["why"]), "invalid", "坏值 look 只回原因、不读局面")


static func tkv(h: Dictionary) -> bool:
	return bool(h.get("v6", false))


static func _row(h: Dictionary, how: String) -> Dictionary:
	for row: Dictionary in h["book"]:
		if String(row["how"]) == how:
			return row
	return {}


static func _fin(row: Dictionary) -> Dictionary:
	for e: Dictionary in row.get("heard", []):
		if String(e["sig"]) == "battle_finished":
			return e
	return {}


static func frame_win_loss(t: TestCase, root: Window) -> void:
	t.begin("首访累计、战前预览、实战生命上限、胜负都消耗；无牌对照")
	var mk := T.make_game(root)
	var w := T.run_scene(mk, "win")
	var steps: Array = w["walks"][0]["steps"]
	t.eq(float(steps[0]["near_after"]), 35.0, "首访休息点 +35")
	t.eq(float(steps[1]["near_after"]), 70.0, "首访搜索点再 +35")
	t.check(bool(w["search"]["met"]), "点 6 自然遇敌")
	t.eq(int(w["pre"]["compiled"]["hp"]), 230, "编译生命上限 160 + 70")
	t.eq(String(w["pre"]["strip"]["hp"]), "230", "战前屏生命签同编译")
	t.check(String(w["pre"]["strip"]["special"]).contains("+70"), "战前屏「特殊」列出亲近自然 +70")
	var wf := _fin(_row(w, "fight"))
	t.check(bool(wf["won"]) and not bool(wf["final_empty"]), "真打赢、结果不空")
	t.eq(int(wf["start_hp"]), 300, "实战开场生命上限 300（比战前屏多一份 70：观察）")
	t.eq(float(wf["near_seen"]), 0.0, "结算信号上已消耗")
	t.eq(float(w["end"]["near"]), 0.0, "赢后 NEAR_KEY 清掉")
	t.eq(int(w["end"]["compiled"]["hp"]), 160, "下一次编译回到 160")
	var wn := T.run_scene(mk, "win_nocard")
	t.eq(float(wn["walks"][0]["steps"][1]["near_after"]), 0.0, "无牌首访不攒")
	t.eq(int(_fin(_row(wn, "fight"))["start_hp"]), 160, "无牌实战开场 160 = 战前屏")
	var l := T.run_scene(mk, "loss")
	var lf := _fin(_row(l, "fight"))
	t.check(not bool(lf["won"]) and not bool(lf["final_empty"]), "点 28 真打输")
	t.eq(float(l["pre"]["near"]), 140.0, "四个首访非战斗点攒 140")
	t.eq(float(l["end"]["near"]), 0.0, "输了也消耗")
	t.eq(int(l["end"]["compiled"]["hp"]), 160, "输后下一次编译 160")
	var ln := T.run_scene(mk, "loss_nocard")
	t.eq(float(ln["end"]["near"]), 0.0, "无牌一直 0")
	t.eq(int(_fin(_row(ln, "fight"))["start_hp"]), 160, "无牌实战 160")


static func frame_return_and_smite(t: TestCase, root: Window) -> void:
	t.begin("战前返回（逃跑 / 交谈）保留；秒杀空结果保留并留到下一场真打；蛮神真秒杀不走自然结算；终局停在战败")
	var mk := T.make_game(root)
	var f := T.run_scene(mk, "flee")
	t.eq(float(f["walks"][2]["steps"][0]["near_after"]), 70.0, "休息点「先回地图」没算走过：回到点 5 又按首访加 35（观察）")
	t.check(not bool(f["v5"][0]["visited"]), "点 5「先回地图」后没标走过")
	var fl := _row(f, "flee")
	t.check(String(f["walks"][3]["steps"][-1]["type"]) == "search" and int(f["walks"].size()) == 5, "逃掉了：回地图走到点 28")
	t.eq(float(fl["after"]["near"]), float(fl["before"]["near"]), "逃跑不动 NEAR_KEY")
	t.eq((fl["heard"] as Array).filter(func(e: Dictionary) -> bool: return String(e["sig"]) == "battle_finished").size(), 0, "逃跑不发结算")
	t.eq(float(f["end"]["near"]), 0.0, "带到点 28 那一场才消耗")
	var ff := T.run_scene(mk, "flee_fail")
	var ffl := _row(ff, "flee")
	t.check((ffl["heard"] as Array).any(func(e: Dictionary) -> bool: return String(e["sig"]) == "battle_pending"), "没逃掉：照样挂起这一场")
	t.eq(float(ffl["after"]["near"]), float(ffl["before"]["near"]), "逃跑那一下不动 NEAR_KEY")
	t.eq(float(ff["end"]["near"]), 0.0, "没逃掉开打：结算消耗")
	var tk := T.run_scene(mk, "talk")
	t.check(tkv(tk), "交谈后点 6 标走过")
	t.eq(float(tk["walks"][2]["steps"][0]["near_after"]), float(tk["walks"][2]["steps"][0]["near_before"]), "重访走过的点 6 不加（只首访）")
	var trow := _row(tk, "press:talk")
	t.check(bool(trow["ok"]), "战前屏交谈成功")
	t.eq(float(trow["after"]["near"]), 70.0, "交谈跳过：保留")
	t.check((trow["heard"] as Array).any(func(e: Dictionary) -> bool: return String(e["sig"]) == "battle_skipped"), "发 battle_skipped、不发结算")
	var sd := T.run_scene(mk, "smite_direct")
	var pr := _row(sd, "press:uses")
	t.check(not bool(pr["ok"]) and (pr["actions"] as Array).is_empty(), "自然局战前屏没有秒杀按钮，流程入口也不行")
	var ds := _row(sd, "direct_smite")
	var df := _fin(ds)
	t.check(bool(df["final_empty"]) and bool(df["smite"]) and bool(df["won"]), "直接调：空结果、按赢收、发结算")
	t.eq(float(ds["after"]["near"]), 140.0, "空结果跳过 settle：NEAR_KEY 保留")
	t.eq(int(ds["after"]["compiled"]["hp"]), 300, "下一次编译仍带 +140")
	t.eq(float(sd["pre2"]["near"]), 210.0, "留下的加上新首访带到下一场")
	t.eq(float(sd["end"]["near"]), 0.0, "下一场真打才消耗")
	var br := T.run_scene(mk, "brute")
	var bp := _row(br, "press:uses")
	t.check(bool(bp["ok"]) and bool(_fin(bp)["final_empty"]), "蛮神局真按「神罚」：空结果")
	t.eq(float(bp["after"]["near"]), 50.0, "蛮神局不调自然结算：构造的 NEAR_KEY 原样")
	t.eq(int(bp["before"]["compiled"]["hp"]), 160, "蛮神局编译不读 NEAR_KEY")
	var te := T.run_scene(mk, "terminal")
	t.eq(String(te["end"]["phase"]), "DEFEATED", "体力扣光：整局结束")
	t.eq(float(te["end"]["near"]), 0.0, "终止前结算已消耗")


static func frame_replay_off(t: TestCase, root: Window) -> void:
	t.begin("两轮隔离重放一致；开关关不改结果与随机状态")
	var mk := T.make_game(root)
	t.check(bool(T.replay(mk, "smite_direct")["same"]), "秒杀对照两轮一致")
	var on := T.run_scene(mk, "loss")
	var off := T.run_scene(mk, "trace_off")
	t.eq(T._core(on["end"]), T._core(off["end"]), "开关关：点、阶段、NEAR_KEY、体力、随机流相同")
