## 467（作者 12-07）：百科编辑器 —— 新建一页 → 存盘（JSON + .tres，同分类先后补齐）→ 正文插图（作者选 A：任意位置）→ 预览 → 删页（连图一起、先后补回）。
## 百科屏把 `{img:名字}` 画成图；单独打开时窗口放开；字体子集没有的字列出来
extends RefCounted

const SCENE := "res://ui/help_editor/help_editor.tscn"
const PROBE := "zz_help_probe"
const CAT := "meta"


static func _snapshot() -> Dictionary:
	var out := {}
	for id in ContentPaths.ids_in(ContentPaths.dirs_of("help_pages")[0]):
		out[id] = FileAccess.get_file_as_string(ContentPaths.authoring_file("help_pages", id))
	return out


static func run_inline_images(t: TestCase) -> void:
	t.begin("467 · 正文插图记号：认得出名字、找得到图就换成 [img]、找不到整行去掉、搜索时剥掉")
	var body := "第一段\n{img:altar_camp}\n第二段 {img:zz_none}"
	t.eq(HelpPageDef.image_names(body), ["altar_camp", "zz_none"] as Array[String], "两张图的名字")
	var out := HelpPageDef.expand_images(body, 300, "zh")
	t.check(out.contains("[img width=300]res://assets/help/shots/zh/altar_camp.png[/img]"), "有的图换成 BBCode 图（%s）" % out)
	t.check(not out.contains("{img:"), "没有的图不留记号")
	t.eq(HelpPageDef.strip_images(body), "第一段\n\n第二段 ", "剥掉记号")
	t.eq(HelpPageDef.image_path("altar_camp", "en"), "res://assets/help/shots/en/altar_camp.png", "英文有自己的图")
	t.eq(HelpPageDef.image_path("zz_none", "en"), "res://assets/help/shots/zh/zz_none.png", "英文没有就用中文的")
	var report := ImportReport.new()
	ContentImporter.import_help_page({"id": "zz_x", "display_name": "x", "category": "flow", "text": "a\n{img:zz_none}"}, ContentImporter.Context.new(), report)
	t.check(not report.ok() and report.to_text().contains("zz_none"), "导入器：插的图不在要报错")
	t.eq(StandaloneEditor.missing_glyphs("abc 护甲"), "", "字集里有的字不报")
	t.eq(StandaloneEditor.missing_glyphs("𠀀𠀀"), "𠀀", "字集里没有的字列出来（去重）")


