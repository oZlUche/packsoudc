## 170（作者定）：道具悬浮窗 —— 深底白字、版式 A（头 / 正文 / 脚注分块）、名字粗体、说明斜体、行内图标；定稿（2026-10-14）：只有名字和稀有度名描边，字号各大一号；
## 武器写「战斗」小节（417：伤害 / 攻击速度 / 耐力 / 每秒伤害），不写格数；十字军之王式的固定悬浮窗（钉住、关键词开子窗）。
extends RefCounted


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func run_item_layout(t: TestCase) -> void:
	t.begin("170 · 道具说明分块：名字粗体在最前、副行稀有度 · 标签、说明斜体；战斗小节；脚注金币与秤砣图标；只有名字和稀有度名描边；关键词是 url")
	var db := _db()
	var knife := ItemInstance.create(db.get_def(&"knife"))
	var full := ItemTooltip.describe_full(knife)
	var head := String(full["head"])
	var body := String(full["body"])
	var foot := String(full["foot"])
	t.check(head.begins_with("[outline_size="), "头从名字开始（名字描边）")
	t.check(head.contains("[font_size=%d][b]" % ItemTooltip.NAME_SIZE) and head.contains(Names.of_item(knife)), "名字粗体 %d" % ItemTooltip.NAME_SIZE)
	t.eq([ItemTooltip.NAME_SIZE, ItemTooltip.SUB_SIZE, ItemTooltip.DESC_SIZE, ItemTooltip.BODY_SIZE, ItemTooltip.FOOT_SIZE], [24, 18, 16, 20, 18], "字号层级：名字、分类、背景、正文、脚注")
	t.eq(HoverTip.MAX_WIDTH, 360.0, "定稿宽 360")
	var name_at := head.find(Names.of_item(knife))
	t.check(name_at >= 0 and not head.contains(ItemTooltip.rarity_name(knife.def.rarity)), "名字在最前；不写稀有度（作者 12-05：边框和名字颜色已经说明）")
	# 417（作者 11-28 选 B）：武器句换成「战斗」小节 —— 伤害 / 攻击速度 / 耐力（每次）/ 每秒伤害，两列
	var fight := Glossary.strip_bbcode(String(full.get("fight", "")))
	t.check(fight.contains("暴击伤害") and fight.contains("160%") and not body.contains("暴击伤害"), "匕首的固有暴击倍率在战斗表内展示一次")
	t.eq(Glossary.strip_bbcode(ItemTooltip.fight_rows({"period": 0.6})[0][1]), "1.67", "攻击速度仅显示数值")
	var speed_row: String = ItemTooltip.fight_rows({"period": 0.5}, {"period": 0.6})[0][1]
	t.check(speed_row.contains("[color=#ffffff]1.67[/color] [color=#aaca91]+0.33[/color]"), "攻速加成按倒数之差显示")
	for word in ["伤害", "攻击速度", "1.67", "耐力", "每次"]:
		t.check(fight.contains(word), "战斗小节有「%s」（%s）" % [word, fight])
	t.check(String(full.headline).contains("每秒伤害") and not fight.contains("每秒伤害"), "主读数独占头部右栏")
	t.check(String(full.get("fight", "")).contains("[table=2]"), "战斗小节是两列")
	t.check(Glossary.strip_bbcode(String(full.get("fight_title", ""))) == "战斗", "小节标题「战斗」")
	t.check(not Glossary.strip_bbcode(body).contains("秒造成"), "正文不再写武器句")
	t.check(not full.has("shape_def"), "头部不画形状缩略图（作者 12-03 去掉）")
	var all := Glossary.strip_bbcode(String(full["text"]))
	for word in ["周期", "DPS", "格　", " 格"]:
		t.check(not all.contains(word), "不写「%s」" % word.strip_edges())
	t.eq(foot.count("[img="), 2, "脚注两个图标（金币、秤砣）")
	t.check(foot.contains("coin.png") and foot.contains("weight.png"), "金币与秤砣")
	t.eq(head.count("[outline_size=%d]" % UiTheme.OUTLINE_SIZE), 1, "头里只有名字描边")
	t.check(not body.contains("[outline_size=") and not foot.contains("[outline_size="), "正文、脚注不描边")
	t.check(body == "" or body.begins_with("[font_size=%d][color=@tip_fg]" % ItemTooltip.BODY_SIZE), "正文白（tip_fg）")
	t.check(foot.contains("[color=@tip_meta]"), "脚注 tip_meta")
	t.check(head.contains("[url=term:tag:weapon][img=%d]" % ItemTooltip.TAG_ICON_SIZE), "193 补充三：副行的标签是图标，链到词条")
	var described := knife.def.duplicate() as ItemDef
	described.description = "旧铁铸成。"
	var with_desc := ItemTooltip.describe_full(ItemInstance.create(described))
	t.check(not String(with_desc.head).contains(described.description) and String(with_desc.body).contains("[i][color=@tip_desc]" + described.description), "背景说明排在头部之后")
	t.check(String(with_desc.text).find(described.description) > String(with_desc.text).find(String(with_desc.fight)), "先读战斗数据，再读背景说明")


