## MOD-636：体力耗尽结算后残留的待战与迟到的开战请求。真实游戏屏：自由模式种子 9、点 6 搜到遇敌，逃跑（成功率摆成 0）→ 继续 → 天平「不求饶」。
## 原样：不求饶扣光体力 → 局结束（defeated），可宿主的 pending_battle 留着；之后流程入口 start_battle / 秒杀入口照样开打、掉落、关会话、进账。
## 这些都是方法调用（玩家屏上按不到）：结算屏上没有开战按钮，旧战前屏已释放。副本（Mod636Gate）对已结束的局一律拒绝，正常没耗尽时照常放行。
extends RefCounted

const T := preload("res://tools/mod_636_terminal_pending_battle.gd")


static func test_config(t: TestCase) -> void:
	t.begin("开关 battle.terminal_refuse：缺省开；关了 / 非布尔只停副本；未知键原样留；存读一致")
	t.eq(Mod636Config.from({}).why(), "", "缺省开")
	t.eq(Mod636Config.from({Mod636Config.KEY: false}).why(), "off", "关")
	t.eq(Mod636Config.from({Mod636Config.KEY: "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod636Config.from({Mod636Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod636Config.from(c.to_dict()).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod636Config.from(null).why(), "", "没存过 = 缺省")


static func test_verdict(t: TestCase) -> void:
	t.begin("闸门纯判断：没局 / 局已结束 / 没有待战 / 放行")
	t.eq(Mod636Gate.verdict(null), Mod636Gate.WHY_NO_RUN, "没局")
	var g := Mod636Gate.new()
	var n := [0]
	var r := g.ask(null, "direct", func() -> Variant:
		n[0] += 1
		return true)
	t.check(not bool(r["ok"]) and String(r["why"]) == Mod636Gate.WHY_NO_RUN and n[0] == 0, "没局：拒绝、不调宿主")
	t.eq(g.asks.size(), 1, "记了一笔")
	t.eq(String(g.asks[0]["via"]), "direct", "记下来源")


static func _scene(t: TestCase, mk: Callable, scene: String, copy: bool) -> Dictionary:
	var res := T.run_scene(mk, scene, copy)
	var j := T.judge(res)
	j["res"] = res
	var r: Mod636Run = res["run"]
	t.check(r.run != null and bool(res.get("met", false)), "%s·%s：真实走到点并搜到遇敌" % [scene, "副本" if copy else "原样"])
	return j


static func _done(j: Dictionary) -> void:
	(j["res"]["run"] as Mod636Run).close()


static func _asks(j: Dictionary) -> Array:
	return j["asks"]


static func frame_normal(t: TestCase, root: Window) -> void:
	t.begin("正常没耗尽：默认规则体力 3 / 4、构造扣 3 体力 4 —— 原样与副本都照常开战，副本放行")
	var mk := T.make_game(root)
	for sc in ["default_3", "default_4", "cost_4"]:
		for copy in [false, true]:
			var j := _scene(t, mk, sc, copy)
			var r: Mod636Run = j["res"]["run"]
			var tag := "%s·%s" % [sc, "副本" if copy else "原样"]
			t.eq(int(j["over_at"]), -1, tag + "：局没结束")
			var fought := false
			for row: Dictionary in r.book:
				if String(row["stage"]) == "战前屏「开战」":
					fought = Mod636Run.count(row["heard"], "battle_finished") == 1
			t.check(fought, tag + "：战前屏「开战」真的打了一场")
			if copy:
				var a := _asks(j)
				t.check(not a.is_empty() and bool(a[0]["ok"]) and String(a[0]["via"]) == "button", tag + "：副本放行屏上按钮")
			t.eq(int(j["settled"]), 0, tag + "：没结算")
			_done(j)
	sc_cost_vit(t, mk)


## 构造扣 3：体力 4 剩 1、体力 3 扣光（体力 3 与 4 对照）
static func sc_cost_vit(t: TestCase, mk: Callable) -> void:
	var j := _scene(t, mk, "cost_4", false)
	var r: Mod636Run = j["res"]["run"]
	var left := -1
	for row: Dictionary in r.book:
		if String(row["stage"]) == "天平「不求饶」":
			left = int(row["after"]["vit"])
	t.eq(left, 1, "体力 4 不求饶后剩 1（失败扣 3）")
	_done(j)
	var k := _scene(t, mk, "next_frame", false)
	var rk: Mod636Run = k["res"]["run"]
	t.eq(int(rk.book[int(k["over_at"])]["after"]["vit"]), 0, "体力 3 不求饶后扣光")
	_done(k)


static func frame_late(t: TestCase, root: Window) -> void:
	t.begin("扣光结算后：原样迟到的 start_battle / 秒杀照样开打、掉落、关会话；副本一律拒绝，待战原样留、不发奖、只结算一次")
	var mk := T.make_game(root)
	for sc in ["same_frame", "next_frame", "repeat", "smite"]:
		var o := _scene(t, mk, sc, false)
		t.check(int(o["over_at"]) >= 0 and String(o["phase"]) == "defeated", sc + " 原样：不求饶那一下局结束（defeated）")
		t.eq(int(o["fought_after"]), 1, sc + " 原样：结束后又打了一场")
		t.eq(int(o["loot_after"]), 1, sc + " 原样：结束后又出了战利品")
		t.eq(int(o["closes_after"]), 1, sc + " 原样：结束后搜索会话又关了一次")
		t.check(not bool(o["pending_left"]), sc + " 原样：残留的待战被这次请求吃掉")
		t.eq(int(o["settled"]), 1, sc + " 原样：结算只记一次（迟到的这场不再结算）")
		if sc != "same_frame":
			t.eq(int(o["funds_after"]), 10, sc + " 原样：结束后进账 10")
		_done(o)
		var c := _scene(t, mk, sc, true)
		t.eq(int(c["fought_after"]) + int(c["loot_after"]) + int(c["closes_after"]) + int(c["funds_after"]), 0, sc + " 副本：结束后不开战、不掉落、不关会话、不进账")
		t.check(bool(c["pending_left"]), sc + " 副本：待战没被碰")
		t.eq(int(c["settled"]), 1, sc + " 副本：结算一次")
		var a := _asks(c)
		t.eq(a.size(), 2 if sc == "repeat" else 1, sc + " 副本：每次请求都记一笔")
		t.check(a.all(func(x: Dictionary) -> bool: return not bool(x["ok"]) and String(x["why"]) == Mod636Gate.WHY_OVER), sc + " 副本：全部以「局已结束」拒绝")
		_done(c)


static func frame_reach(t: TestCase, root: Window) -> void:
	t.begin("玩家按得到的：结算屏没有开战按钮；旧战前屏 / 旧「逃跑」按钮已释放；偷袭入口宿主自己拒；开局屏与新局")
	var mk := T.make_game(root)
	var o := _scene(t, mk, "result_buttons", false)
	var btns: Array = o["res"]["result_buttons"]
	t.check(not btns.has("开战") and not btns.has("开战（灰）"), "结算屏上没有开战按钮（%s）" % ", ".join(btns))
	var r: Mod636Run = o["res"]["run"]
	t.eq(String(r.book[-1]["ret"]), "no_button", "旧「逃跑」按钮已释放，按不到")
	t.eq(int(o["fought_after"]), 0, "没打")
	_done(o)
	var am := _scene(t, mk, "ambush", false)
	t.eq(int(am["fought_after"]), 0, "原样偷袭入口：局结束后宿主自己不打")
	t.check(bool(am["pending_left"]), "原样偷袭入口：待战留着")
	_done(am)
	var ac := _scene(t, mk, "ambush", true)
	t.check(not _asks(ac).is_empty() and String(_asks(ac)[0]["why"]) == Mod636Gate.WHY_OVER, "副本偷袭：以「局已结束」拒绝")
	_done(ac)
	var nr := _scene(t, mk, "new_run", false)
	var res: Dictionary = nr["res"]
	t.check(not bool(res["new_same"]), "新局是另一局")
	t.check(not bool(res["new_pending"]), "新局没有继承旧局的待战")
	t.eq(String(res["new_verdict"]), Mod636Gate.WHY_NO_BATTLE, "新局：闸门只说没有待战，不是终局拒绝")
	var nrr: Mod636Run = res["run"]
	t.check(str(nrr.book[-1]["ret"]) == "false", "新局调 start_battle：宿主返回 false（没东西可打）")
	_done(nr)
