## MOD-614：搜索遭遇的交谈收尾。真实游戏屏，自由模式种子 9 起点 1：点 6 第二次搜自然遇火狼（野兽），点 14 第一次搜自然遇人。
## 同一起点分别交谈 / 开战 / 逃跑 / 重复提交 / 一亮就关屏后交谈 / 不遇敌一亮就关直接走 / 交谈后重进同点与下一次搜索 / 战前屏读档后交谈；
## 点 14 遇人对照与构造野兽单列。截图与真实帧见工具。
extends RefCounted

const T := preload("res://tools/mod_614_search_talk_settlement.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 search.talk_trace：缺省开；关了 / 非布尔只停明细；未知键原样留；存读一致")
	t.eq(Mod614Config.from({}).why(), "", "缺省开")
	t.eq(Mod614Config.from({"search.talk_trace": false}).why(), "off", "关")
	t.eq(Mod614Config.from({"search.talk_trace": 1}).why(), "invalid", "非布尔只停本项")
	var c := Mod614Config.from({"search.talk_trace": true, "x.y": "z"})
	t.eq(String(c.unknown["x.y"]), "z", "未知键留着")
	t.eq(Mod614Run.restore(Mod614Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod614Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod614Run.look(Mod614Config.from({"search.talk_trace": "on"}), null, 0)["why"]), "invalid", "坏值 look 只回原因、不读局面")
	t.eq(String(Mod614Run.look(Mod614Config.from({"search.talk_trace": false}), null, 0)["why"]), "off", "关了 look 只回原因")
	t.eq(Mod614Track.delta({"done": 1, "closed": 0, "total": 1, "session_id": 5, "ground": [1], "bag": [], "haul": [2, 3], "gift_n": 0, "talk_last": "", "visited": false},
		{"done": 0, "closed": 2, "total": 2, "session_id": 0, "ground": [1, 2, 9], "bag": [], "haul": [], "gift_n": 1, "talk_last": "antler", "visited": true})["new_ground"], [2, 9], "读数差：新落地")


static func _row(r: Mod614Run, how: String, nth: int = 0) -> Dictionary:
	var k := 0
	for row in r.book:
		if String(row["how"]) == how:
			if k == nth:
				return row
			k += 1
	return {}


static func _all(m: Dictionary, want: String) -> bool:
	if m.is_empty():
		return false
	for k in m:
		if String(m[k]) != want:
			return false
	return true


