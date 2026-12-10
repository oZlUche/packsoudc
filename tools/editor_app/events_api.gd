## 468：事件编辑器的接口（/api/events/...）。读写 data/authoring/events/*.json 和 data/events/*.tres，
## 配图进 assets/events/；选项的条件 / 后果的字段表由 [code]schema.gd[/code] 从游戏的类里反射出来，校验走导入器，
## 挂进节点规则、事件链和 Godot 窗口版共用 [code]event_links.gd[/code]
extends RefCounted

const KIND := "events"
const IMAGE_DIR := "res://assets/events/"
const MAX_IMAGE_WIDTH := 1360
const AuthoringContextScript := preload("res://core/authoring/authoring_context.gd")
const EventLinks := preload("res://ui/event_editor/event_links.gd")
const SchemaScript := preload("res://tools/editor_app/schema.gd")
const EventScreenScript := preload("res://ui/game/event_screen.gd")
## 事件屏的书页（一整张图）与选项的纸键
const BOOK_ART := "event/event_book"
const KEY_ART := "shop/keys"
## 选项里由书页上直接改的字段（表单里不再列）
const OPTION_SKIP := ["label", "labels"]
## 场景下拉里的名字（196）
const SCENE_NAMES := {&"": "通用事件屏", &"rest_camp": "营地（休息点）"}

var _app: Node
var _ctx: ContentImporter.Context
var _items: ItemDatabase
var _run_buffs: Dictionary = {}


func _init(app: Node) -> void:
	_app = app
	_ctx = AuthoringContextScript.context()     # 146：带上库里的 buff 与构件
	_items = ItemDatabase.new()
	_items.load_dir()
	for id in _items.ids():     # 和 Godot 窗口版一样：能用的道具（封存、随身之物这类事件给不了）
		_ctx.register_item(_items.get_def(id))
	_run_buffs = RunBuffs.load_all()
	for id in _run_buffs:
		_ctx.register_run_buff(_run_buffs[id])
	for e in events():
		ContentImporter.import_event(e, _ctx, ImportReport.new())


func handle(_method: String, route: String, data: Dictionary) -> Variant:
	match route:
		"meta":
			return _reply(meta())
		"list":
			return _reply({"events": events(), "used": usage()})
		"check":
			return _reply(check(data.get("event", {}), String(data.get("lang", "zh"))))
		"save":
			return _reply(save(data.get("event", {})))
		"delete":
			return _reply(delete(String(data.get("id", ""))))
		"attach":
			return _reply(attach(String(data.get("id", "")), String(data.get("rules", "")), String(data.get("type", "")), float(data.get("weight", 0))))
		"image":
			return _reply(image(String(data.get("data", "")), String(data.get("event", ""))))
		"tokens":
			return _reply({"tokens": tokens(data.get("tokens", []))})
	return null


func _reply(d: Dictionary) -> Dictionary:
	return {"status": 200, "type": "application/json; charset=utf-8", "body": JSON.stringify(d, "", false).to_utf8_buffer()}     # 不排键：字典的先后原样回到盘上


func _touched() -> Dictionary:
	return _app.get("touched")


#region 读
func meta() -> Dictionary:
	var schema := SchemaScript.new()
	schema.skip = {"EventOption": OPTION_SKIP}
	schema.sources = {
		"item": func() -> Array: return _item_rows(true),
		"event": func() -> Array: return _event_rows(),
		"map_buff": func() -> Array: return _map_buff_rows(),
		"node_type": func() -> Array: return _node_type_rows(),
	}
	var tc := UiPalette.text_colors()
	var styles := {}
	for n in TextTemplate.STYLE_NAMES:
		var s = (tc["styles"] as Dictionary).get(n)
		if s is Dictionary:
			styles[n] = "#" + ((s as Dictionary)["light"] as Color).to_html(false)     # 书页是浅底：用浅底那一版
	var rarity: Array = []
	for pair in tc["rarity"]:
		rarity.append("#" + ((pair as Dictionary)["light"] as Color).to_html(false))
	var items: Array = []
	for row in _item_rows(false):
		var d := _items.get_def(StringName(row[0]))
		items.append({"id": row[0], "name": d.display_name, "rarity": d.rarity})
	var scenes: Array = []
	for sc in EventDef.SCENES:
		scenes.append([String(sc), String(SCENE_NAMES.get(sc, String(sc)))])
	var keys := UiTheme.art_meta(KEY_ART)
	return {
		"schema": schema.collect(&"EventOption"),
		"scenes": scenes,
		"rules": EventLinks.rules_ids(),
		"node_types": _node_type_rows(),
		"styles": styles, "style_order": TextTemplate.STYLE_NAMES, "rarity": rarity, "items": items,
		"langs": UiText.LANGS,
		"book": {
			"art": "/res/assets/ui/" + BOOK_ART + ".png", "layout": UiTheme.art_meta(BOOK_ART),
			"panel": [EventScreenScript.PANEL_SIZE.x, EventScreenScript.PANEL_SIZE.y],
			"ink": "#" + UiTheme.INK.to_html(false), "ink_soft": "#" + UiTheme.INK_SOFT.to_html(false),
			"body_size": UiTheme.RICH_BODY_SIZE, "title_size": 26,
			"key_art": "/res/assets/ui/shop/key_normal.png", "key_hover_art": "/res/assets/ui/shop/key_hover.png",
			"key": keys.get("key", {}), "key_label": keys.get("label", {}), "key_height": keys.get("height", 56),
			"option_indent": 0.0,  # 433: options are ink rows flush with the text column (no key indent)
		},
		"max_image_width": MAX_IMAGE_WIDTH,
		"charset": FileAccess.get_file_as_string(StandaloneEditor.CHARSET),
	}


