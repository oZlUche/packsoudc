## MOD-625：搜索遭遇打赢之后。真实游戏屏，自由模式种子 9 起点 1：点 6 第二次搜自然遇火狼；直接迎战获胜、逃跑没逃掉后开战获胜、逃掉，
## 沿 _after_battle 跟到「再搜 / 走」再真实再搜或走；种子 3 点 18 打赢后的下一搜翻到东西。旧战前屏「开战」、旧事件按钮再按不扣两遍、不重复给奖。
## 布置单列：搜索上限摆到遇敌那一次、逃跑失败扣体力与「虚弱」、体力摆到正好扣光。截图与真实帧见工具。
extends RefCounted

const T := preload("res://tools/mod_625_search_win_resume.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 search.win_resume_trace：缺省开；关了 / 非布尔只停明细；未知键原样留；存读一致")
	t.eq(Mod625Config.from({}).why(), "", "缺省开")
	t.eq(Mod625Config.from({"search.win_resume_trace": false}).why(), "off", "关")
	t.eq(Mod625Config.from({"search.win_resume_trace": 1}).why(), "invalid", "非布尔只停本项")
	var c := Mod625Config.from({"search.win_resume_trace": true, "x.y": "z"})
	t.eq(String(c.unknown["x.y"]), "z", "未知键留着")
	t.eq(Mod625Run.restore(Mod625Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod625Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod625Run.look(Mod625Config.from({"search.win_resume_trace": "on"}), null, 0)["why"]), "invalid", "坏值 look 只回原因、不读局面")
	t.eq(String(Mod625Run.look(Mod625Config.from({"search.win_resume_trace": false}), null, 0)["why"]), "off", "关了 look 只回原因")
	var d := Mod625Track.delta({"vit": 9, "funds": 0, "done": 1, "closed": 0, "total": 1, "session_id": 5, "ground": [1], "bag": [], "haul": [2], "loot": [7], "buffs": [], "visited": false},
		{"vit": 6, "funds": 0, "done": 0, "closed": 2, "total": 2, "session_id": 0, "ground": [1, 2, 7], "bag": [], "haul": [], "loot": [], "buffs": ["weakened:5"], "visited": true})
	t.eq(d["new_ground"], [2, 7], "读数差：新落地")
	t.eq(int(d["vit"]), -3, "读数差：体力")
	t.eq(d["buffs_in"], ["weakened:5"], "读数差：新 buff")


static func _row(r: Mod625Run, stage: String, nth: int = 0) -> Dictionary:
	var k := 0
	for row in r.book:
		if String(row["stage"]) == stage:
			if k == nth:
				return row
			k += 1
	return {}


