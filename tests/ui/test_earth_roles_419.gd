## 419（作者 11-30）：大地之神【天地】的分层看得出来 —— 棋盘上道具图盖一层遮罩（大地 灰褐石纹、穹顶 天蓝、支柱 白 + 柱槽纹），
## 悬浮窗副行写「图形 + 字」，字是关键词
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")


## 7×6 的开局棋盘铺满四个皮包，摆出大地 / 穹顶 / 支柱各一件
static func _run(god: StringName) -> Array:
	var run := G._start(77, god)
	var got := []
	for spot in [[&"bag_leather", Vector2i(0, 3)], [&"bag_leather", Vector2i(3, 3)]]:
		run.board.place(ItemInstance.create(run.items.get_def(spot[0])), spot[1], 0)
	for spot in [[&"longsword", Vector2i(0, 0)], [&"round_shield", Vector2i(3, 2)], [&"knife", Vector2i(5, 3)]]:
		var inst := ItemInstance.create(run.items.get_def(spot[0]))
		got.append(inst if run.board.place(inst, spot[1], 0) else null)
	return [run, got]


static func run_roles(t: TestCase) -> void:
	t.begin("419 · 奉大地之神时棋盘给出分层，不奉时空；不参战的不标")
	var pack := _run(&"earth")
	var run: RunState = pack[0]
	var items: Array = pack[1]
	if run == null or items.has(null):
		t.check(false, "摆好三件")
		return
	var roles := EarthHeavenPerk.board_roles(run)
	t.eq(roles.get((items[0] as ItemInstance).uid), EarthHeaven.GROUND, "长剑贴边：大地")
	t.eq(roles.get((items[1] as ItemInstance).uid), EarthHeaven.DOME, "圆盾在正中：穹顶")
	t.check(not roles.has((items[2] as ItemInstance).uid), "没拿【支柱】牌：匕首不标支柱（作者 12-04）")
	LevelModule.of(run).taken["god_earth_pillar"] = 1
	roles = EarthHeavenPerk.board_roles(run)
	t.eq(roles.get((items[2] as ItemInstance).uid), EarthHeaven.PILLAR, "拿了【支柱】牌：匕首夹在中间是支柱")
	(items[2] as ItemInstance).set_benched(true)
	t.check(not EarthHeavenPerk.board_roles(run).has((items[2] as ItemInstance).uid), "标了不参战的不标")
	var other: RunState = _run(&"brute")[0]
	t.check(EarthHeavenPerk.board_roles(other).is_empty(), "奉别的神：不标")


static func run_tooltip(t: TestCase) -> void:
	t.begin("419 · 悬浮窗：副行末尾写分层（图形 + 字，字是关键词）；没给分层不写")
	var def := ItemTooltip.item_def(&"knife")
	if def == null:
		t.check(false, "有匕首")
		return
	for role in [EarthHeaven.GROUND, EarthHeaven.DOME, EarthHeaven.PILLAR]:
		var full := ItemTooltip.describe_full(ItemInstance.create(def), null, role)
		var word := UiText.t("tip.role_%s" % role)
		t.check(String(full["head"]).contains(ItemTooltip.ROLE_ICON % role) and String(full["head"]).contains(word), "%s：副行有图形和字" % word)
		var term: Dictionary = (full["terms"] as Dictionary).get("earth_%s" % role, {})
		t.check(String(term.get("text", "")) != "", "%s：停上去有解释" % word)
		t.check(FileAccess.file_exists(ItemTooltip.ROLE_ICON % role) or ResourceLoader.exists(ItemTooltip.ROLE_ICON % role), "%s：图形在" % word)
	var plain := ItemTooltip.describe_full(ItemInstance.create(def))
	t.check(not String(plain["head"]).contains("assets/ui/earth/"), "没给分层：不写")


static func run_mask(t: TestCase) -> void:
	t.begin("419 · 遮罩：透明处不动；不透明处换成这一层的颜色（保留明暗），透明度 = 原图的 × ROLE_MASK_ALPHA；支柱有柱槽纹")
	for role in [EarthHeaven.GROUND, EarthHeaven.DOME, EarthHeaven.PILLAR]:
		var img := Image.create(20, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 0.5, 1.0))
		img.set_pixel(5, 1, Color(0, 0, 0, 0))
		ItemPainter.paint_role(img, role)
		t.eq(img.get_pixel(5, 1).a, 0.0, "%s：透明处还是透明" % role)
		t.check(absf(img.get_pixel(4, 2).a - ItemPainter.ROLE_MASK_ALPHA) < 0.01, "%s：透明度 %.2f" % [role, img.get_pixel(4, 2).a])
		var c := img.get_pixel(4, 2)
		var base: Color = EarthHeaven.ROLE_COLORS[role]
		var hue_ok := (c.b > c.r) if role == EarthHeaven.DOME else ((c.r >= c.b) if role == EarthHeaven.GROUND else c.get_luminance() > 0.5)
		t.check(hue_ok, "%s：颜色跟着走（%s，基色 %s）" % [role, c.to_html(false), base.to_html(false)])
		if role == EarthHeaven.PILLAR:
			t.check(img.get_pixel(0, 2).get_luminance() < img.get_pixel(5, 2).get_luminance(), "支柱：柱槽那一列更暗")