static func run_keywords(t: TestCase) -> void:
	t.begin("170 · 关键词：词条是 [url=term:<id>][u]…；terms 是 {id: {name, text}}；标签名不弹的不带下划线")
	var db := _db()
	var bow := ItemInstance.create(db.get_def(&"poison_arrows"))
	var full := ItemTooltip.describe_full(bow)
	var terms: Dictionary = full["terms"]
	t.check(not terms.is_empty(), "有词条（%s）" % str(terms.keys()))
	for id in terms:
		var e: Dictionary = terms[id]
		t.check(e.has("name") and e.has("text"), "「%s」有名字与说明" % id)
		t.check(String(full["text"]).contains("[url=term:%s]" % id), "「%s」在文字里是关键词链接" % id)
	t.check(String(full["text"]).contains("[u]"), "关键词有下划线")


static func run_italic_theme(t: TestCase) -> void:
	t.begin("170 · 主题：富文本的斜体是正文字体斜切；悬浮窗底是深底（385：深石板黄铜边，tone: dark）")
	var th := UiTheme.build()
	var it := th.get_font("italics_font", "RichTextLabel")
	t.check(it is FontVariation and absf((it as FontVariation).variation_transform.x.y - UiTheme.ITALIC_SLANT) < 0.001, "斜体 = 斜切 %.1f" % UiTheme.ITALIC_SLANT)
	t.eq(UiTheme.tone_of(UiTheme.PANEL_TOOLTIP), UiTheme.TONE_DARK, "悬浮窗是深底")
	# 385（作者定局内石刻）：换一张深石板黄铜边的九宫格
	t.not_null(UiTheme.art(UiTheme.ART_STONE_TIP), "石刻悬浮窗图在")
	t.eq(String(UiTheme.art_meta(UiTheme.ART_STONE_TIP).get("tone", "")), "dark", "json 写了 tone: dark")
	var box := th.get_stylebox("panel", UiTheme.PANEL_TOOLTIP)
	t.check(box is StyleBoxTexture and (box as StyleBoxTexture).texture == UiTheme.art_cached(UiTheme.ART_STONE_TIP), "悬浮窗底是深石板")
	for c in ["tip_fg", "tip_meta", "tip_desc"]:
		t.check((UiPalette.text_colors()["styles"] as Dictionary).has(c), "字色模板有 %s" % c)


static func run_ring(t: TestCase) -> void:
	t.begin("170 · 钉住进度线：从左上角起顺时针沿外框走 —— 走到四分之一周长在上边，一半到右下角，走满回到起点")
	var r := Rect2(Vector2.ZERO, Vector2(100, 50))
	t.eq(HoverTip.ring_points(r, 0.0).size(), 2, "起点")
	var q := HoverTip.ring_points(r, 1.0 / 6.0)     # 周长 300，走 50：在上边中点
	t.check(q[q.size() - 1].distance_to(Vector2(50, 0)) < 0.01, "先沿上边往右")
	var half := HoverTip.ring_points(r, 0.5)
	t.check(half[half.size() - 1].distance_to(Vector2(100, 50)) < 0.01, "一半到右下角（顺时针）")
	var full := HoverTip.ring_points(r, 1.0)
	t.check(full[full.size() - 1].distance_to(Vector2.ZERO) < 0.01, "走满回到左上角")


