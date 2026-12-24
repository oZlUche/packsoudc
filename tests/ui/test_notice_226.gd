## 226 批一、NOTICE-01：告示层 —— 卷轴（[NoticeScroll]，作者 17:25「告示签做成横向打开的卷轴」）和回话的小纸签
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func frame_scroll_geometry(t: TestCase, root: Window) -> void:
	t.begin("226 批一 · 告示卷轴：纸宽 = 字宽 + 52、整卷宽 + 28、高 54；字在卷上居中；开卷从零展到全宽、轴贴着纸边；收卷完了回调")
	var s := NoticeScroll.make("那里走不过去")
	root.add_child(s)
	var tw := UiPalette.cjk_font().get_string_size("那里走不过去", HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(NoticeScroll.FONT_SIZE)).x
	t.eq(s.paper_rect().size.x, ceilf(tw) + 2.0 * NoticeScroll.PAD, "纸宽 = 字宽 + 2 × 26")
	t.eq(s.custom_minimum_size, Vector2(s.paper_rect().size.x + 28.0, 54.0), "整卷宽 = 纸宽 + 28、高 54")
	t.eq(s.paper_rect().position.y, 10.0, "纸在轴里垂直居中（上沿 10）")
	t.check(s.label().get_parent().clip_contents, "字用纸的矩形裁切")
	t.eq(s.label().label_settings.font_color, NoticeScroll.INK, "墨字（纸是浅色）")
	var center := s.label().get_global_rect().get_center().x
	s.amount = 0.3
	t.check(is_equal_approx(s.label().get_global_rect().get_center().x, center), "展到一半：字仍在原处（不跟着纸挪）")
	t.check(is_equal_approx(s.roller_x().x, s.paper_rect().position.x - NoticeScroll.ROLLER_OUT), "左轴贴着纸边外 4")
	t.check(s.paper_rect().size.x < ceilf(tw), "展到一半：纸还没全开")
	s.open(false)
	t.eq(s.amount, 1.0, "动效关着：直接全开")
	var tw_open := s.open(true)
	t.check(tw_open != null and s.amount == 0.0, "动效开着：从合着开始展")
	tw_open.kill()
	var done := [false]
	s.close(false, func(): done[0] = true)
	t.check(done[0] and s.amount == 0.0 and s.modulate.a == 0.0, "收卷：合上、淡掉、回调")
	var u := NoticeScroll.make("倒计时只剩 3 步", true)
	t.check(u.urgent, "要紧的一卷")
	u.free()
	var small := NoticeScroll.make("那里走不过去", false, true)
	t.check(small.size.y < s.size.y and small.size.x < s.size.x, "小纸签比卷轴小一圈")
	small.free()
	s.queue_free()


static func frame_layer(t: TestCase, root: Window) -> void:
	t.begin("NOTICE-01 · 回话的小纸签：一次一张、新的顶掉旧的；一齐来的一句一句换；同一句只续时间；没有导演时屏自己挂一层")
	var layer := NoticeLayer.new()
	root.add_child(layer)
	layer.push("一")
	layer.push("二", true)
	layer.push("一")
	t.eq(layer.lines(), ["一"] as Array[String], "一次一张")
	t.eq(layer.pending(), ["二"] as Array[String], "一齐来的后一句等着，同一句不再排")
	layer.step(NoticeLayer.HURRY_SEC + 0.1)
	t.eq(layer.lines(), ["二"] as Array[String], "前一句看过一眼就换")
	t.check(layer.is_urgent(), "做不成的那句")
	layer.step(0.1)
	layer.push("三")
	t.eq(layer.lines(), ["三"] as Array[String], "后来再点一下：马上换成新的回话")
	layer.step(NoticeLayer.SHOW_SEC + 0.1)
	t.check(layer.lines().is_empty(), "3 秒收")
	layer.push("甲\n乙\n丙")
	t.eq(layer.lines() + layer.pending(), ["甲", "乙", "丙"] as Array[String], "11-30：三行拆开，一句不丢")
	t.eq(NoticeLayer.history()[0]["text"], "丙", "最近记录也一行一条")
	layer.clear()
	t.check(layer.lines().is_empty() and layer.pending().is_empty(), "收掉全部连排队的一起清")
	layer.queue_free()

	var c = NodeScreens._content()
	var f := Support.flow(c, "n226")
	var screen := GameScreen.new()
	screen.flow = f
	root.add_child(screen)
	var director_layer := NoticeLayer.current()     # 同一帧里前面的用例造的导演可能还没走：先摘下来
	NoticeLayer.set_current(null)
	screen.say("你好")
	t.check(screen.notice_layer().get_parent() == screen and screen.notice_layer().current_text() == "你好", "屏自己挂一层，字写在卷上")
	var host := Control.new()
	screen.add_child(host)
	NoticeLayer.post(host, "从子节点喊", true)
	t.eq(screen.notice_layer().current_text(), "从子节点喊", "子节点（面板、腰带）往上找到屏的那层")
	screen.queue_free()
	NoticeLayer.set_current(director_layer)
	Support.cleanup("n226")


