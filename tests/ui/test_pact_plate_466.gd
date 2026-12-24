## 466 契约难度铜板（PACT-UI，作者 12-23 定铆钉铜板样稿）：收起的铜牌、九行加减、悬停、长按、清空、键盘，
## 开局屏接线（记住上回、没解锁压灰、旧进阶入口）和一屏放得下
extends RefCounted

const SetupTests := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func _plate(root: Window) -> PactPlate:
	var p := PactPlate.new()
	p.animate = false
	p.describe = func(id: String, k: int) -> String: return Pact.describe(id, k)
	p.set_options(Pact.options())
	root.add_child(p)
	p.set_open(true)
	return p


## 旧难度块的回归（测试 v5.26）：英文大号「Start challenge」比铜牌宽 —— 缩字号，牌子不动
static func frame_plate_text_fits(t: TestCase, root: Window) -> void:
	t.begin("466 · 收起的铜牌：长字缩到铜扣之间放得下；短字不缩")
	var p := PactPlate.new()
	p.open_btn.set_meta(TextFit.BASE_META, 40)     # 大号字的起点
	p.open_btn.text = "Start challenge"
	root.add_child(p)
	p._layout()
	var b := p.open_btn
	var px := b.get_theme_font_size("font_size")
	var room := PactPlate.FACE_SIZE.x * PactPlate.PLATE_TEXT_FRAC
	t.check(px < 40, "缩了（%d 号）" % px)
	t.check(b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x <= room, "放得下（字区 %.0f）" % room)
	b.text = "Go"
	p._layout()
	t.eq(b.get_theme_font_size("font_size"), 40, "短字回到原字号")
	p.free()


static func frame_steps_and_clear(t: TestCase, root: Window) -> void:
	t.begin("466 · 九行按顺序；加减一级、到头变灰、改过的行名字变红；全加满 = 36 点；清空回 0")
	var p := _plate(root)
	var opts := Pact.options()
	t.eq(p.rows.size(), 9, "九行")
	t.eq(p.rows.map(func(r) -> String: return r.name_label.text), opts.map(func(o: PactOptionDef) -> String: return Names.of(o)), "顺序同选项表（体魄在最上）")
	t.eq(p.flipper.label.text, PactPlate.ZERO_MARK, "开着 0 点写「—」")
	var row: PactPlate.Row = p.rows[0]
	t.check(row.minus_btn.disabled and not row.plus_btn.disabled, "0 级：减灰、加亮")
	t.eq(row.num_label.text, PactPlate.ZERO_MARK, "0 级窗口写「—」")
	var got: Array = []
	p.selection_changed.connect(func(sel: Dictionary) -> void: got.append(sel))
	p.step(0, 1)
	t.eq(p.selection, {String(opts[0].id): 1}, "加一级")
	t.eq(got.size(), 1, "发信号")
	t.eq(row.num_label.text, "Ⅰ", "窗口罗马数字")
	t.check(row.name_label.get_theme_color("font_color") != p.rows[1].name_label.get_theme_color("font_color"), "改过的行名字换色（红）")
	for i in opts.size():
		for k in opts[i].max_rank() + 2:
			p.step(i, 1)
	t.eq(p.points(), Pact.points(p.selection), "铜板点数 = 规则点数")
	t.eq(p.points(), 36, "全加满 36 点")
	t.eq(p.flipper.label.text, "XXXVI", "计数器写罗马数字 36")
	t.check(p.rows.all(func(r) -> bool: return r.plus_btn.disabled and not r.minus_btn.disabled), "到顶：加全灰")
	t.check(not p.clear_btn.disabled, "有点数：清空可按")
	p.clear()
	t.eq(p.selection, {}, "清空")
	t.eq(got.back(), {}, "清空也发信号")
	t.check(p.clear_btn.disabled, "0 点：清空灰")
	p.step(0, -1)
	t.eq(p.selection, {}, "0 级减不下去")
	p.free()