## [param usable] = 只列事件能给的（下拉用）；否则全部（正文里 {item:} 显示名字用）
func _item_rows(usable: bool) -> Array:
	var out: Array = []
	var ids := _ctx.items.keys() if usable else _items.all_ids()
	ids.sort()
	for id in ids:
		var d := _items.get_def(id)
		if d != null:
			out.append([String(id), d.display_name])
	return out


func _event_rows() -> Array:
	var out: Array = []
	var ids := _ctx.events.keys()
	ids.sort()
	for id in ids:
		var e := _ctx.events[id] as EventDef
		out.append([String(id), e.title if e.title != "" else String(id)])
	return out


## 只列地图 buff（局外 buff 事件给不了，导入器会拦）
func _map_buff_rows() -> Array:
	var out: Array = []
	var ids := _run_buffs.keys()
	ids.sort()
	for id in ids:
		var b := _run_buffs[id] as RunBuffDef
		if b != null and b.is_map():
			out.append([String(id), Names.of(b)])
	return out


static func _node_type_rows() -> Array:
	var out: Array = []
	for t in MapNodeTypes.ALL:
		out.append([String(t), NodeText.label_of(t)])
	return out


## 占位符（{char_name} 这类）在游戏里显示成什么字（版面上照这个画，悬停看记号）
func tokens(list: Array) -> Dictionary:
	var out := {}
	for t in list:
		var shown := TextTemplate.plain(String(t), {"_items": _items})
		if shown != String(t):
			out[String(t)] = shown
	return out


## 盘上全部事件（JSON 原样）
func events() -> Array:
	var out: Array = []
	for id in ContentPaths.ids_in(ContentPaths.AUTHORING_EVENTS):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(KIND, id)))
		if parsed is Dictionary:
			out.append(parsed)
	return out


## 每个事件被几处用到（节点规则、别的事件、预设图、章节）：列表上标「没挂」
func usage() -> Dictionary:
	var out := {}
	for id in _ctx.events:
		out[String(id)] = EventLinks.referrers(_ctx, String(id)).size()
	return out
#endregion


#region 校验与预览
## 导入器的错与提醒、书页上选项的样子（字换成游戏里的、每个选项的条件 / 后果说明）、事件链、挂在哪。
## 草稿不留在上下文里：查完放回盘上那一份
func check(data: Dictionary, lang: String) -> Dictionary:
	var id := StringName(String(data.get("id", "")))
	var before: EventDef = _ctx.events.get(id, null)
	var report := ImportReport.new()
	var built := ContentImporter.import_event(data, _ctx, report)
	var out := {"errors": [], "warnings": [], "options": [], "chain": [], "placement": []}
	if built != null:
		if built.image != "" and EventImage.load_texture(built.image) == null:
			report.warn("image", "配图 '%s' 读不到，事件屏上会画一块占位" % built.image)
		_check_links(built, report)
		var items_ctx := {"_items": _items}
		for opt in built.options:
			var o := opt as EventOption
			if o == null:
				(out["options"] as Array).append({"label": "", "notes": []})
				continue
			var label := o.label if lang == "zh" else String(o.labels.get(lang, o.label))
			var notes: Array = []
			for c in o.requires:
				if c != null:
					notes.append({"kind": "cond", "text": _describe(c)})
			for r in o.outcomes:
				if r != null:
					notes.append({"kind": "out", "text": _describe(r)})
			if o.hide_when_locked:
				notes.append({"kind": "hide", "text": "条件不满足时不显示"})
			(out["options"] as Array).append({"label": TextTemplate.plain(label, TextTemplate.option_context(items_ctx, o)), "notes": notes})
		out["chain"] = EventLinks.chain_lines(_ctx, built)
		out["placement"] = EventLinks.placement(String(built.id))
	if before != null:
		_ctx.events[id] = before
	elif _ctx.events.has(id):
		_ctx.events.erase(id)
	for e in report.errors:
		(out["errors"] as Array).append({"path": String(e["path"]), "message": String(e["message"])})
	for w in report.warnings:
		(out["warnings"] as Array).append({"path": String(w["path"]), "message": String(w["message"])})
	return out