static func run_stone(t: TestCase) -> void:
	t.begin("419 · 基石：悬浮窗副行写「基石」不写「已锁定」，正文第一行写加成；棋盘给的加成行按牌和稀有度算")
	var pack := _run(&"earth")
	var run: RunState = pack[0]
	var items: Array = pack[1]
	if run == null or items.has(null):
		t.check(false, "摆好三件")
		return
	var sword := items[0] as ItemInstance
	sword.set_stone(true)
	t.check(EarthHeavenPerk.stone_lines(run).is_empty() or EarthHeavenPerk.stone_lines(run).has(sword.uid), "没拿牌也照样标出基石")
	LevelModule.of(run).taken["god_earth_stone"] = 1
	var got := EarthHeavenPerk.stone_bonus_of(LevelModule.of(run), sword)
	t.check(got.size() == 2 and String(got[0]) == "damage" and float(got[1]) > 0.0, "长剑基石给伤害：%s" % [got])
	var line := String(EarthHeavenPerk.stone_lines(run).get(sword.uid, ""))
	t.check(line.contains("%"), "加成行：%s" % line)
	var full := ItemTooltip.describe_full(sword, null, EarthHeaven.GROUND, line)
	var head := String(full["head"])
	t.check(head.contains(ItemTooltip.ROLE_ICON % EarthHeaven.STONE) and not head.contains(UiText.t("tip.locked")), "副行有基石字样、没有「已锁定」")
	t.check(String(full["body"]).contains(line), "正文写了加成")
	t.check((full["terms"] as Dictionary).has("earth_stone"), "基石停上去有解释")
	var img := Image.create(30, 30, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.5, 1.0))
	ItemPainter.paint_role(img, EarthHeaven.STONE)
	t.check(img.get_pixel(5, 0).get_luminance() > img.get_pixel(5, 5).get_luminance(), "砌石纹：灰缝比石面亮")


static func run_rotated(t: TestCase) -> void:
	t.begin("419 修：横放（转过）的道具按它真占的格分层 —— 以前朝向转了两次，横放在中间的长剑被当成大地")
	var run := G._start(77, &"earth")
	for spot in [[&"bag_leather", Vector2i(0, 3)], [&"bag_leather", Vector2i(3, 3)]]:
		run.board.place(ItemInstance.create(run.items.get_def(spot[0])), spot[1], 0)
	var sword := ItemInstance.create(run.items.get_def(&"longsword"))
	var placed := false
	for rot in [1, 3]:
		if run.board.place(sword, Vector2i(1, 4), rot):
			placed = true
			break
	if not placed:
		t.check(false, "长剑横放进倒数第二行")
		return
	for c in sword.cells():
		t.eq(run.board.cell_uid(sword.origin + c), sword.uid, "格 %s 真是长剑占的" % (sword.origin + c))
	var roles := EarthHeaven.roles(run.board)
	t.check(roles.get(sword.uid) != EarthHeaven.GROUND, "横放在倒数第二行、不贴边：不是大地（%s）" % roles.get(sword.uid))
	run.board.remove(sword.uid)
	if run.board.place(sword, Vector2i(1, 5), sword.rotation):
		t.eq(EarthHeaven.roles(run.board).get(sword.uid), EarthHeaven.GROUND, "挪到最底一行：大地")


static func run_free_stones(t: TestCase) -> void:
	t.begin("419（作者 11-30）：读档时不贴边的基石解锁，贴边的照旧")
	var pack := _run(&"earth")
	var run: RunState = pack[0]
	var items: Array = pack[1]
	if run == null or items.has(null):
		t.check(false, "摆好三件")
		return
	var edge := items[0] as ItemInstance
	var inner := items[2] as ItemInstance
	edge.set_stone(true)
	inner.set_stone(true)
	t.eq(EarthHeavenPerk.free_misplaced_stones(run), 1, "解锁一件")
	t.check(edge.is_stone() and not inner.is_stone(), "贴边的长剑还是基石，支柱匕首解锁了")