static func frame_same_start(t: TestCase, root: Window) -> void:
	t.begin("自然遇野兽同一起点：交谈 / 开战 / 逃跑 / 重复提交的挂起、跳过、结束原因、总账、访问、gift_n 与地上实例")
	var mk := T.make_game(root)
	var res := {}
	for scene in ["talk", "fight", "flee", "double"]:
		var h: Dictionary = T.run_scene(mk, scene)
		res[scene] = h
		var rr: Dictionary = h["res"]
		t.eq(String(rr.get("enemy", "")), "flame_wolf", "%s：点 6 自然遇火狼" % scene)
		t.eq(int(rr.get("met_at", -1)), 2, "%s：第二次搜遇的" % scene)
		var sm: Dictionary = rr["summary"]
		t.check(bool(sm["visited"]), "%s：点用过" % scene)
		t.eq(int(sm["closed"]), 2, "%s：两次搜索记进总账" % scene)
		t.check(not bool(sm["session_left"]), "%s：会话收了" % scene)
		t.check(_all(sm["places"]["finds"], "ground"), "%s：第一次搜的原收获（亮过）落在地上 %s" % [scene, sm["places"]["finds"]])
	var talk: Dictionary = res["talk"]["res"]
	var st: Dictionary = talk["summary"]
	t.check(bool(talk["button"]), "交谈：战前屏有「交谈」")
	t.eq([int(st["pending"]), int(st["finished"]), int(st["skipped"]), int(st["gifted"])], [1, 0, 1, 1], "交谈：挂起 1、不打、跳过 1、赠 1")
	t.eq(st["closes"], ["slipped"], "交谈：会话按 slipped 收")
	t.eq(int(st["gift_n"]), 1, "交谈：gift_n +1")
	t.check(_all(st["places"]["gifts"], "ground"), "交谈：赠物在地上")
	var r: Mod614Run = res["talk"]["run"]
	t.check(not r.finds.any(func(u: int) -> bool: return r.gifts.has(u)), "交谈：赠物编号不在搜索原收获里")
	var trow := _row(r, "press_talk")
	t.eq(String(trow["screen_after"]), "map", "交谈：回地图")
	t.eq((trow["after"]["haul"] as Array).size(), 0, "交谈：收获箱无待取")
	var sig: Array = trow["heard"].map(func(s: Dictionary) -> String: return String(s["sig"]))
	t.eq(sig, ["search_closed", "battle_skipped", "gifted"], "交谈：先收会话、再跳过信号、最后赠物")
	var fs: Dictionary = res["fight"]["res"]["summary"]
	t.eq([int(fs["finished"]), int(fs["skipped"]), int(fs["gifted"]), int(fs["gift_n"])], [1, 0, 0, 0], "开战：真打一场、不跳过、不赠、gift_n 不动")
	t.eq((fs["closes"] as Array).size(), 1, "开战：会话只收一次（%s）" % [fs["closes"]])
	var es: Dictionary = res["flee"]["res"]["summary"]
	t.eq([int(es["pending"]), int(es["finished"]), int(es["skipped"]), int(es["gift_n"])], [0, 0, 0, 0], "逃跑：不进战前屏、不打、不发跳过、不赠")
	t.eq(es["closes"], ["slipped"], "逃跑逃掉：会话按 slipped 收，与交谈同一结束原因")
	var dd: Dictionary = res["double"]["res"]["summary"]
	t.eq([int(dd["skipped"]), int(dd["gifted"]), int(dd["gift_n"])], [1, 1, 1], "重复提交：只跳过一次、只赠一件、gift_n 只 +1")
	var rd: Mod614Run = res["double"]["run"]
	t.check(str(_row(rd, "press_talk", 1)["ret"]) != "pressed" or int(_row(rd, "press_talk", 1)["delta"]["gift_n"]) == 0, "重复提交：旧按钮再按不再赠")
	t.eq(_row(rd, "flow_smite")["ret"], false, "重复提交：流程入口 smite(talk) 返回假")
	for h: Dictionary in res.values():
		(h["run"] as Mod614Run).close()