static func frame_help_editor(t: TestCase, root: Window) -> void:
	t.begin("467 · 百科编辑器：新建 / 存盘 / 先后补齐 / 插图 / 预览 / 删页")
	var before := _snapshot()
	var ed = (load(SCENE) as PackedScene).instantiate()
	ed.auto_import = false
	root.add_child(ed)
	t.check(ed.def() != null, "打开就有一页在编")
	ed._new_entry()
	var def: HelpPageDef = ed.def()
	ed._id_edit.text_changed.emit(PROBE)
	ed._name_edit.text_changed.emit("探针页")
	ed._category.select(HelpPageDef.CATEGORIES.find(CAT))
	ed._category.item_selected.emit(HelpPageDef.CATEGORIES.find(CAT))
	ed._order.value = 0
	ed._text_zh.text = "探针正文 {b}加粗{/b}"
	ed._text_zh.text_changed.emit()
	t.check(String(def.id) == PROBE and String(def.category) == CAT and def.order == 0, "字段进定义")
	t.check(ed.preview_text().contains("探针正文"), "预览有正文（%s）" % ed.preview_text())
	# 插图：在临时目录造一张图
	var img := Image.create(1600, 400, false, Image.FORMAT_RGB8)
	img.fill(Color(0.3, 0.5, 0.7))
	var src := ProjectSettings.globalize_path("user://zz_help_probe_src.png")
	img.save_png(src)
	ed._text_zh.set_caret_line(0)
	var name: String = ed.add_image_file(src, "inline")
	t.eq(name, PROBE + "_1", "图按页 id 起名")
	var dst := "%szh/%s.png" % [HelpPageDef.SHOT_DIR, name]
	t.check(FileAccess.file_exists(dst), "图复制进仓库")
	var copied := Image.load_from_file(ProjectSettings.globalize_path(dst))
	t.check(copied != null and copied.get_width() == ed.MAX_IMAGE_WIDTH, "太宽的缩到上限")
	t.check(def.text.contains("\n{img:%s}" % name), "正文光标那一行下面插了一行图（%s）" % def.text)
	t.check(ed._validate().ok(), "校验过（%s）" % ed._validate().to_text())
	t.check(ed._save(), "存上了")
	t.check(FileAccess.file_exists(ContentPaths.authoring_file("help_pages", PROBE)), "JSON")
	t.check(FileAccess.file_exists(ContentPaths.asset_file("help_pages", PROBE)), ".tres")
	var orders: Array[int] = []
	var first := ""
	for p in ed._pages_in(CAT):
		orders.append(int(p.get("order", 0)))
		if int(p.get("order", 0)) == 0:
			first = String(p["id"])
	var want: Array[int] = []
	for i in orders.size():
		want.append(i)
	t.eq(orders, want, "同分类先后补齐成 0、1、2……")
	t.eq(first, PROBE, "探针页排在它写的第 0 位")
	t.check(ed._touched.has(ContentPaths.authoring_file("help_pages", PROBE)) and ed._touched.has(dst), "同步清单里有这一页和新图")
	# 补充三：列表按分类分组、能搜；全部页查找替换；上移；草稿留底与恢复；粘贴截图；挑选框
	ed._list_search.text_changed.emit("探针")
	t.check(ed._rows.has(PROBE) and ed._rows.has("") and ed._rows.size() == 2, "列表搜索：只剩分类标题和探针页（%s）" % str(ed._rows))
	ed._list_search.text_changed.emit("")
	t.check(ed._rows.size() > ed._ids.size(), "不搜时列全部页、外加分类标题")
	var hits: Array = ed.find_in_pages("探针正文")
	t.eq(hits.size(), 1, "全部页查找：只命中探针页")
	t.eq(ed.replace_in_pages("探针正文", "替换后正文"), 1, "全部页替换：改了一页")
	t.check(ed.def().text.contains("替换后正文") and String(ed.def().id) == PROBE, "当前页从盘上重读，是替换后的")
	t.check(FileAccess.get_file_as_string(ContentPaths.authoring_file("help_pages", PROBE)).contains("替换后正文"), "盘上也换了")
	ed.move_page(1)
	t.eq(ed.def().order, 1, "下移一位并存盘")
	t.eq(int(ed._page_data(PROBE).get("order", 0)), 1, "盘上第 1 位")
	ed._name_edit.text_changed.emit("探针页改")
	ed._backup_drafts()
	t.check(FileAccess.file_exists(ed._backup_file()), "没存的草稿写了一份留底")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(ed._backup_file()))
	ed._on_discard()
	t.check(not ed._drafts.has(PROBE), "放弃了")
	ed.restore_drafts(saved)
	t.check(ed._drafts.has(PROBE) and ed.def().display_name == "探针页改", "从留底恢复回来")
	ed._on_discard()
	ed._backup_drafts()
	t.check(not FileAccess.file_exists(ed._backup_file()), "没草稿了：留底删掉")
	var shot := Image.create(200, 100, false, Image.FORMAT_RGB8)
	var pasted: String = ed.paste_image(shot)
	t.eq(pasted, PROBE + "_2", "粘贴截图：存成下一张图")
	t.check(ed.def().text.contains("{img:%s}" % pasted), "插进正文")
	t.check(ed._save(), "存上")
	var picker := SearchPicker.new()
	root.add_child(picker)
	picker.open("挑", [["armor", "护甲"], ["bags", "包"]], func(_id: String): pass)
	picker._search.text = "护"
	picker._search.text_changed.emit("护")
	t.eq(picker.shown_count(), 1, "挑选框按名字筛")
	# 作者 12-07：Windows 那样的菜单栏 + 工具栏；预览能收起
	var file_menu: PopupMenu = ed._menus["文件"]
	t.check(file_menu.item_count >= 6, "文件菜单有新建、保存、另存、保存并同步……")
	t.check((ed._menus["插入"] as PopupMenu).item_count >= 4, "插入菜单：图片、页头图、引用道具、链接到页")
	t.check(ed._toolbar.get_child_count() >= 5 and ed._format_bar != null, "工具栏有常用按钮和格式按钮")
	ed.set_side_folded(true, false)
	t.check(ed.side_folded(), "预览收起来")
	ed.set_side_folded(false, false)
	t.check(not ed.side_folded(), "再展开")
	picker.queue_free()
	t.check(ed.preview_text().contains("替换后正文"), "预览走百科的渲染")
	# 删页：JSON、.tres、只有它用的图一起删；别的页的先后回到原样
	t.check(ed.delete_page(PROBE), "删掉了")
	t.check(not FileAccess.file_exists(ContentPaths.authoring_file("help_pages", PROBE)), "JSON 删了")
	t.check(not FileAccess.file_exists(ContentPaths.asset_file("help_pages", PROBE)), ".tres 删了")
	t.check(not FileAccess.file_exists(dst), "只有它用的图删了")
	t.check(not FileAccess.file_exists("%szh/%s_2.png" % [HelpPageDef.SHOT_DIR, PROBE]), "粘贴的那张也删了")
	t.eq(_snapshot(), before, "别的页的 JSON 回到原样（先后补回）")
	t.check(FileAccess.file_exists("%szh/altar_camp.png" % HelpPageDef.SHOT_DIR), "别的页用的图没动")
	ed.queue_free()
	DirAccess.remove_absolute(src)


