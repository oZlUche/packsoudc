## 232（作者 19:23 选 1）：事件窗是一本摊开的书 —— 整张图从面板左上往外 (40, 34)；插图在左页 image_rect，右页 text_rect 一列：标题 → 正文 → 选项
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "event_book_232"


static func frame_book(t: TestCase, root: Window) -> void:
	t.begin("232 · 事件窗书皮：图摆位、插图在左页、标题与选项在右页、浅底")
	var c := NodeScreens._content()
	var kit := NodeScreens._kit(c)
	var found := NodeScreens._seed_with(c, &"search", kit.items)
	if found.is_empty():
		t.check(false, "找不到出生点旁边就是搜索点的种子")
		return
	var f := Support.flow(c, PREFIX)
	f.begin(c.chapter, kit, int(found["seed"]))
	f.pick_spawn(int(found["entry"]))
	t.check(f.step_to(int(found["next"])), "走上搜索点")
	var screen = load("res://ui/game/event_screen.gd").new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.EVENT
	root.add_child(screen)
	screen.open(f.last_payload)
	var frame: OverlayFrame = screen.overlay_frame()
	t.check(frame != null and frame.book, "书皮")
	var meta := OverlayFrame.book_meta()
	t.eq(frame.book_back.position, -Vector2(40, 34), "图左上 = 面板左上往外 (40, 34)")
	t.eq(frame.book_back.size, Vector2(1400, 874), "整张图原大")
	t.eq(UiTheme.tone_at(frame), UiTheme.TONE_LIGHT, "浅底")
	var image := frame.find_child("Image", true, false) as Control
	var page := frame.find_child("Page", true, false) as Control
	var ir: Array = meta["image_rect"]
	var tr_: Array = meta["text_rect"]
	t.check(page != null, "有一列正文")
	# 433（作者 12-05）：不管有没有图，都是插图在左页、文字全在右页；还没画的左页画占位
	t.check(image != null, "左页总有插图位（没图画占位）")
	if image != null and page != null:
		t.eq(Rect2(image.position, image.size), Rect2(ir[0], ir[1], ir[2], ir[3]), "插图在 image_rect")
		t.eq(page.position, Vector2(tr_[0], tr_[1]), "右页在 text_rect")
		t.check(frame.title_label.get_parent() == page and page.get_child(0) == frame.title_label, "标题在右页最上面")
		var options := page.find_child("Options", false, false)
		t.check(options != null and options.get_child_count() > 0, "选项在右页")
		var first := screen._option_btns[0] as Node if not screen._option_btns.is_empty() else null
		t.check(first is InkOption and (first as InkOption).mark == "1" and first.theme_type_variation == UiTheme.BUTTON_INK_OPTION, "433（作者选 C1）：选项是墨线条目，圈里写数字键的编号")
		# 首次进游戏反馈（12-12）：选项先挂进界面再量字号 —— 以前挂进去之前量，拿到默认 16 号锁死，「出发」比「整理背包」小一大截像小标题
		var sort: InkOption = null
		for n in options.find_child("Tools", false, false).get_children():     # 作者 12-25：固定在页底一行
			if n is InkOption and (n as InkOption).mark == "":
				sort = n
		if first is InkOption and sort != null:
			t.eq((first as InkOption).get_theme_font_size("font_size"), sort.get_theme_font_size("font_size"), "短选项和「整理背包」同一个字号（主题字号，没被锁成默认 16）")
		else:
			t.check(false, "右页有编号选项和「整理背包」")
		var printed := image.find_children("*", "TextureRect", true, false)
		t.check(screen.art_missing() or (not printed.is_empty() and (printed[0] as TextureRect).material is ShaderMaterial), "433 有图就印在纸上（正片叠底）")
		t.eq(screen.art_missing(), EventImage.load_texture(EventArt.file_for(screen._def.id)) == null, "占位与否跟着画面键的图在不在")
	t.check(frame.title() != "", "有标题")
	# 433（作者 12-09 改回书页）：书脊居中；翻页用的纸面与书脊是面板坐标换到全局
	t.eq(float(meta["spine_x"]), float(ir[0]) + float(ir[2]) + 10.0, "书脊在插图右边 10")
	t.eq(float(meta["spine_x"]) * 2.0, float((meta["page_rect"] as Array)[2]), "书脊在纸面正中")
	var pr: Array = meta["page_rect"]
	t.eq(screen.book_rect(), Rect2(frame.global_position + Vector2(pr[0], pr[1]), Vector2(pr[2], pr[3])), "纸面 = 面板 + page_rect")
	t.eq(screen.book_spine(), frame.global_position.x + float(meta["spine_x"]), "书脊 = 面板 + spine_x")
	# 翻页层：开翻、走到一半、走完都画得出来；走完自己撤
	var img := Image.create(16, 10, false, Image.FORMAT_RGBA8)
	var leaf := PageTurn.new()
	root.add_child(leaf)
	leaf.start(img, screen.book_rect(), screen.book_spine())
	for p in [0.0, 0.25, 0.5, 0.75, 1.0]:
		leaf.set_progress(p)
		t.eq(leaf.progress, p, "翻到 %.2f" % p)
	t.eq(leaf.mouse_filter, Control.MOUSE_FILTER_STOP, "翻的时候点不穿")
	var done := [false]
	leaf.finished.connect(func() -> void: done[0] = true)
	leaf._process(PageTurn.SEC + 0.01)
	t.check(done[0] and leaf.is_queued_for_deletion(), "翻完发 finished 并撤掉")
	t.check(PageTurn.SEC <= 0.6, "一倍速单步不过 0.6 s")
	screen.free()
	Support.cleanup(PREFIX)