static func frame_counter_roman(t: TestCase, root: Window) -> void:
	t.begin("466 · 计数器写罗马数字：每个点数都写得对，翻页卡里放得下，显示器不因字宽变形")
	var p := _plate(root)
	t.eq([1, 4, 9, 14, 19, 28, 36].map(PactPlate.counter_text), ["I", "IV", "IX", "XIV", "XIX", "XXVIII", "XXXVI"], "写法")
	var full := 0
	for o in Pact.options():
		full += o.points_at(o.max_rank())
	var font := p.flipper.label.get_theme_font("font")
	var px := p.flipper.label.get_theme_font_size("font_size")
	var room := p.flipper.min_size.x
	var need := p.counter.get_combined_minimum_size() * p.counter.scale
	t.check(need.x <= PactPlate.COUNTER_SIZE.x + 0.5 and need.y <= PactPlate.COUNTER_SIZE.y + 0.5, "显示器实际大小（%s）不超出留的位置，压不到第一行" % need)
	for n in full + 1:
		var w := font.get_string_size(PactPlate.counter_text(n), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		t.check(w <= room - 16.0, "%d 点「%s」放得下（%.0f / %.0f）" % [n, PactPlate.counter_text(n), w, room])
	p.free()


static func frame_long_press(t: TestCase, root: Window) -> void:
	t.begin("466 · 按住连加：按下加一级，之后每跳一下再加，到顶自己停；松手就停")
	var p := _plate(root)
	var vigor := Pact.options()[0]
	p._press(0, 1)
	t.eq(p.rank_of(String(vigor.id)), 1, "按下就加一级")
	for i in vigor.max_rank() + 3:
		p._on_repeat()
	t.eq(p.rank_of(String(vigor.id)), vigor.max_rank(), "连加到顶")
	t.check(p._held.is_empty(), "到顶自己松开")
	p._press(0, -1)
	p._release()
	p._on_repeat()
	t.eq(p.rank_of(String(vigor.id)), vigor.max_rank() - 1, "松手后不再减")
	p.free()


static func frame_tooltips(t: TestCase, root: Window) -> void:
	t.begin("466 · 悬停：各级效果和点数，已选的标出；体魄只写现在加多少和每级规则；计数器写计分倍率")
	var p := _plate(root)
	var gear := Pact.option(&"gear")
	var lines := PactPlate.tip_lines(gear, 1, p.describe)
	t.eq(lines.size(), gear.max_rank(), "每级一行")
	t.check(bool(lines[0][1]) and not bool(lines[1][1]), "第一级已选、第二级没选")
	t.check(String(lines[0][0]).begins_with("Ⅰ") and String(lines[0][0]).contains("点"), "「Ⅰ　效果（N 点）」：%s" % lines[0][0])
	t.check(not lines.any(func(l: Array) -> bool: return String(l[0]).contains("{")), "占位符都填了数")
	var vigor := Pact.option(&"vigor")
	var v := PactPlate.tip_lines(vigor, 3, p.describe)
	t.eq(v.size(), 2, "体魄两行")
	t.check(String(v[0][0]).begins_with("现在：") and String(v[0][0]).contains(Pact.describe(&"vigor", 3)), "现在一句（%s）" % v[0][0])
	t.check(String(v[1][0]).contains("每级"), "每级规则（%s）" % v[1][0])
	t.eq(String(PactPlate.tip_lines(vigor, 0, p.describe)[0][0]), "现在：未加", "0 级：未加")
	var box := PactPlate.tip_box(gear, 1, p.describe)
	t.eq(box.get_child_count(), gear.max_rank() + 1, "悬停窗：名字 + 各级")
	box.free()
	p.counter_tip = func(n: int) -> String: return UiText.t("pact.score") % [n, String.num(Pact.score_mult(n), 2)]
	p.set_selection(Pact.legacy(6))
	t.check(p.counter_tip_text().contains(str(Pact.points(Pact.legacy(6)))) and p.counter_tip_text().contains("×"), "计数器悬停：%s" % p.counter_tip_text())
	t.eq(Bare.audit(p, "pact_plate"), [] as Array[String], "没有裸字")
	p.free()


static func frame_keyboard(t: TestCase, root: Window) -> void:
	t.begin("466 · 键盘 / 手柄：加减键能拿焦点，确认键加减一级")
	var p := _plate(root)
	var row: PactPlate.Row = p.rows[2]
	t.eq(row.plus_btn.focus_mode, Control.FOCUS_ALL, "加键能拿焦点")
	row.plus_btn.grab_focus()
	var ev := InputEventAction.new()
	ev.action = &"ui_accept"
	ev.pressed = true
	row.plus_btn.gui_input.emit(ev)
	t.eq(p.rank_of(String(Pact.options()[2].id)), 1, "确认键 → 加一级")
	p.free()


static func frame_setup_locked_and_legacy(t: TestCase, root: Window) -> void:
	t.begin("466 · 没解锁：铜牌压灰、只能 0 点；解锁后旧进阶入口 choose_difficulty(N) 摆成对应选择")
	var g := SetupTests._game(root, "pact466a", false)
	var s = g.base()
	s.show_page(2)
	var p: PactPlate = s._pact_plate
	if not g.flow.pact_open():
		t.check(p.open_btn.disabled and p.open_btn.tooltip_text == UiText.t("diff.locked"), "没解锁：铜牌压灰，悬停说怎么开")
		s.choose_difficulty(5)
		t.eq(s.pact_selection, {}, "没解锁摆不上点数")
		t.eq(s.difficulty().id, &"normal", "照常出发 = 普通")
	g.queue_free()
	Support.cleanup("pact466a")
	var g2 := SetupTests._game(root, "pact466b")
	var s2 = g2.base()
	s2.show_page(2)
	t.check(not s2._pact_plate.open_btn.disabled, "解锁后铜牌能点")
	s2.choose_difficulty(4)
	t.eq(s2.pact_selection, Pact.legacy(4), "旧进阶四 → 对应选择")
	t.check(s2.difficulty_open(), "有点数就展开")
	t.eq(s2.difficulty().points, Pact.points(Pact.legacy(4)), "点数对得上")
	s2.choose_difficulty(0)
	t.eq(s2.difficulty().id, &"normal", "回 0 = 普通")
	g2.queue_free()
	Support.cleanup("pact466b")


static func frame_setup_fits(t: TestCase, root: Window) -> void:
	t.begin("466 · 全加满 36 点：中英文九行都在铜板里，铜板不盖住「出发」")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var g := SetupTests._game(root, "pact466c")
		var s = g.base()
		s.show_page(2)
		var all := {}
		for o in Pact.options():
			all[String(o.id)] = o.max_rank()
		s.set_pact(all)
		var p: PactPlate = s._pact_plate
		p.finish()
		await_layout(p)
		var plate := p.get_global_rect()
		var go: Rect2 = s._enter_btn.get_global_rect()
		t.eq(p.points(), 36, "%s：36 点" % lang)
		t.check(plate.end.y <= go.position.y or plate.end.x <= go.position.x, "%s：铜板（底 %.0f）不盖「出发」（顶 %.0f）" % [lang, plate.end.y, go.position.y])
		var lining := p.lining_rect()
		for r in p.rows:
			var rr := Rect2(r.position, r.size)
			t.check(lining.encloses(rr), "%s：「%s」在内衬里" % [lang, r.name_label.text])
			var name_w: float = r.name_label.get_theme_font("font").get_string_size(r.name_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, r.name_label.get_theme_font_size("font_size")).x
			t.check(name_w <= r.name_label.size.x + 0.5, "%s：「%s」名字不截断（%.0f / %.0f）" % [lang, r.name_label.text, name_w, r.name_label.size.x])
		g.queue_free()
		Support.cleanup("pact466c")
	UiText.lang = was


## 排版在同一帧里算完（容器排版是延后的）：从最外层容器往里逐层排一遍
static func await_layout(c: Control) -> void:
	var chain: Array[Container] = []
	var n: Node = c
	while n != null:
		if n is Container:
			chain.push_front(n)
		n = n.get_parent()
	for k in 2:
		for box in chain:
			box.notification(Container.NOTIFICATION_SORT_CHILDREN)
	c._layout()