static func frame_reveal_and_after(t: TestCase, root: Window) -> void:
	t.begin("一亮就关：没亮的原收获不落地（交谈 / 不遇敌直接走同样）；交谈后重进同点不再开、下一次搜索旧输入不发奖；战前屏读档后交谈")
	var mk := T.make_game(root)
	var fa: Dictionary = T.run_scene(mk, "fast")
	var fs: Dictionary = fa["res"]["summary"]
	var rf: Mod614Run = fa["run"]
	t.check(not (_row(rf, "choose_fight")["before"]["unseen"] as Array).is_empty(), "一亮就关：遇敌时收获箱里有没亮过的待取")
	t.check(_all(fs["places"]["finds"], "gone"), "一亮就关后交谈：没亮的原收获随会话收掉，不在地上 / 包里 %s" % [fs["places"]["finds"]])
	t.check(_all(fs["places"]["gifts"], "ground"), "一亮就关后交谈：赠物照样落地")
	rf.close()
	var fl: Dictionary = T.run_scene(mk, "fast_leave")
	var ls: Dictionary = fl["res"]["summary"]
	t.eq(ls["closes"], ["left"], "不遇敌直接走：left")
	t.check(_all(ls["places"]["finds"], "gone"), "不遇敌直接走：没亮的原收获同样不落地（宿主 159 规则，不是交谈特有）")
	(fl["run"] as Mod614Run).close()
	var rv: Dictionary = T.run_scene(mk, "revisit")
	var rres: Dictionary = rv["res"]
	var r: Mod614Run = rv["run"]
	t.eq(String(rres["back"]["screen"]), "map", "重进同点：停在地图")
	t.eq(String(rres["back"]["event"]), "", "重进同点：不再挂搜索事件")
	t.check(bool(rres.get("next_session", false)), "下一个搜索点开出新会话")
	t.eq(_row(r, "flow_smite")["ret"], false, "下一次搜索时旧交谈入口返回假")
	t.eq(int(_row(r, "flow_smite")["delta"]["gift_n"]), 0, "旧交谈入口不赠")
	var old := _row(r, "old_session_search")
	t.eq(String(old["ret"]), "inactive_empty", "旧会话再搜：关着、什么都不给")
	t.check(bool(old["delta"]["session_same"]) and int(old["delta"]["done"]) == 0, "旧会话再搜：当前会话不换、搜索次数不动")
	t.eq((old["delta"]["haul_in"] as Array).size(), 0, "旧会话再搜：新会话收获箱不多东西")
	var rs: Dictionary = rres["summary"]
	t.eq(int(rs["gift_n"]), 1, "整场只赠一次")
	t.eq(int(rs["total"]), int(rs["closed"]) + 1, "总账：旧会话 2 次已收 + 新会话 1 次")
	t.check((rs["places"]["finds"] as Dictionary).values().any(func(w: String) -> bool: return w.begins_with("node:6")), "离开后原收获留在点 6 的地上")
	r.close()
	var rl: Dictionary = T.run_scene(mk, "reload")
	var lr: Dictionary = rl["res"]
	t.eq(String(lr["after_reload"]["screen"]), "prebattle", "读档继续：停回战前屏")
	t.check(bool(lr["after_reload"]["button"]), "读档继续：交谈按钮还在")
	t.check(not bool(lr["after_reload"]["session"]), "读档继续：搜索会话不在（不进存档）")
	var lsm: Dictionary = lr["summary"]
	t.eq([int(lsm["skipped"]), int(lsm["gifted"]), int(lsm["gift_n"])], [1, 1, 1], "读档后交谈：跳过 1、赠 1")
	t.eq((lsm["closes"] as Array).size(), 0, "读档后交谈：没有会话可收，不发 search_closed")
	t.eq(int(lsm["closed"]), 0, "读档后交谈：这一点搜过的 2 次没记进总账（与不读档的 2 不同）")
	t.check(bool(lsm["visited"]), "读档后交谈：点照样用过")
	(rl["run"] as Mod614Run).close()


static func frame_human_and_built(t: TestCase, root: Window) -> void:
	t.begin("点 14：自然遇人没有「交谈」；构造野兽（内容写死遭遇）有，收尾与自然野兽同一条路")
	var mk := T.make_game(root)
	var hu: Dictionary = T.run_scene(mk, "human")
	var hr: Dictionary = hu["res"]
	t.eq(String(hr["enemy"]), "smuggler", "点 14 第一次搜自然遇 smuggler")
	t.check(not bool(hr["button"]), "遇人：战前屏没有「交谈」")
	t.eq([int(hr["summary"]["skipped"]), int(hr["summary"]["gifted"])], [0, 0], "遇人：不跳过、不赠")
	(hu["run"] as Mod614Run).close()
	var bu: Dictionary = T.run_scene(mk, "built")
	var br: Dictionary = bu["res"]
	t.check(String(br["planted"]) != "", "构造：造出野兽 %s" % br["planted"])
	t.eq(String(br["enemy"]), String(br["planted"]), "构造：遇的就是写死的那只")
	t.eq(int(br["met_at"]), 1, "构造：遇敌时机仍是这个点的第一次搜")
	t.check(bool(br["button"]), "构造：有「交谈」")
	var bs: Dictionary = br["summary"]
	t.eq([int(bs["skipped"]), int(bs["gifted"]), int(bs["gift_n"])], [1, 1, 1], "构造：跳过 1、赠 1")
	t.eq(bs["closes"], ["slipped"], "构造：slipped")
	t.check(bool(bs["visited"]), "构造：点用过")
	t.check((bu["run"] as Mod614Run).notes.any(func(n: String) -> bool: return n.begins_with("构造")), "构造在记录里单列")
	(bu["run"] as Mod614Run).close()