## 433：每个会弹事件屏的事件都有画面键，且键都在给 GPT 的画面单里（休息点走营地屏，不算）
## MAP06-F：结果页拿选项文字当标题 —— 长了不伸出书页：去掉末尾括号，还长就缩字号；放得下的原样
static func frame_long_result_title(t: TestCase, root: Window) -> void:
	t.begin("MAP06-F · 结果页标题不伸出书页")
	var f := Support.flow(NodeScreens._content(), PREFIX + "_title")
	for row in [["把信塞回去（倒计时 −1）", "把信塞回去"],
			["撕走空白页（亚麻布卷 ×1，下一场敌人先有二十点护甲，再加几个字）", "撕走空白页"],
			["Untie all the low ones (Countdown −2, Linen Bolt ×2, and a good deal more than that)", "Untie all the low ones"],
			["一二三四五六七八九十一二三四五六七八九十一二三四五六七八", "一二三四五六七八九十一二三四五六七八九十一二三四五六七八"]]:
		var screen = load("res://ui/game/event_screen.gd").new()
		screen.flow = f
		screen.font = UiPalette.cjk_font()
		root.add_child(screen)
		screen.open({"detail": {}, "outcome": row[0]})
		var head: Label = (screen.find_child("Page", true, false) as Control).get_child(0)
		t.eq(head.text, row[1], "标题")
		var w: float = head.get_theme_font(&"font").get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head.get_theme_font_size(&"font_size")).x
		t.check(w <= float(OverlayFrame.book_meta()["text_rect"][2]), "一行放得下（%d）" % int(w))
		root.remove_child(screen)
		screen.free()


static func run_art_keys(t: TestCase) -> void:
	t.begin("433 · 对话插画：每个事件都对上画面单里的一个键")
	var brief := FileAccess.get_file_as_string("res://docs/plans/2026-12-05-event-dialog-illustrations.md")
	t.check(brief != "", "画面单在")
	var dir := DirAccess.open("res://data/authoring/events")
	var ids: Array[StringName] = []
	for f in dir.get_files():
		if f.ends_with(".json"):
			ids.append(StringName(f.get_basename()))
	for h in ["hunter_1", "hunter_2"]:
		ids.append(StringName(HunterSystem.ENCOUNTER_PREFIX + h + "/repel"))
	var missing: Array[String] = []
	for id in ids:
		if id in [&"rest_default", &"tut_rest"]:
			continue
		var key := String(EventArt.key_for(id))
		if not brief.contains("`%s`" % key):
			missing.append("%s → %s" % [id, key])
	t.eq(missing, [] as Array[String], "画面单里都有")
	t.eq(EventArt.key_for(&"event_altar"), &"altar", "默认去掉 event_ 前缀")
	t.eq(EventArt.key_for(StringName(HunterSystem.ENCOUNTER_PREFIX + "hunter_2")), &"hunter_warden", "猎手按猎手 id")
	t.eq(EventArt.file_for(&"tut2_shop"), "res://assets/events/crossroads.png", "序章二教学商店页和序章二其余几页共用一张")
	t.eq(EventArt.file_for(&"extract_default"), "res://assets/events/extract.png", "撤离页共用一张")