static func run_dial(t: TestCase) -> void:
	t.begin("464 · 小环：四个角各在哪；右上有收藏丝带让到铜杆左边；左边两角压在框角、右边两角收进窗里")
	var w := Vector2(400, 300)
	t.eq(HoverTip.dial_center(w, 0), Vector2.ONE * HoverTip.DIAL_CORNER_INSET, "左上压框角")
	t.eq(HoverTip.dial_center(w, 1), Vector2(w.x - HoverTip.DIAL_INSET, HoverTip.DIAL_INSET), "右上（没丝带）")
	t.check(HoverTip.dial_center(w, 1, true).x + HoverTip.DIAL_R <= w.x - HoverTip.FAV_HIT_RIGHT, "右上有丝带：整个环在旗面点击区左边")
	t.eq(HoverTip.dial_center(w, 2), w - Vector2.ONE * HoverTip.DIAL_INSET, "右下收进窗里")
	t.eq(HoverTip.dial_center(w, 3), Vector2(HoverTip.DIAL_CORNER_INSET, w.y - HoverTip.DIAL_CORNER_INSET), "左下压框角")
	t.check(HoverTip.dial_corner >= 0 and HoverTip.dial_corner <= 3, "定下的角是四角之一")
	var tw := HoverTip.TipWindow.new(HoverTip.MAX_WIDTH)
	tw.pin_pop = 0.2
	tw.pop_pin()
	t.eq(tw.pin_pop, 1.0, "不在树里钉住：小图钉直接到位")
	tw.free()