static func frame_format_bar(t: TestCase, root: Window) -> void:
	t.begin("467 · 格式按钮：加粗 / 斜体 / 下划线 / 删除线 / 颜色包住选中的字；游戏里换成富文本")
	t.eq(TextTemplate.render("{u}下{/u}{s}删{/s}"), "[u]下[/u][s]删[/s]", "下划线、删除线记号")
	t.eq(TextTemplate.plain("{u}下{/u}{s}删{/s}{b}粗{/b}"), "下删粗", "纯文字剥掉")
	var box := TextEdit.new()
	root.add_child(box)
	box.text = "一段字"
	var bar := FormatBar.create(func() -> TextEdit: return box)
	root.add_child(bar)
	box.select(0, 1, 0, 2)
	bar.wrap("{u}", "{/u}")
	t.eq(box.text, "一{u}段{/u}字", "选中的字包上下划线")
	box.deselect()
	box.set_caret_column(box.text.length())
	bar.wrap("{c:hp}", "{/c}")
	t.eq(box.text, "一{u}段{/u}字{c:hp}{/c}", "没选中插一对")
	t.eq(box.get_caret_column(), box.text.length() - 4, "光标在中间")
	t.eq(bar.get_child_count(), 2 + FormatBar.STYLES.size() + 2, "撤销、重做、五个格式、颜色、列表（没给候选：没有引用道具 / 链接到页）")
	box.text = "甲\n乙"
	box.deselect()
	box.set_caret_line(1)
	bar.toggle_list()
	t.eq(box.text, "甲\n· 乙", "列表：光标那一行加「· 」")
	bar.toggle_list()
	t.eq(box.text, "甲\n乙", "再点一次去掉")
	t.eq(TextTemplate.render("{h}题{/h}"), "[font_size=%d][b]题[/b][/font_size]" % TextTemplate.HEADING_SIZE, "小标题")
	var help := GameFlow.load_help_pages()
	var db := ItemDatabase.new()
	db.load_dir()
	var book := Encyclopedia.build(help, db)
	if book.has_page("armor"):
		t.eq(book.expand_links("见{link:armor}。{link:zz_none}"), "见[url=armor]%s[/url]。zz_none" % String(book.page("armor")["title"]), "页链接：写标题、点了跳；不存在的页只留 id")
	var rep := ImportReport.new()
	var ctx := ContentImporter.Context.new()
	for h in help:
		ctx.register_help_page(h)
	ctx.register_help_page(ContentImporter.import_help_page({"id": "zz_l", "display_name": "x", "category": "flow", "text": "{link:zz_none}"}, ctx, rep))
	ContentImporter.validate_help_pages(ctx, rep)
	t.check(rep.to_text().contains("zz_none"), "导入器：链到不存在的页报错")
	bar.queue_free()
	box.queue_free()
