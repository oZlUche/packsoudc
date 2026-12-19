## MOD-612：商店头一回提示从店里到地图的来源、挂载、排队与消退。真实游戏屏（导演 + 全局告示层），店里用真实引擎输入。
## 两条自然路线（种子 1 进攻出装 / 种子 12 默认出装）× 从未进店、Esc 走、点 × 走、成交、放上秤再走、开包、干等、开暂停、存档退出再继续。
## 等待段在测试里快进（直接喂告示层 step）；真实时间与截图见工具。
extends RefCounted

const T := preload("res://tools/mod_612_shop_notice_lifetime.gd")
const H := Mod612Run.HINT


static func test_config(t: TestCase) -> void:
	t.begin("开关 ui.shop_notice_trace：缺省开；关了 / 非布尔只停明细；未知键原样留；快照与交叠的边界")
	t.eq(Mod612Config.from({}).why(), "", "缺省开")
	t.eq(Mod612Config.from({"ui.shop_notice_trace": false}).why(), "off", "关")
	t.eq(Mod612Config.from({"ui.shop_notice_trace": "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod612Config.from({"ui.shop_notice_trace": true, "a.b": 2})
	t.eq(int(c.unknown["a.b"]), 2, "未知键留着")
	t.eq(Mod612Run.restore(Mod612Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(String(Mod612Run.look(Mod612Config.from({"ui.shop_notice_trace": 0}), null)["why"]), "invalid", "坏值 look 只回原因")
	t.check(not bool(Mod612Notice.snap(null)["ok"]), "没有告示层：快照标不可用")
	t.eq(Mod612Notice.key_of(UiText.t(H)), H, "提示原文反查到键")
	t.eq(Mod612Notice.key_of("不是任何一句"), "", "对不上空串")
	t.eq(Mod612Notice.overlap(Rect2(0, 0, 10, 10), Rect2(5, 5, 10, 10)), 25.0, "交叠面积")
	t.eq(Mod612Notice.overlap(Rect2(), Rect2(0, 0, 10, 10)), 0.0, "空矩形不交叠")
	t.check(Mod612Notice.SENDERS.has(H), "发出方表有这一句")


static func _rows(r: Mod612Run) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in r.rows:
		if row.has("hint"):
			out.append(row)
	return out


static func _row(r: Mod612Run, label: String) -> Dictionary:
	for row in _rows(r):
		if String(row["label"]) == label:
			return row
	return {}


static func _entered(t: TestCase, r: Mod612Run, res: Dictionary, tag: String) -> bool:
	t.check(bool(res.get("enter", {}).get("ok", false)), "%s：真实走进店" % tag)
	var s := _row(r, "进店")
	if s.is_empty():
		return false
	t.check(bool(s["hint"]) and bool(s["seen"]), "%s：头一回进店推了提示、记号记上" % tag)
	t.check(String(s["layer"]).ends_with("/NoticeLayer") and not String(s["layer"]).contains("Shop"), "%s：挂在导演的全局告示层，不在店屏上（%s）" % [tag, s["layer"]])
	t.check(bool(s["hint_up"]), "%s：店屏标记提示挂着" % tag)
	t.check(float(s["hint_left"]) > 55.0, "%s：停 60 秒那一档（还剩 %.1f）" % [tag, float(s["hint_left"])])
	return true


static func frame_routes(t: TestCase, root: Window) -> void:
	t.begin("两条自然路线：从未进店不推；Esc / 开包后 Esc 离店，提示跟到地图、卷顶不让开日晷、压住倒计时，快进到 60 秒才收；鼠标点 × / 双击货 当场收")
	var mk := T.make_game(root)
	for route: Dictionary in T.ROUTES:
		var tag := String(route["name"])
		var nv: Dictionary = T.run_scene(mk, route, "never")
		var rn: Mod612Run = nv["run"]
		t.eq(int(nv["res"]["summary"]["pushes"]), 0, "%s · 从未进店：没推过" % tag)
		t.check(bool(nv["res"].get("level", {}).get("ok", false)), "%s · 从未进店：普通升级照弹" % tag)
		t.check(not bool(_rows(rn)[-1]["seen"]), "%s · 从未进店：记号没记" % tag)
		rn.close()
		for scene in ["esc", "bag"]:
			var h: Dictionary = T.run_scene(mk, route, scene)
			var r: Mod612Run = h["run"]
			var res: Dictionary = h["res"]
			var st := "%s · %s" % [tag, scene]
			if _entered(t, r, res, st):
				var off := _row(r, "Esc 离店")
				t.eq(String(off["screen"]), "map", "%s：Esc 离店回到地图" % st)
				t.check(bool(off["hint"]) and not bool(off["hint_up"]), "%s：店屏走了、提示还挂在地图上" % st)
				t.eq(String(off["input"]["kind"]), "key", "%s：离店是键盘（店里没有鼠标按下）" % st)
				var back := _row(r, "回到地图")
				t.check(not back.is_empty() and is_equal_approx(float(back["top"]), 78.0), "%s：卷顶还在店屏那一档 78，没让到日晷下（%.0f）" % [st, float(back.get("top", -1.0))])
				t.check(float(back.get("cover", {}).get("countdown", 0.0)) > 0.0, "%s：压住倒计时（%.0f 像素²）" % [st, float(back.get("cover", {}).get("countdown", 0.0))])
				t.eq(float(back.get("cover", {}).get("level", -1.0)), 0.0, "%s：不压等级格" % st)
				var w: Dictionary = res.get("waited", {})
				t.check(float(w.get("gone_at", -1.0)) > 0.0, "%s：快进里收了" % st)
				t.eq(int(res["summary"]["pushes"]), 1, "%s：只推过一次" % st)
				if scene == "esc":
					t.check(bool(res.get("level", {}).get("ok", false)), "%s：地图上普通升级弹出" % st)
					t.check(bool(_row(r, "普通升级弹出（选牌窗开着）")["hint"]), "%s：选牌窗开着时提示还挂着" % st)
			r.close()
		for scene in ["close", "deal", "cancel"]:
			var h: Dictionary = T.run_scene(mk, route, scene)
			var r: Mod612Run = h["run"]
			var res: Dictionary = h["res"]
			var st := "%s · %s" % [tag, scene]
			if _entered(t, r, res, st):
				var first := {}
				for row in _rows(r):
					if row.has("input"):
						first = row
						break
				t.eq(String(first.get("input", {}).get("kind", "")), "click" if scene == "close" else "double", "%s：第一下是鼠标" % st)
				t.check(not bool(first.get("hint", true)), "%s：鼠标按下当场收" % st)
				t.check(bool(first.get("input", {}).get("hint_before", false)), "%s：按下前还挂着" % st)
				t.eq(int(res["summary"]["pushes"]), 1, "%s：只推过一次" % st)
				t.check(not bool(res["summary"]["on_map"]), "%s：没跟到地图" % st)
				if scene != "close":
					t.check(not (res.get("good", {}) as Dictionary).is_empty(), "%s：点到了货" % st)
			r.close()


static func frame_wait_pause_reload(t: TestCase, root: Window) -> void:
	t.begin("店里干等 60 秒在店里收；地图上开暂停清掉；存档退出再继续不重发")
	var mk := T.make_game(root)
	for route: Dictionary in T.ROUTES:
		var tag := String(route["name"])
		var hw: Dictionary = T.run_scene(mk, route, "wait")
		var rw: Mod612Run = hw["run"]
		if _entered(t, rw, hw["res"], tag + " · wait"):
			var w: Dictionary = hw["res"]["waited"]
			t.check(float(w["gone_at"]) > 55.0 and float(w["gone_at"]) <= 61.0, "%s · wait：快进 %.0f 秒收（约 60 秒）" % [tag, float(w["gone_at"])])
			t.check(not bool(hw["res"]["summary"]["on_map"]), "%s · wait：没跟到地图" % tag)
		rw.close()
		var hp: Dictionary = T.run_scene(mk, route, "pause")
		var rp: Mod612Run = hp["run"]
		if _entered(t, rp, hp["res"], tag + " · pause"):
			t.check(not bool(_rows(rp)[-1]["hint"]), "%s · pause：开过暂停后没了" % tag)
			var cleared := ""
			for row in _rows(rp):
				if row.has("input") and bool(row["input"]["hint_before"]) and not bool(row["hint"]):
					cleared = String(row["label"])
			t.check(cleared.contains("暂停"), "%s · pause：收在暂停那一下（%s）" % [tag, cleared])
		rp.close()
		var hr: Dictionary = T.run_scene(mk, route, "reload")
		var rr: Mod612Run = hr["run"]
		var res: Dictionary = hr["res"]
		t.check(bool(res.get("meta_file_before", false)), "%s · reload：退出前局外存档已记上" % tag)
		t.check(bool(res.get("seen_after_restart", false)) and bool(res.get("continued", false)), "%s · reload：重启读盘记着、继续成功" % tag)
		var again := _row(rr, "重启后（新的游戏屏读盘、继续）回到这家店")
		t.eq(String(again.get("screen", "")), "shop", "%s · reload：重启后回到店里" % tag)
		t.check(not bool(again.get("hint", true)) and not bool(again.get("hint_up", true)), "%s · reload：不重发" % tag)
		var same := _row(rr, "同一局回到这家店（不重启）")
		t.check(not bool(same.get("hint_up", true)), "%s · reload：同一局回店不重推（挂着的是头一回那卷）" % tag)
		t.eq(int(res["summary"]["pushes"]), 1, "%s · reload：整场只推过一次" % tag)
		rr.close()