static func frame_pin(t: TestCase, root: Window) -> void:
	t.begin("170 · 固定式悬浮窗：离开道具当场收、移进窗也收（作者 10-27）；停在道具上 0.5 + 0.6 秒钉住、中途移开归零；钉住后关键词停 0.25 秒开子窗（封顶 3 层）；Esc / 点外面 / 离开当场收（作者 11-27）")
	var db := _db()
	var host := Control.new()
	host.size = Vector2(1600, 900)
	root.add_child(host)
	var board := GridInventory.new(Vector2i(4, 3), 1)
	var arrows := ItemInstance.create(db.get_def(&"poison_arrows"))
	board.place(arrows, Vector2i(0, 0), 0)
	var view := InventoryView.new()
	view.inventory = board
	view.position = Vector2(20, 20)
	view.size = Vector2(board.size) * InventoryView.CELL
	host.add_child(view)
	var tip := HoverTip.new()
	host.add_child(tip)
	tip.watch(view)
	var mm := InputEventMouseMotion.new()
	mm.position = Vector2(24, 24)
	view.gui_input.emit(mm)
	t.check(tip.is_showing(), "停在道具上：出现")
	t.eq(tip._panel.frame_rarity, arrows.rarity(), "实际浮窗按道具实例的稀有度取边框")
	var seed_item := ItemInstance.create(db.get_def(&"moonherb_seed"))
	var spring := ItemInstance.create(db.get_def(&"spare_mainspring"))
	t.check(seed_item.def.tags != spring.def.tags and seed_item.rarity() == spring.rarity(), "同档跨标签样本")
	for sample in [seed_item, spring]:
		tip._panel.set_item(ItemTooltip.describe_full(sample))
		t.eq(tip._panel.frame_rarity, seed_item.rarity(), "同档共用边框")
		var name := Names.of_item(sample)
		t.check(tip._panel.title_inset.visible and tip._panel.nameplate.get_parsed_text().contains(name), "铭牌显示当前道具名")
		t.check(not tip._panel.head.get_parsed_text().contains(name), "副行不重复道具名")
	tip._panel.set_text("词条")
	t.check(not tip._panel.title_inset.visible, "同一窗口切换到词条时收起铭牌")
	tip._panel.set_item(ItemTooltip.describe_full(arrows))
	var inside := tip._panel.global_position + tip._panel.size * 0.5
	var outside := Vector2(5, 880)
	var src := view.get_global_position() + mm.position
	# 作者 10-27：没钉住时离开道具当场收（移到空格）
	var empty := InputEventMouseMotion.new()
	empty.position = Vector2(200, 160)
	view.gui_input.emit(empty)
	t.check(not tip.is_showing(), "离开道具：当场收")
	# 移进悬浮窗也收（没钉住时窗不算源）
	view.gui_input.emit(mm)
	inside = tip._panel.global_position + tip._panel.size * 0.5
	tip.tick(0.05, inside)
	t.check(not tip.is_showing(), "移进没钉住的悬浮窗：照样收")
	# 钉住：停在道具上，中途移开就收、重新来
	view.gui_input.emit(mm)
	tip.tick(0.4, src)
	t.check(tip.is_showing() and not tip.is_pinned(), "停了 0.4 秒：还没钉")
	tip.tick(0.3, src)
	tip.tick(0.41 + HoverTip.PIN_DELAY_SEC, src)
	t.check(tip.is_pinned(), "停满 0.5 + 0.6 秒：钉住（193 先等半秒）")
	inside = tip._panel.global_position + tip._panel.size * 0.5
	# 关键词开子窗
	var terms: Dictionary = tip._panel.terms
	t.check(not terms.is_empty(), "主窗有词条")
	var first := String(terms.keys()[0])
	tip._panel.hover("term:" + first)
	tip.tick(0.1, inside)
	t.eq(tip.windows().size(), 1, "停 0.1 秒：还没开子窗")
	tip.tick(0.2, inside)
	t.eq(tip.windows().size(), 2, "停满 0.25 秒：开子窗")
	var child: HoverTip.TipWindow = tip.windows()[1]
	t.check(child.text().contains(String(terms[first]["name"])), "子窗写的是这个词条（%s）" % first)
	t.check(child.position.x >= tip._panel.position.x + tip._panel.size.x - 0.5 or child.position.y >= tip._panel.position.y + tip._panel.size.y - 0.5, "子窗挨着主窗外沿")
	# 子窗钉住（停在开它的词上）、再开、封顶
	tip.tick(0.61 + HoverTip.PIN_DELAY_SEC, inside)
	t.check(child.pinned, "子窗也能钉（停在开它的词上）")
	child.terms["probe"] = {"name": "探针", "text": "说明"}
	var grand := tip.open_child(child, "term:probe")
	t.not_null(grand, "子窗还能开子窗")
	if grand != null:
		tip.pin(grand)
		grand.terms["probe2"] = {"name": "探针二", "text": "说明"}
		t.check(tip.open_child(grand, "term:probe2") == null, "第 4 层开不出来（封顶 %d）" % HoverTip.MAX_DEPTH)
		tip._panel.body.meta_clicked.emit("term:" + first)
		t.check(tip.windows().size() == 3 and grand.pinned, "重复点击保留已钉住的下级窗")
	tip._panel.terms["other"] = {"name": "另一个词", "text": "说明"}
	tip._panel.body.meta_clicked.emit("term:other")
	t.check(tip.windows().size() == 2 and tip.windows()[1].pinned and tip.windows()[1].origin_term == "term:other", "点击新词立即换窗并钉住")
	tip._panel.hover("")
	tip.tick(0.01, inside)
	t.eq(tip.windows().size(), 2, "离开词仍保留子窗")
	var preview := tip.open_child(tip._panel, "term:" + first)
	tip._panel.body.meta_clicked.emit("term:" + first)
	t.check(preview.pinned and tip.windows()[1] == preview, "点击已有预览立即钉住")
	# 作者 2026-11-27：贴着道具摆的窗，离开道具与整串窗当场收（不再等 0.4 秒）
	tip.tick(0.01, outside)
	t.check(not tip.is_showing(), "离开道具与窗：当场整串收掉")
	# Esc
	view.gui_input.emit(mm)
	tip.tick(0.7 + HoverTip.PIN_DELAY_SEC, src)
	inside = tip._panel.global_position + tip._panel.size * 0.5
	t.check(tip.is_pinned(), "又钉住")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	tip._input(esc)
	t.check(not tip.is_showing(), "Esc 收掉")
	# 点外面（开始拖拽也是先点下去）
	view.gui_input.emit(mm)
	tip.tick(0.7 + HoverTip.PIN_DELAY_SEC, src)
	inside = tip._panel.global_position + tip._panel.size * 0.5
	tip.click_at(inside)
	t.check(tip.is_showing(), "点在窗里：不收")
	tip.click_at(outside)
	t.check(not tip.is_showing(), "点窗外：收掉")
	# 出视图（鼠标事件）：没钉住当场收
	view.gui_input.emit(mm)
	view.mouse_exited.emit()
	t.check(not tip.is_showing(), "出视图：当场收")
	host.queue_free()