## 接下一个事件指到的事件得在盘上（或就是自己）
func _check_links(def: EventDef, report: ImportReport) -> void:
	for i in def.options.size():
		var opt := def.options[i] as EventOption
		if opt == null:
			continue
		for k in opt.outcomes.size():
			var o = opt.outcomes[k]
			if o is NextEvent:
				var nid := (o as NextEvent).event
				if nid != def.id and not _ctx.events.has(nid):
					report.warn("options[%d].outcomes[%d]" % [i, k], "接下一个事件：找不到 '%s'" % nid)


static func _describe(construct: Object) -> String:
	var s := String(construct.call("describe")) if construct.has_method("describe") else ""
	return s if s != "" else FieldText.type_label(ContentSchema.registry_name_of(construct))
#endregion


#region 保存
## 有错不存；JSON 存导出器的规范格式，同时写 `.tres`
func save(data: Dictionary) -> Dictionary:
	var report := ImportReport.new()
	var built := ContentImporter.import_event(data, _ctx, report)
	if built == null or not report.ok():
		var errors: Array = []
		for e in report.errors:
			errors.append({"path": String(e["path"]), "message": String(e["message"])})
		var back = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(KIND, String(data.get("id", "")))))
		if back is Dictionary:
			ContentImporter.import_event(back, _ctx, ImportReport.new())     # 没存成：上下文里放回盘上那一份
		else:
			_ctx.events.erase(StringName(String(data.get("id", ""))))
		return {"ok": false, "errors": errors}
	var id := String(built.id)
	var file := ContentPaths.authoring_file(KIND, id)
	if ContentExporter.save(ContentExporter.dump(built), file) != OK:
		return {"ok": false, "errors": [{"path": "", "message": "写不进 " + file}]}
	_touched()[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	if ResourceSaver.save(built, asset) == OK:
		_touched()[asset] = true
	var saved = JSON.parse_string(FileAccess.get_file_as_string(file))
	return {"ok": true, "event": saved, "events": events(), "used": usage(), "touched": _touched().size()}


## 删一个事件：JSON、.tres；配图没有别的事件用就一起删。被引用的由页面先问过
func delete(id: String) -> Dictionary:
	var file := ContentPaths.authoring_file(KIND, id)
	if id == "" or not FileAccess.file_exists(file):
		return {"ok": false, "text": "没有这个事件"}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(file))
	var img := String((parsed as Dictionary).get("image", "")) if parsed is Dictionary else ""
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_touched()[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	if FileAccess.file_exists(asset):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(asset))
		_touched()[asset] = true
	_ctx.events.erase(StringName(id))
	if img.begins_with(IMAGE_DIR) and not events().any(func(e: Dictionary) -> bool: return String(e.get("image", "")) == img):
		for f in [img, img + ".import"]:
			if FileAccess.file_exists(f):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
				_touched()[f] = true
	return {"ok": true, "events": events(), "used": usage(), "touched": _touched().size()}


## 挂进 / 摘下节点规则（权重 0 = 摘下）。事件要先存过
func attach(id: String, rules: String, type: String, weight: float) -> Dictionary:
	if id == "" or not FileAccess.file_exists(ContentPaths.authoring_file(KIND, id)):
		return {"ok": false, "errors": [{"path": "id", "message": "先保存事件 '%s' 再挂：节点规则只能引用盘上有的事件" % id}]}
	var report := EventLinks.attach(_ctx, id, rules, type, weight, _touched())
	var errors: Array = []
	for e in report.errors:
		errors.append({"path": String(e["path"]), "message": String(e["message"])})
	return {"ok": report.ok(), "errors": errors, "placement": EventLinks.placement(id), "used": usage(), "touched": _touched().size()}
#endregion


#region 配图
## 贴进来 / 拖进来的图（base64）：太宽缩到 [constant MAX_IMAGE_WIDTH]，存成 `assets/events/<事件 id>.png`（换图就是覆盖）
func image(b64: String, event_id: String) -> Dictionary:
	var id := event_id.strip_edges()
	if id == "" or not id.is_valid_identifier():
		return {"ok": false, "text": "先给事件一个 id（字母、数字、下划线），配图按 id 命名"}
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
	var dst := "%s%s.png" % [IMAGE_DIR, id]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(IMAGE_DIR))
	if img.save_png(ProjectSettings.globalize_path(dst)) != OK:
		return {"ok": false, "text": "图存不进去"}
	_touched()[dst] = true
	_app.call("import_assets")
	return {"ok": true, "path": dst, "url": "/res/" + dst.trim_prefix("res://"), "width": img.get_width(), "height": img.get_height()}
#endregion
