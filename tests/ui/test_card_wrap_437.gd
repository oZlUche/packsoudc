## 437：效果牌说明按分句折行 —— 「，」「；」后断；数和单位、【术语】、词不拆开；作者写的换行照断；选牌窗里每张牌排出来的行就是折好的行
extends RefCounted


## 假字宽：每个字 10 像素（空格 5）
static func _mono(s: String) -> float:
	var w := 0.0
	for ch in s:
		w += 5.0 if ch == " " else 10.0
	return w


static func _bad_lines(lines: PackedStringArray) -> Array[String]:
	var bad: Array[String] = []
	var unit_start := RegEx.create_from_string("^(?:秒|层|点|次|%)")
	for k in lines.size():
		var l := lines[k]
		if l != l.strip_edges():
			bad.append("首尾空白「%s」" % l)
		if l.length() > 0 and ClauseWrap.NO_LINE_START.contains(l.left(1)):
			bad.append("标点开头「%s」" % l)
		if k > 0 and unit_start.search(l) != null and lines[k - 1].right(1).is_valid_int():
			bad.append("数和单位拆开「%s / %s」" % [lines[k - 1], l])
	return bad


static func run_wrap_rules(t: TestCase) -> void:
	t.begin("437 · 分句折行：「，」后断、「每 10 秒」不拆、标点不落行首、作者写的换行照断、几行长短接近")
	var m := func(s: String) -> float: return _mono(s)
	var guard := ClauseWrap.wrap("每 10 秒，消除自身所有新生，获得等同于层数 50% 的护甲", 140.0, m).split("\n")
	t.eq(Array(guard), ["每 10 秒，", "消除自身所有新生，", "获得等同于层数 50% 的护甲"], "护佑三句各一行：%s" % " / ".join(guard))
	var cycle := ClauseWrap.wrap("自身每获得 5 层新生，使敌人获得 1 层枯萎；敌人每获得 5 层枯萎，使自身获得 1 层新生", 140.0, m).split("\n")
	t.eq(_bad_lines(cycle), [] as Array[String], "轮回没有拆开数和单位：%s" % " / ".join(cycle))
	t.check(cycle[0].ends_with("，") or cycle[0].ends_with("；"), "轮回第一行停在「，」上：%s" % cycle[0])
	var narrow := ClauseWrap.wrap("若你的背包里没有任何武器，视为拥有【拳头】（伤害 6，耐力消耗 1，每 1 秒一次，受效果加成影响）", 110.0, m).split("\n")
	t.eq(_bad_lines(narrow), [] as Array[String], "窄栏也不让标点落行首：%s" % " / ".join(narrow))
	t.check(" ".join(narrow).contains("【拳头】"), "【术语】不拆")
	for l in narrow:
		t.check(_mono(l) <= 110.0, "每行不超宽：%s" % l)
	for said in ["对手获得【灼伤】×2", "自身获得新生×12", "you gain Combo ×3"]:     # 作者 12-24 的写法：层数不离开名字
		for wide in range(40, 200, 10):
			for l in ClauseWrap.wrap(said, float(wide), m).split("\n"):
				t.check(not l.begins_with("×"), "层数不落行首（宽 %d）：%s" % [wide, l])
	var own := ClauseWrap.wrap("第一句\n第二句，很短", 300.0, m).split("\n")
	t.eq(Array(own), ["第一句", "第二句，很短"], "文案里写的换行照断")
	t.eq(ClauseWrap.wrap("生命 +10", 300.0, m), "生命 +10", "一行放得下不动")
	var bal := ClauseWrap.wrap("受到伤害后，记录 3 秒内受到的所有伤害，时间结束后获得等于 50% 的护甲，有 10 秒冷却", 200.0, m).split("\n")
	var widths: Array[float] = []
	for l in bal:
		widths.append(_mono(l))
	t.check(widths.min() >= widths.max() * 0.35, "几行长短不至于一长一短：%s" % " / ".join(bal))
	var en := ClauseWrap.wrap("After taking damage, record all damage taken for 3 seconds, then gain Armor equal to 50% of it", 160.0, m).split("\n")
	t.eq(_bad_lines(en), [] as Array[String], "英文也按「,」断：%s" % " / ".join(en))
	for l in en:
		t.check(not l.begins_with(" ") and l.split(" ").size() >= 1, "英文不拆单词：%s" % l)


static func frame_pick_panel_lines(t: TestCase, root: Window) -> void:
	t.begin("437 · 选牌窗：每张牌的说明都按分句折好，排出来的行数 = 折好的行数（引擎不再自己从中间断）")
	var run: RunState = null
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var chars := GameFlow.load_characters()
	for s in range(23, 83):
		run = RunState.start(chapter, s, items, enemies, sets, [] as Array[StringName], RunBuffs.load_all(), [] as Array[StringName], chars[0] if not chars.is_empty() else null)
		if run != null:
			break
	var lv := LevelModule.of(run)
	lv.gain(float(lv.rules().total_for(2)), LevelModule.SRC_BATTLE)
	var panel := LevelPickPanel.new(lv)
	root.add_child(panel)
	var bad: Array[String] = []
	var extra: Array[String] = []
	var n := 0
	for cid in lv.rules().card_ids():
		var raw := lv.card_text(cid)
		if raw == "" or raw.contains("["):
			continue
		var c := panel._card(0, cid)
		panel._cards.add_child(c)
		var body := c.find_child("Body", true, false) as RichTextLabel
		body.size.x = LevelPickPanel.CARD_W - LevelPickPanel.CARD_PAD * 2.0
		var title := body.get_parent().get_child(0) as Control
		title.size = title.get_combined_minimum_size()
		panel._fit_body(body, title)
		var lines := body.get_parsed_text().split("\n")
		var said := PackedStringArray()
		for l in lines:
			if l != " ":     # 时机下面那条线在纯文字里是一个空格
				said.append(l)
		for b in _bad_lines(said):
			bad.append("%s %s" % [cid, b])
		if body.get_line_count() != lines.size():
			extra.append("%s 折 %d 行、排出 %d 行：%s" % [cid, lines.size(), body.get_line_count(), " / ".join(lines)])
		n += 1
		panel._cards.remove_child(c)
		c.queue_free()
	t.check(n > 100, "查了 %d 张牌" % n)
	t.eq(bad, [] as Array[String], "没有数和单位拆开、没有标点开头的行")
	t.eq(extra, [] as Array[String], "引擎没有再从中间断")
	panel.queue_free()
	run.dispose()