## 作者 10-26：道具悬浮窗贴着被指那件的外框摆，不贴鼠标。作者 11-28：哪一边看鼠标落在哪半屏 —— 左半屏出在右边、右半屏出在左边，上半屏往下、下半屏往上
static func run_beside_rect(t: TestCase) -> void:
	t.begin("作者 11-28 · 悬浮窗按鼠标所在半屏贴物品外框：左半屏右边、右半屏左边；上半屏顶对齐往下、下半屏底对齐往上；都在屏内")
	var screen := Rect2(0, 0, 1600, 1000)
	var s := Vector2(360, 300)
	var item := Rect2(400, 300, 120, 60)
	var m := item.get_center()
	t.eq(HoverTip.beside_rect(item, s, screen, m), Vector2(item.end.x + HoverTip.ANCHOR_GAP, 300), "左上半屏：贴右沿，顶对齐往下")
	var right := Rect2(1000, 300, 120, 60)
	t.eq(HoverTip.beside_rect(right, s, screen, right.get_center()), Vector2(1000 - 360 - HoverTip.ANCHOR_GAP, 300), "右半屏：贴左沿（右边其实放得下也出在左边）")
	var low := Rect2(400, 700, 120, 60)
	t.eq(HoverTip.beside_rect(low, s, screen, low.get_center()), Vector2(low.end.x + HoverTip.ANCHOR_GAP, 760 - 300), "下半屏：底对齐往上")
	var wide := Rect2(200, 100, 1200, 60)     # 宽到左右都放不下：夹回屏里
	var p0 := HoverTip.beside_rect(wide, s, screen, Vector2(300, 130))
	t.check(screen.encloses(Rect2(p0, s)), "放不下那边：夹回屏内（%s）" % p0)
	var bottom_right := Rect2(1400, 900, 120, 60)
	var p := HoverTip.beside_rect(bottom_right, s, screen, bottom_right.get_center())
	t.check(screen.encloses(Rect2(p, s)), "靠右下角的物品：窗夹回屏内（%s）" % p)
	t.check(not Rect2(p, s).intersects(bottom_right), "也不压着物品")


static func frame_anchor_item(t: TestCase, root: Window) -> void:
	t.begin("作者 10-26 · 棋盘上停在道具上：窗贴着这件的外框，鼠标停在这件的哪一格都一样")
	var db := _db()
	var host := Control.new()
	host.size = Vector2(1600, 900)
	root.add_child(host)
	var board := GridInventory.new(Vector2i(4, 3), 1)
	var arrows := ItemInstance.create(db.get_def(&"poison_arrows"))
	board.place(arrows, Vector2i(1, 0), 0)
	var view := InventoryView.new()
	view.inventory = board
	view.position = Vector2(20, 20)
	view.size = Vector2(board.size) * InventoryView.CELL
	host.add_child(view)
	var tip := HoverTip.new()
	host.add_child(tip)
	tip.watch(view)
	var r := view.item_rect(arrows.uid)
	t.eq(r.position, view.cell_origin_px(Vector2i(1, 0)), "外框从落点那格起")
	var mm := InputEventMouseMotion.new()
	mm.position = r.position + Vector2(4, 4)
	view.gui_input.emit(mm)
	t.check(tip.is_showing(), "出现")
	tip._refit()
	var at1 := tip._panel.global_position
	t.eq(at1, Vector2(view.global_position.x + r.end.x + HoverTip.ANCHOR_GAP, view.global_position.y + r.position.y), "贴着这件的右沿、顶对齐（不是鼠标边上）")
	tip.hide_tip()
	mm.position = r.end - Vector2(4, 4)
	view.gui_input.emit(mm)
	tip._refit()
	t.eq(tip._panel.global_position, at1, "鼠标换到这件的另一角：窗不动")
	host.queue_free()