static func frame_know_queue(t: TestCase, root: Window) -> void:
	t.begin("NOTICE-01 · 要你知道的：同时最多一条，要紧的排前面，最多排两条，再多合成「还有 N 件」点开看；不占回话")
	NoticeLayer.claim_history(-901)
	for order: Array in [["平一", "平二", "急"], ["平一", "急", "平二"], ["急", "平一", "平二"]]:
		var three := NoticeLayer.new()
		root.add_child(three)
		NoticeLayer.claim_history(-901 - three.get_instance_id() % 1000)
		for text: String in order:
			three.tell(text, text == "急")
		t.eq(three.lines(), [order[0]] as Array[String], "先到的先挂着（%s）" % [order])
		var rest := order.slice(1)
		rest.sort_custom(func(a: String, _b: String) -> bool: return a == "急")
		t.eq(three.pending(), Array(rest, TYPE_STRING, "", null), "排着的里要紧的在前（%s）" % [order])
		three.free()
	NoticeLayer.claim_history(-902)
	var layer := NoticeLayer.new()
	root.add_child(layer)
	for i in 6:
		layer.tell("事%d" % i)
	t.eq(layer.lines().size(), 1, "只挂一条")
	t.eq(layer.pending().size(), NoticeLayer.QUEUE_MAX, "排两条")
	t.eq(layer.overflow(), ["事3", "事4", "事5"] as Array[String], "其余合成一条")
	layer.push("回话")
	t.eq(layer.lines(), ["事0", "回话"] as Array[String], "回话照样马上出")
	for i in 3:
		layer.step(NoticeLayer.KNOW_HURRY_SEC + 0.1)
	t.eq(layer.lines()[0], UiText.t("notice.more") % 3, "排完了：还有 3 件")
	t.eq(layer.merged(), ["事3", "事4", "事5"] as Array[String], "里面是哪三件")
	layer.open_merged()
	layer.step(60.0)
	t.eq(layer.merged().size(), 3, "点开了：看多久都行")
	layer.open_merged()
	t.check(layer.lines().is_empty() and layer.merged().is_empty(), "再点一下收起")
	var past := NoticeLayer.history().map(func(h: Dictionary) -> String: return h["text"])
	t.check(range(6).all(func(i: int) -> bool: return past.has("事%d" % i)), "六件都在最近记录里")
	layer.free()


static func frame_know_waits(t: TestCase, root: Window) -> void:
	t.begin("NOTICE-01 · 战斗、等你选的窗开着时只出回话，完了再出；同一句一趟最多两次；最近记录满了先丢回话")
	NoticeLayer.claim_history(-903)
	var layer := NoticeLayer.new()
	root.add_child(layer)
	layer.tell("先说的")
	var fight := Control.new()
	root.add_child(fight)
	layer.hold_while(fight)
	t.check(layer.lines().is_empty(), "开打了：挂着的收起来")
	layer.tell("打的时候得到的")
	layer.mention("顺便一句")
	layer.push("回话")
	layer.step(NoticeLayer.SHOW_SEC * 0.5)
	t.eq(layer.lines(), ["回话"] as Array[String], "只出回话")
	layer.step(NoticeLayer.SHOW_SEC)
	fight.free()
	layer.step(0.1)
	t.eq(layer.lines(), ["先说的", "顺便一句"] as Array[String], "打完：接着说")
	layer.step(NoticeLayer.KNOW_HURRY_SEC + 0.1)
	t.eq(layer.lines()[0], "打的时候得到的", "打的时候得到的也没丢")
	layer.clear()
	layer.mention("顺便二句")
	layer.push("点了一下")
	t.eq(layer.lines() + layer.pending(), ["点了一下", "顺便二句"] as Array[String], "回话抢在顺便说说的前面，顺便那句回头再说")
	layer.clear()
	for i in 4:
		layer.tell("同一句")
		layer.push("走不过去")
		t.eq(layer.lines(), (["同一句", "走不过去"] if i < NoticeLayer.SAME_MAX else ["走不过去"]) as Array, "第 %d 回：同一句最多两次，回话每次都有" % (i + 1))
		layer.clear()
	NoticeLayer.claim_history(-904)
	layer.tell("要紧的事", true)
	for i in NoticeLayer.HISTORY_MAX * 2:
		layer.push("回话 %d" % i)
	t.eq(NoticeLayer.history()[-1]["text"], "要紧的事", "记录满了：回话先丢，要紧的还在")
	layer.free()
	NoticeLayer.claim_history(-1)


static func frame_no_local_lines(t: TestCase, _root: Window) -> void:
	t.begin("226 批一 · 十一处本地回话行删了：商店、神坛、保险箱、铸炉、仓库面板、科技、出售、开局、读档没有 _line / _status / _hint 那一行字")
	for path in ["res://ui/game/shop_screen.gd", "res://ui/game/altar_screen.gd", "res://ui/game/safe_screen.gd", "res://ui/game/forge_screen.gd",
			"res://ui/game/warehouse_panel.gd", "res://ui/game/tech_panel.gd", "res://ui/game/slots_screen.gd"]:
		var names: Array = []
		for p in (load(path) as GDScript).get_script_property_list():
			names.append(String(p["name"]))
		t.check(not names.has("_line") and not names.has("_hint"), "%s 没有本地回话行" % path.get_file())
	var meta_props: Array = []
	for p in (load("res://ui/game/meta_screen.gd") as GDScript).get_script_property_list():
		meta_props.append(String(p["name"]))
	t.check(not meta_props.has("_sell_line"), "出售页没有回话行")
	var belt := BeltSlots.new()
	t.check(belt.find_children("*", "Label", true, false).is_empty(), "腰带不再飘字")
	belt.free()
	t.check(not HudWidgets.KINDS.has(&"notice"), "顶端栏下面的提示行组件删了")