static func _sigs(row: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s: Dictionary in row.get("heard", []):
		out.append(String(s["sig"]))
	return out


static func _all(m: Dictionary, want: String) -> bool:
	if m.is_empty():
		return false
	for k in m:
		if String(m[k]) != want:
			return false
	return true


## 旧按钮再按的每一下：体力、钱、总账、搜索次数不动，没有新落地 / 新进包 / 新战利品，没有开战、结算信号
static func _no_double(t: TestCase, r: Mod625Run, scene: String) -> void:
	var n := 0
	for row: Dictionary in r.book:
		if not String(row["how"]) in ["old_fight", "old_option"]:
			continue
		n += 1
		var d: Dictionary = row["delta"]
		var quiet := int(d["vit"]) == 0 and int(d["funds"]) == 0 and int(d["total"]) == 0 and int(d["done"]) == 0 \
			and (d["new_ground"] as Array).is_empty() and (d["new_bag"] as Array).is_empty() and (d["loot_in"] as Array).is_empty()
		t.check(quiet, "%s：%s 不扣不给 %s" % [scene, row["stage"], str(d)])
		t.check(not _sigs(row).has("battle_finished") and not _sigs(row).has("search_closed") and not _sigs(row).has("loot_ready"),
			"%s：%s 没有开战 / 结算信号 %s" % [scene, row["stage"], str(_sigs(row))])
		t.check(str(row["ret"]) in ["false", "gone"], "%s：%s 返回 %s（拒 / 按钮已不在屏上）" % [scene, row["stage"], str(row["ret"])])
	t.check(n >= 2, "%s：旧按钮至少按了两下（%d）" % [scene, n])


static func frame_direct_win(t: TestCase, root: Window) -> void:
	t.begin("种子 9 点 6 直接迎战获胜：同一个会话接着开、回「再搜 / 走」；再搜第三次又遇上，再赢回「搜完了」；走 → exhausted；旧按钮不扣两遍")
	var mk := T.make_game(root)
	var h: Dictionary = T.run_scene(mk, "win_again")
	var r: Mod625Run = h["run"]
	var rr: Dictionary = h["res"]
	var sm: Dictionary = rr["summary"]
	t.eq(String(rr["enemy"]), "flame_wolf", "点 6 自然遇火狼")
	t.eq(int(rr["met_at"]), 2, "第二次搜遇的")
	var meet := _row(r, "迎战")
	t.eq(String(meet["after"]["screen"]), "prebattle", "迎战 → 战前屏")
	t.eq(String(meet["after"]["battle_enemy"]), "flame_wolf", "待战是火狼")
	t.check(not bool(meet["after"]["active"]) and bool(meet["after"]["session"]), "待战时会话还在、没开着")
	var win := _row(r, "开战")
	t.check(_sigs(win).has("battle_finished") and bool(win["heard"][0]["won"]), "开战打赢")
	t.check(bool(win["delta"]["session_same"]), "打赢后还是同一个会话")
	t.check(bool(win["after"]["active"]), "会话重新开着（resume）")
	t.eq(int(win["after"]["done"]), 2, "搜过次数照旧 2")
	t.eq(int(win["after"]["closed"]), 0, "总账没收")
	t.check(not bool(win["after"]["visited"]), "点还没用过")
	t.eq(String(win["after"]["event"]), "search_again", "挂「再搜 / 走」")
	t.check(not (win["after"]["loot"] as Array).is_empty(), "战利品在战利品箱里")
	var view := _row(r, "看完叠层")
	t.eq(String(view["after"]["screen"]), "event", "收起战利品屏回事件屏")
	t.eq(view["delta"]["new_ground"], win["after"]["loot"], "战利品屏收起：没拿的全落地")
	t.check(String((view["after"]["buttons"] as Array)[0]).begins_with("再搜一次"), "按钮：再搜一次 %s" % str(view["after"]["buttons"]))
	var again := _row(r, "再搜")
	t.check(bool(again["delta"]["session_same"]), "再搜：同一个会话")
	t.eq(int(again["delta"]["done"]), 1, "再搜扣一次搜索次数")
	t.check(not _sigs(again).has("search_opened"), "再搜不开新会话（没有 search_opened）")
	t.eq(String(again["after"]["event"]), "search_encounter", "第三次搜又遇上（自然）")
	var win2 := _row(r, "开战", 1)
	t.check(bool(win2["heard"][0]["won"]), "第二场也赢")
	t.eq(String(win2["after"]["event"]), "search_done", "搜满：回「搜完了」")
	t.check(bool(win2["after"]["exhausted"]), "会话搜满")
	var leave := _row(r, "走")
	t.eq(String(leave["after"]["screen"]), "map", "走 → 地图")
	t.eq(sm["closes"], ["exhausted"], "会话结束原因 exhausted")
	t.eq(int(sm["closed"]), 3, "三次搜索记进总账")
	t.check(bool(sm["visited"]), "点用过")
	t.eq(int(sm["finished"]), 2, "两场")
	t.check(_all(sm["places"]["finds"], "ground"), "本次搜索收获在地上 %s" % sm["places"]["finds"])
	t.check(_all(sm["places"]["drops"], "ground"), "两场掉落在地上 %s" % sm["places"]["drops"])
	t.check(sm["nexts"].is_empty(), "打赢后的下一搜是遇敌、没有新物品")
	_no_double(t, r, "win_again")
	r.close()
	var h2: Dictionary = T.run_scene(mk, "win_leave")
	var r2: Mod625Run = h2["run"]
	var s2: Dictionary = h2["res"]["summary"]
	t.eq(s2["closes"], ["left"], "打赢后直接走：left")
	t.eq(int(s2["closed"]), 2, "走：两次记进总账")
	t.check(bool(s2["visited"]), "走：点用过")
	t.check(_all(s2["places"]["drops"], "ground"), "走：掉落在地上")
	_no_double(t, r2, "win_leave")
	r2.close()


static func frame_next_search(t: TestCase, root: Window) -> void:
	t.begin("种子 3 点 18：打赢后再搜翻到东西 —— 本次搜索收获、战斗掉落、下一搜新物品三类编号分开、都落地")
	var mk := T.make_game(root)
	var h: Dictionary = T.run_scene(mk, "win_next")
	var r: Mod625Run = h["run"]
	var rr: Dictionary = h["res"]
	var sm: Dictionary = rr["summary"]
	t.eq(int(rr["met_at"]), 2, "第二次搜遇敌")
	t.eq(int(sm["won"]), 1, "打赢")
	var a: Array = sm["finds"]
	var b: Array = sm["drops"]
	var c: Array = sm["nexts"]
	t.check(not a.is_empty() and not b.is_empty() and not c.is_empty(), "三类都有：%s / %s / %s" % [a, b, c])
	var mixed := false
	for u in a:
		mixed = mixed or b.has(u) or c.has(u)
	for u in b:
		mixed = mixed or c.has(u)
	t.check(not mixed, "三类编号不重")
	t.eq(int(sm["opened"]), 1, "一个会话（下一搜不开新会话）")
	var again := _row(r, "再搜")
	t.eq(again["after"]["haul"], c, "下一搜的新物品在收获箱里")
	var close := _row(r, "关搜索屏")
	t.eq(String(close["after"]["event"]), "search_done", "第三次搜完 = 搜满，回「搜完了」")
	t.eq(close["delta"]["new_ground"], c, "关屏：亮过的落地")
	t.eq(sm["closes"], ["exhausted"], "走：exhausted")
	t.check(_all(sm["places"]["finds"], "ground") and _all(sm["places"]["drops"], "ground") and _all(sm["places"]["nexts"], "ground"), "三类都在地上 %s" % sm["places"])
	_no_double(t, r, "win_next")
	r.close()
	t.eq(T.replay(mk, "win_next"), "", "两轮隔离重放一致")


static func frame_flee(t: TestCase, root: Window) -> void:
	t.begin("逃跑：自由模式规则失败不扣体力、不背 buff，没逃掉照样进战前屏，打赢同样回「再搜 / 走」；逃掉 = slipped、点用过")
	var mk := T.make_game(root)
	var h: Dictionary = T.run_scene(mk, "flee_fail_win")
	var r: Mod625Run = h["run"]
	var sm: Dictionary = h["res"]["summary"]
	var flee := _row(r, "逃跑")
	t.check(bool(flee["after"]["battle"]), "没逃掉：选完就挂了待战")
	t.eq(int(flee["delta"]["vit"]), 0, "没逃掉：体力不动（fail_vitality 0）")
	t.check((flee["delta"]["buffs_in"] as Array).is_empty(), "没逃掉：没有 buff（fail_buff 空）")
	t.eq(int(flee["after"]["ransom"]), -1, "没有天平")
	t.eq(String(flee["after"]["screen"]), "event", "先停在逃跑结果页")
	t.eq(flee["after"]["buttons"], ["继续"], "结果页只有「继续」")
	t.eq(String(_row(r, "结果页「继续」")["after"]["screen"]), "prebattle", "继续 → 战前屏")
	var win := _row(r, "开战")
	t.check(bool(win["heard"][0]["won"]) and bool(win["delta"]["session_same"]), "开战打赢、同一个会话")
	t.eq(String(win["after"]["event"]), "search_again", "打赢回「再搜 / 走」")
	t.eq(sm["closes"], ["left"], "走：left")
	t.check(_all(sm["places"]["drops"], "ground"), "掉落在地上")
	_no_double(t, r, "flee_fail_win")
	r.close()
	var h2: Dictionary = T.run_scene(mk, "flee_ok")
	var r2: Mod625Run = h2["run"]
	var s2: Dictionary = h2["res"]["summary"]
	var ok := _row(r2, "逃跑")
	t.check(_sigs(ok).has("search_closed") and String(ok["heard"][1]["reason"]) == "slipped", "逃掉：选完当场 slipped %s" % str(_sigs(ok)))
	t.eq(int(ok["delta"]["closed"]), 2, "逃掉：两次搜索记进总账")
	t.check(bool(ok["after"]["visited"]), "逃掉：点用过")
	t.eq(int(s2["pending"]) + int(s2["finished"]), 0, "逃掉：没有待战、没有开战")
	t.eq(String(_row(r2, "结果页「继续」")["after"]["screen"]), "map", "逃掉：继续 → 地图")
	t.check(_all(s2["places"]["finds"], "ground"), "逃掉：本次搜索收获在地上")
	_no_double(t, r2, "flee_ok")
	r2.close()


static func frame_built(t: TestCase, root: Window) -> void:
	t.begin("布置：搜索上限摆到遇敌那一次 → 打赢回「搜完了」；逃跑失败扣 3、背「虚弱」→ 先挂天平、不求饶才扣；体力正好扣光 → 战败")
	var mk := T.make_game(root)
	var h: Dictionary = T.run_scene(mk, "exhausted_win")
	var r: Mod625Run = h["run"]
	var win := _row(r, "开战")
	t.check(bool(win["heard"][0]["won"]), "搜满那一场打赢")
	t.eq(String(win["after"]["event"]), "search_done", "回「搜完了」")
	t.check(bool(win["after"]["active"]) and bool(win["after"]["exhausted"]), "会话开着但搜满")
	t.eq(h["res"]["summary"]["closes"], ["exhausted"], "走：exhausted")
	_no_double(t, r, "exhausted_win")
	r.close()
	var h2: Dictionary = T.run_scene(mk, "flee_cost_win")
	var r2: Mod625Run = h2["run"]
	var flee := _row(r2, "逃跑")
	t.eq(int(flee["delta"]["vit"]), 0, "选逃跑那一下：体力先不扣（挂天平）")
	t.check(int(flee["after"]["ransom"]) > 0, "天平开价 %d" % int(flee["after"]["ransom"]))
	t.eq(flee["delta"]["buffs_in"], ["weakened:5"], "「虚弱」选完当场背上")
	t.eq(String(_row(r2, "结果页「继续」")["after"]["screen"]), "ransom", "继续 → 天平（排在战前屏前）")
	var refuse := _row(r2, "天平「不求饶」")
	t.eq(int(refuse["delta"]["vit"]), -3, "不求饶：扣 3")
	t.eq(String(refuse["after"]["screen"]), "prebattle", "不求饶 → 战前屏")
	var win2 := _row(r2, "开战")
	t.check(bool(win2["heard"][0]["won"]), "开战打赢")
	t.eq(int(win2["delta"]["vit"]), 0, "打赢那一下体力不再动")
	t.eq(h2["res"]["summary"]["closes"], ["left"], "走：left")
	_no_double(t, r2, "flee_cost_win")
	r2.close()
	var h3: Dictionary = T.run_scene(mk, "flee_drain")
	var r3: Mod625Run = h3["run"]
	var drain := _row(r3, "天平「不求饶」")
	t.eq(int(drain["after"]["vit"]), 0, "体力扣光")
	t.check(bool(drain["after"]["over"]) and _sigs(drain).has("defeated"), "整局结束（vitality_depleted）")
	t.eq(String(drain["after"]["screen"]), "result", "停在结算屏")
	t.check(bool(drain["after"]["battle"]), "观察：局结束后待战没清（pending_battle 还在）")
	var ff := _row(r3, "流程入口 start_battle（不是真实按钮）")
	t.check(str(ff["ret"]) == "true" and _sigs(ff).has("battle_finished"), "观察：局结束后流程入口 start_battle 仍真打了一场 %s" % str(_sigs(ff)))
	r3.close()