static func frame_flush_hand_off(t: TestCase, root: Window) -> void:
	t.begin("作者 2026-11-27 · 钉住的道具窗：紧贴道具外框、子窗紧贴主窗，鼠标从道具挪进窗一路不落空；在道具外框里（异形凹处）也不收；离开当场收")
	var db := _db()
	var host := Control.new()
	host.size = Vector2(1600, 900)
	root.add_child(host)
	var board := GridInventory.new(Vector2i(4, 3), 1)
	var arrows := ItemInstance.create(db.get_def(&"poison_arrows"))
	board.place(arrows, Vector2i(0, 0), 0)
	var view := InventoryView.new()
	view.inventory = board
	view.position = Vector2(20, 20)
	view.size = Vector2(board.size) * InventoryView.CELL
	host.add_child(view)
	var tip := HoverTip.new()
	host.add_child(tip)
	tip.watch(view)
	t.eq(HoverTip.ANCHOR_GAP, 0.0, "主窗与道具之间不留缝")
	t.eq(HoverTip.CHILD_GAP, 0.0, "子窗与父窗之间不留缝")
	var r := view.item_rect(arrows.uid)
	var mm := InputEventMouseMotion.new()
	mm.position = r.position + Vector2(4, 4)
	view.gui_input.emit(mm)
	tip._refit()
	tip.pin(tip._panel)
	var item_g := view.get_global_transform() * r
	var win := tip._panel.global_rect()
	t.check(is_equal_approx(win.position.x, item_g.end.x), "窗左沿 = 道具右沿")
	# 从道具中间一路横着挪进窗：每一步都在道具或窗里，窗不收
	var y := item_g.position.y + 4.0
	var x := item_g.position.x + 4.0
	var ok := true
	while x < win.position.x + 20.0:
		tip.tick(0.05, Vector2(x, y))
		if not tip.is_showing():
			ok = false
			break
		x += 1.0
	t.check(ok, "鼠标从道具横挪进窗：一路不收")
	# 道具外框里但不在道具的格上（异形凹处）：也算在源上
	tip._on_source = false
	tip.tick(0.05, item_g.get_center())
	t.check(tip.is_showing(), "道具外框里：不收")
	# 子窗紧贴
	tip._panel.terms["probe"] = {"name": "探针", "text": "说明"}
	var child := tip.open_child(tip._panel, "term:probe")
	t.not_null(child, "开出子窗")
	if child != null:
		tip.pin(child)
		var cr := child.global_rect()
		var pr := tip._panel.global_rect()
		t.check(is_equal_approx(cr.position.x, pr.end.x) or is_equal_approx(cr.position.y, pr.end.y), "子窗贴着父窗的右沿或下沿")
		tip.tick(0.05, cr.get_center())
		t.check(tip.is_showing(), "在子窗里：不收")
	tip.tick(0.01, Vector2(5, 880))
	t.check(not tip.is_showing(), "离开道具与所有窗：当场收")
	host.queue_free()


