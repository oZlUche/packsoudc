## 468：百科编辑器的接口（/api/codex/...）。读写的还是 data/authoring/help_pages/*.json 和 data/help_pages/*.tres，
## 校验走游戏自己的导入器（和原来 Godot 窗口版的百科编辑器同一套规矩）
extends RefCounted

const KIND := "help_pages"
const AuthoringContextScript := preload("res://core/authoring/authoring_context.gd")
const MAX_IMAGE_WIDTH := 1360
const EncyclopediaScreenScript := preload("res://ui/game/encyclopedia_screen.gd")

var _app: Node
var _ctx: ContentImporter.Context
var _items: ItemDatabase


func _init(app: Node) -> void:
	_app = app
	_ctx = AuthoringContextScript.context()
	for h in GameFlow.load_help_pages():
		_ctx.register_help_page(h)
	_items = ItemDatabase.new()
	_items.load_dir()


func handle(_method: String, route: String, data: Dictionary) -> Variant:
	match route:
		"meta":
			return _reply(meta())
		"pages":
			return _reply({"pages": pages()})
		"validate":
			return _reply({"errors": validate(data.get("page", {}))})
		"save":
			return _reply(save(data.get("page", {})))
		"delete":
			return _reply(delete(String(data.get("id", ""))))
		"tokens":
			return _reply({"tokens": tokens(data.get("tokens", []))})
		"image":
			return _reply(image(String(data.get("data", "")), String(data.get("page", "")), String(data.get("for", "inline"))))
	return null


func _reply(d: Dictionary) -> Dictionary:
	return {"status": 200, "type": "application/json; charset=utf-8", "body": JSON.stringify(d, "", false).to_utf8_buffer()}     # 不排键：字典的先后原样回到盘上


#region 读
## 页面要的一切：分类、颜色、道具、词条、字体字集
func meta() -> Dictionary:
	var cats: Array = []
	for c in HelpPageDef.CATEGORIES:
		cats.append({"id": c, "name": String(HelpPageDef.CATEGORY_NAMES[c]["zh"]),
			"groups": (HelpPageDef.GROUPS.get(c, []) as Array).map(func(g: String) -> Dictionary: return {"id": g, "name": HelpPageDef.GROUP_NAMES[g]["zh"]})})
	var tc := UiPalette.text_colors()
	var styles := {}
	for n in TextTemplate.STYLE_NAMES:
		var s = (tc["styles"] as Dictionary).get(n)
		if s is Dictionary:
			styles[n] = "#" + ((s as Dictionary)["dark"] as Color).to_html(false)
	var rarity: Array = []
	for pair in tc["rarity"]:
		rarity.append("#" + ((pair as Dictionary)["dark"] as Color).to_html(false))
	var items: Array = []
	for id in _items.all_ids():
		var d := _items.get_def(id)
		if d != null:
			items.append({"id": String(id), "name": d.display_name, "rarity": d.rarity})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) < String(b["id"]))
	var terms: Array = Glossary.TERMS.keys()
	return {
		"categories": cats, "styles": styles, "style_order": TextTemplate.STYLE_NAMES, "rarity": rarity, "items": items, "terms": terms,
		"page": {"bg": "#" + CodexPage.TOP.to_html(false), "text": "#" + CodexPage.TEXT.to_html(false),
			"link": "#" + CodexPage.LINK.to_html(false), "edge": "#" + CodexPage.EDGE.to_html(false),
			"width": EncyclopediaScreenScript.PAGE_WIDTH, "pad": EncyclopediaScreenScript.PAPER_PAD,
			"body_size": UiTheme.RICH_BODY_SIZE, "heading_size": TextTemplate.HEADING_SIZE},
		"max_image_width": MAX_IMAGE_WIDTH,
		"charset": FileAccess.get_file_as_string(StandaloneEditor.CHARSET),
	}


## 占位符（{key:…}{zone:…} 等）在游戏里显示成什么字（版面上照这个画，悬停看记号）
func tokens(list: Array) -> Dictionary:
	var out := {}
	for t in list:
		var shown := TextTemplate.plain(String(t), {})
		if shown != String(t):
			out[String(t)] = shown
	return out


## 盘上全部页（JSON 原样）
func pages() -> Array:
	var out: Array = []
	for id in ContentPaths.ids_in(ContentPaths.dirs_of(KIND)[0]):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(KIND, id)))
		if parsed is Dictionary:
			out.append(parsed)
	return out
#endregion


#region 校验与保存
## 导入器的错 + 相关 / 链接 / 相关道具指得到（和原来百科编辑器的校验一样）
func validate(data: Dictionary) -> Array:
	var report := ImportReport.new()
	var built := ContentImporter.import_help_page(data, _ctx, report)
	if built != null:
		for i in built.related.size():
			var r := String(built.related[i])
			if r != String(built.id) and not _ctx.help_pages.has(StringName(r)) and not Glossary.TERMS.has(r):
				report.error("related[%d]" % i, "「%s」既不是百科页 id 也不是词条名" % r)
		for body in [built.text] + Array(built.texts.values()):
			for m in TextTemplate.cached_regex(HelpPageDef.LINK_PATTERN).search_all(String(body)):
				var target := m.get_string(1)
				if target != String(built.id) and not _ctx.help_pages.has(StringName(target)):
					report.error("text", "链接指到的页 %s 不存在" % target)
		for i in built.see_items.size():
			if _items.get_def(built.see_items[i]) == null:
				report.error("see_items[%d]" % i, "道具库里没有 %s" % built.see_items[i])
	var out: Array = []
	for e in report.errors:
		out.append({"path": String(e["path"]), "message": String(e["message"])})
	return out