static func run_nameplate_width(t: TestCase) -> void:
	t.begin("六档铭牌随名字增长，花边整段重复、不拉伸、居中")
	var frame := preload("res://ui/inventory/inscription_frame.gd").new()
	for tier in frame.ART.size():
		for width in [424.0, 435.0, 470.0]:
			var size := Vector2(width, 220)
			frame.layout(tier, size, 45, 40)
			var short_scale := frame.target_x[1] / frame.source_x[1]
			frame.layout(tier, size, 100, 40)
			var scale := frame.target_x[1] / frame.source_x[1]
			t.check(is_equal_approx(scale, short_scale), "第 %d 档名字变长不改变花边比例" % tier)
			t.check(frame.target_x[4] - frame.target_x[3] >= 100 + 2 * frame.TITLE_PADDING - 0.01, "第 %d 档铭牌让出名字" % tier)
			t.check(is_equal_approx(frame.target_x[2] + frame.target_x[5], size.x), "第 %d 档水平居中" % tier)
			# 顶边、底边：画出来的长度 = 整数段 × 原画周期 × 同一比例
			if frame.top_fold.w > 0:
				t.check(is_equal_approx(frame._rail_target - frame._rail_start_target, frame.top_fold.w * frame.top_fold.z / 2 * scale), "第 %d 档顶边整段重复" % tier)
			t.check(frame.foot_fold.w >= 1 and is_equal_approx(frame._foot_target - frame._foot_start_target, frame.foot_fold.w * frame.foot_fold.z / 2 * scale), "第 %d 档底边整段重复" % tier)
			t.check(is_equal_approx(frame._foot_target + (frame.source_x[7] / 2 - frame._foot_fold_end) * scale, size.x / 2), "第 %d 档底边两半正好拼满" % tier)
		var wide := Vector2(440, 220)
		frame.layout(tier, wide, 240, 76)
		t.check(frame.target_x[2] > frame.target_x[1], "第 %d 档换行后保留连续横边" % tier)
		t.check(frame.target_x[4] - frame.target_x[3] >= 249.9, "第 %d 档端饰让出最长一行及内边距" % tier)
		for header_height in [48.0, 76.0, 108.0]:
			frame.layout(tier, wide, 240, header_height)
			var scale := frame.target_x[1] / frame.source_x[1]
			t.check(is_equal_approx(frame.target_y[1], frame.source_y[1] * scale), "铭牌上沿保持原画厚度")
			t.check(is_equal_approx(frame.target_y[2], header_height - (frame.source_y[3] - frame.source_y[2]) * scale), "增加行数只扩展文字区")
			var start := Vector2(frame.source_x[2], frame.source_y[1])
			var end := Vector2(frame.source_x[3], frame.source_y[2])
			var diagonal := frame._project(end) - frame._project(start)
			var original := end - start
			t.check(is_equal_approx(diagonal.x / original.x, diagonal.y / original.y), "第 %d 档原画端饰保持宽高比" % tier)
			var mid_x := frame.source_x[7] * 0.5
			var finish_x := lerpf(end.x, mid_x, 0.5)
			var quarter := Vector2(lerpf(end.x, finish_x, 0.25), start.y)
			var rise := frame._project(Vector2(end.x, start.y)).y - frame.target_y[1]
			if rise > 1:
				var progress := (frame._project(Vector2(end.x, start.y)).y - frame._project(quarter).y) / rise
				t.check(progress > 0.10 and progress < 0.20, "第 %d 档曲线在接头处平缓起弯" % tier)
		# 侧边：窗高补上 height_slack 后，竖向正好整段重复
		for height in [240.0, 313.0, 655.0]:
			frame.layout(tier, Vector2(424, height), 120, 48)
			frame.layout(tier, Vector2(424, height + frame.height_slack), 120, 48)
			t.check(frame.height_slack < 0.01 or frame.height_slack > frame.SIDE_REPEAT[tier].y * frame.target_x[1] / frame.source_x[1] / 2 - 0.01, "第 %d 档补高后侧边整段重复" % tier)


static func frame_pinned_stats(t: TestCase, root: Window) -> void:
	t.begin("钉住后比较同品质匕首的独立读数与磨刀石加成")
	var db := _db()
	var knife := ItemInstance.create(db.get_def(&"knife"))
	var board := GridInventory.new(Vector2i(4, 4), 1, false)
	board.place(knife, Vector2i(1, 0), 0)
	board.place(ItemInstance.create(db.get_def(&"whetstone")), Vector2i.ZERO, 0)
	var tip := HoverTip.new()
	root.add_child(tip)
	var full := ItemTooltip.describe_full(knife, board)
	tip.show_item(full, Vector2(30, 30))
	t.check(not tip._panel.fight_body.text.contains("#aaca91"), "普通悬浮只显示当前值")
	tip.pin(tip._panel)
	var detail := tip._panel.fight_body.text
	t.check(detail.contains("[color=#ffffff]4.2[/color] [color=#aaca91]+1.1[/color]"), "伤害拆成基础 4.2、加成 +1.1")
	t.check(not detail.contains("7.1"), "每秒伤害只在标题大字里显示，战表不再重复")
	t.eq(detail.count("#aaca91"), 1, "只有变化的伤害一行有加成")
	tip.show_item(full, Vector2(30, 30))
	t.check(not tip._panel.fight_body.text.contains("#aaca91"), "重新悬浮收回明细")
	tip.free()