## 有错不存；存了之后同分类的先后补齐成 0、1、2……（这一页放在它写的位置）
func save(data: Dictionary) -> Dictionary:
	var errors := validate(data)
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	var id := String(data.get("id", "")).strip_edges()
	_write_page(data)
	_renumber(id)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(KIND, id)))
	return {"ok": true, "page": saved, "pages": pages(), "touched": _touched().size()}


func _touched() -> Dictionary:
	return _app.get("touched")


## JSON 存规范化的那份（默认值不写，和导出器一致）+ `.tres`
func _write_page(data: Dictionary) -> void:
	var report := ImportReport.new()
	var built := ContentImporter.import_help_page(data, _ctx, report)
	if built == null:
		return
	var id := String(built.id)
	var file := ContentPaths.authoring_file(KIND, id)
	if ContentExporter.save(ContentExporter.dump(built), file) == OK:
		_touched()[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	if ResourceSaver.save(built, asset) == OK:
		_touched()[asset] = true
	_ctx.register_help_page(built)


func _pages_in(cat: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in pages():
		if String((p as Dictionary).get("category", "map")) == cat:
			out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var oa := int(a.get("order", 0))
		var ob := int(b.get("order", 0))
		return oa < ob if oa != ob else String(a["id"]) < String(b["id"]))
	return out


func _renumber(pinned: String) -> void:
	for cat in HelpPageDef.CATEGORIES:
		var list := _pages_in(cat)
		var ids: Array[String] = []
		var pin_at := -1
		var by_id := {}
		for p in list:
			by_id[String(p["id"])] = p
			if String(p["id"]) == pinned:
				pin_at = int(p.get("order", 0))
			else:
				ids.append(String(p["id"]))
		if pin_at >= 0:
			ids.insert(clampi(pin_at, 0, ids.size()), pinned)
		for i in ids.size():
			var d: Dictionary = by_id[ids[i]]
			if int(d.get("order", 0)) != i:
				d["order"] = i
				_write_page(d)


## 删一页：JSON、.tres、只有这一页用的图；别的页的先后补齐
func delete(id: String) -> Dictionary:
	var file := ContentPaths.authoring_file(KIND, id)
	if id == "" or not FileAccess.file_exists(file):
		return {"ok": false, "text": "没有这一页"}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
	var mine: Array[String] = images_of(parsed) if parsed is Dictionary else []
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_touched()[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	if FileAccess.file_exists(asset):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(asset))
		_touched()[asset] = true
	var used := {}
	for p in pages():
		for n in images_of(p):
			used[n] = true
	for n in mine:
		if used.has(n):
			continue
		for lang in ["zh", "en"]:
			var img := "%s%s/%s.png" % [HelpPageDef.SHOT_DIR, lang, n]
			for f in [img, img + ".import"]:
				if FileAccess.file_exists(f):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
					_touched()[f] = true
	_ctx.help_pages.erase(StringName(id))
	_renumber("")
	return {"ok": true, "pages": pages(), "touched": _touched().size()}
#endregion


#region 图
## 这一页用到的图（页头 + 正文，中英）
static func images_of(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s in data.get("shots", []):
		out.append(String(s))
	var bodies: Array = [String(data.get("text", ""))]
	bodies.append_array((data.get("texts", {}) as Dictionary).values())
	for b in bodies:
		for n in HelpPageDef.image_names(String(b)):
			if not out.has(n):
				out.append(n)
	return out


## 贴进来 / 拖进来的图（base64；png / jpg / webp）：太宽缩到 [constant MAX_IMAGE_WIDTH]，存成 `<页 id>_<n>.png`
func image(b64: String, page_id: String, _for_what: String) -> Dictionary:
	var comma := b64.find(",")
	if b64.begins_with("data:") and comma > 0:
		b64 = b64.substr(comma + 1)
	var bytes := Marshalls.base64_to_raw(b64)
	var img := Image.new()
	var err := img.load_png_from_buffer(bytes)
	if err != OK:
		err = img.load_jpg_from_buffer(bytes)
	if err != OK:
		err = img.load_webp_from_buffer(bytes)
	if err != OK or img.is_empty():
		return {"ok": false, "text": "读不出这张图"}
	if img.get_width() > MAX_IMAGE_WIDTH:
		img.resize(MAX_IMAGE_WIDTH, int(img.get_height() * float(MAX_IMAGE_WIDTH) / img.get_width()), Image.INTERPOLATE_LANCZOS)
	var base := page_id.strip_edges()
	if base == "" or not base.is_valid_identifier():
		base = "page"
	var n := 1
	while FileAccess.file_exists("%szh/%s_%d.png" % [HelpPageDef.SHOT_DIR, base, n]):
		n += 1
	var img_name := "%s_%d" % [base, n]
	var dst := "%szh/%s.png" % [HelpPageDef.SHOT_DIR, img_name]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dst.get_base_dir()))
	if img.save_png(ProjectSettings.globalize_path(dst)) != OK:
		return {"ok": false, "text": "图存不进去"}
	_touched()[dst] = true
	_app.call("import_assets")
	return {"ok": true, "name": img_name, "url": "/res/" + dst.trim_prefix("res://"),
		"width": img.get_width(), "height": img.get_height()}
#endregion