static func frame_honor_promotion(t: TestCase, root: Window) -> void:
	t.begin("军功牌普通、固定、晋升与满阶")
	var db := _db()
	var pin := ItemInstance.create(db.get_def(&"legion_phalera"))
	var tip := HoverTip.new()
	root.add_child(tip)
	tip.show_item(ItemTooltip.describe_full(pin), Vector2(30, 30))
	t.check(tip._panel.honor_box.visible and not tip._panel.body.text.contains("桂冠"), "铜牌只预览银阶")
	tip.pin(tip._panel)
	t.check(tip._panel.body.text.contains("升阶路线") and tip._panel.body.text.contains("桂冠"), "固定后展开全部阶级")
	GrowthProfile.add_honor(pin, 4)
	tip._panel.set_item(ItemTooltip.describe_full(pin))
	t.check(tip._panel.body.text.contains("+5% → +10%") and tip._panel.body.text.contains("升阶路线"), "固定时刷新银阶，展示当前与金阶收益")
	GrowthProfile.add_honor(pin, 21)
	tip.show_item(ItemTooltip.describe_full(pin), Vector2(30, 30))
	t.check(tip._panel.body.text.contains("最高阶收益") and not tip._panel.honor_remaining.visible, "桂冠满阶显示最终收益")
	t.eq(tip._panel.honor_progress.value, 1.0, "满阶进度条填满")
	tip.show_item(ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"knife"))), Vector2.ZERO)
	t.check(not tip._panel.honor_box.visible and tip._panel.honor_route.is_empty(), "切换道具清空晋升信息")
	tip.free()


## 作者 12-30 夜查：没钉住的长说明也不许伸出屏幕；只滚中间，名字、价格、重量一直在
static func wait_long_item_fits_screen(t: TestCase, root: Window) -> void:
	t.begin("长说明不伸出屏幕")
	t.hold()
	var db := _db()
	var host := Control.new()     # 窗要按真的视口算，单开一个
	var port := SubViewport.new()
	port.size = Vector2i(1777, 1000)
	root.add_child(port)
	port.add_child(host)
	var tip := HoverTip.new()
	host.add_child(tip)
	tip.set_process(false)
	var bow := ItemInstance.create(db.get_def(&"thunder_heavy_crossbow"))
	bow.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "rolls": [{"id": "flat", "value": 1}, {"id": "edge", "value": 2}, {"id": "room", "value": 2}]}
	var full := ItemTooltip.describe_full(bow)
	full["body"] = String(full["body"]) + "\n一行".repeat(12)
	tip.show_item(full, Vector2(100, 900))
	for i in 5:
		await root.get_tree().process_frame
	var w := tip._panel
	t.check(w.scrolls() and not w.pinned, "没钉住就已经能滚")
	t.check(w.position.y >= 0.0 and w.position.y + w.size.y <= 1000.5, "整扇窗在屏里（%.0f + %.0f）" % [w.position.y, w.size.y])
	t.check(w.scroll.get_global_rect().end.y <= w.foot_row.get_global_rect().position.y, "价格、重量在滚动区下面，没被盖住")
	tip.pin(w)
	for i in 5:
		await root.get_tree().process_frame
	t.check(w.position.y + w.size.y <= 1000.5, "钉住后也在屏里")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.position = w.body.get_global_rect().get_center().min(w.scroll.get_global_rect().end - Vector2(40, 10))
	port.push_input(wheel)
	await root.get_tree().process_frame
	t.check(w.scroll.scroll_vertical > 0, "鼠标滚轮滚得动")
	tip.hide_tip()
	tip.show_item(ItemTooltip.describe_full(ItemInstance.create(db.get_def(&"knife"))), Vector2(100, 100))
	for i in 3:
		await root.get_tree().process_frame
	t.check(not w.scrolls() and is_equal_approx(w.scroll.size.y, w.main.size.y), "换成短的：照内容高，不滚")
	port.free()
	t.release()
