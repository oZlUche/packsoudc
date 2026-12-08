## 468：道具编辑器的接口（/api/items/...）。读写 data/authoring/items/*.json 和 data/items/*.tres；
## 字段表由 [code]schema.gd[/code] 从 [ItemDef] 反射，校验走导入器；悬浮说明用游戏的 [ItemTooltip]、战斗力用 [PowerEstimate]
## （和 Godot 窗口版的 [PowerPanel] 同一份字），所以页面上看到的就是游戏里的
extends RefCounted

const KIND := "items"
const AuthoringContextScript := preload("res://core/authoring/authoring_context.gd")
const SchemaScript := preload("res://tools/editor_app/schema.gd")
## id 在顶上、形状和三种标记格（增益、受益、装载）在画板上改：表单跳过（一个值只有一个入口）
const FORM_SKIP := {"ItemDef": ["id", "shape"], "AdjacencyProfile": ["grant_cells", "receive_cells", "load_cells"]}
## 画板上的三种标记格（[AdjacencyProfile] 的字段 → 包里画的图标种类，[method UiTheme.slot_icon]）
const MARK_KINDS := {"grant": "grant_cells", "receive": "receive_cells", "load": "load_cells"}
## 悬浮说明里的几段（[method ItemTooltip.describe_full]），页面照悬浮窗的样子摆
const TIP_PARTS := ["head", "fight_title", "fight", "pot_title", "pot", "body", "faith_title", "faith", "foot", "set"]
## 删除前查谁在用它：数据和代码
const REF_DIRS := ["res://data/authoring", "res://core", "res://ui"]

var _app: Node
var _weights: PowerWeights
## id → {effect, bag, art}：列表的分组和小图（导入一遍才知道有没有效果）
var _info: Dictionary = {}


func _init(app: Node) -> void:
	_app = app
	_weights = PowerWeights.load_from()
	var ctx := AuthoringContextScript.context()
	for data in items():
		var def := ContentImporter.import_item(data, ctx, ImportReport.new())
		_info[String(data.get("id", ""))] = _info_of(def)


func handle(_method: String, route: String, data: Dictionary) -> Variant:
	match route:
		"meta":
			return _reply(meta())
		"list":
			return _reply({"items": items(), "info": _info})
		"check":
			return _reply(check(data.get("item", {})))
		"save":
			return _reply(save(data.get("item", {})))
		"delete":
			return _reply(delete(String(data.get("id", ""))))
		"refs":
			return _reply({"refs": refs(String(data.get("id", "")))})
		"default_weapon":
			return _reply({"combat": default_weapon(int(data.get("cells", 1)))})
	return null


func _reply(d: Dictionary) -> Dictionary:
	return {"status": 200, "type": "application/json; charset=utf-8", "body": JSON.stringify(d, "", false).to_utf8_buffer()}     # 不排键：字典的先后原样回到盘上


func _touched() -> Dictionary:
	return _app.get("touched")


static func _hex(c: Color) -> String:
	return "#" + c.to_html(c.a < 1.0)


#region 读
func meta() -> Dictionary:
	var schema := SchemaScript.new()
	schema.skip = FORM_SKIP
	schema.sources = {"item": func() -> Array: return _item_rows()}
	var tc := UiPalette.text_colors()
	var rarity: Array = []
	for i in ItemTooltip.RARITY_NAMES.size():
		var pair: Dictionary = (tc["rarity"] as Array)[mini(i, (tc["rarity"] as Array).size() - 1)]
		rarity.append({"name": ItemTooltip.rarity_name(i), "light": _hex(pair["light"]), "dark": _hex(pair["dark"])})
	return {
		"schema": schema.collect(&"ItemDef"),
		"rarity": rarity,
		"tip": _tip_look(),
		"board": {
			"bg": _hex(UiPalette.BG), "panel": _hex(UiPalette.PANEL), "line": _hex(UiPalette.LINE), "fg": _hex(UiPalette.FG),
			"dim": _hex(UiPalette.DIM), "grant": _hex(UiPalette.GRANT), "receive": _hex(UiPalette.RECEIVE),
			"icons": _mark_icons(), "fields": MARK_KINDS, "icon_scale": InventoryView.MARKER_SIDE / ItemPainter.ART_CELL,
		},
		"art_cell": ItemPainter.ART_CELL,
		"langs": UiText.LANGS,
		"charset": FileAccess.get_file_as_string(StandaloneEditor.CHARSET),
	}


## 道具悬浮窗的样子（[HoverTip]）：石板九宫格打底、里面一块稳定的深底、外面按稀有度换的花边框（边 14、平铺）；内容宽 = 小字号档放大后的窗宽
static func _tip_look() -> Dictionary:
	var frames: Array = []
	for tex in HoverTip.TipWindow.FRAME_TILES:
		frames.append("/res/" + String((tex as Texture2D).resource_path).trim_prefix("res://"))
	var stone := UiTheme.ART_STONE_TIP if UiTheme.art_cached(UiTheme.ART_STONE_TIP) != null else UiTheme.ART_TOOLTIP
	return {
		"stone": "/res/assets/ui/" + stone + ".png", "stone_margin": UiTheme.art_meta(stone).get("margin", [10, 10, 10, 10]),
		"frames": frames, "frame_margin": 14, "fill": _hex(UiPalette.PANEL), "fill_inset": 4,
		"pad": UiTheme.TOOLTIP_MARGIN + 4, "width": HoverTip.scaled(HoverTip.MAX_WIDTH),
		"line": _hex(UiPalette.LINE.lightened(0.3)), "dim": _hex(UiPalette.DIM),
		"base_size": UiTheme.sz(UiTheme.RICH_SMALL_SIZE + 1), "gap": 6,
	}


## 包里格位上画的图标（亮的那张）：画板上的标记格就画它
static func _mark_icons() -> Dictionary:
	var out := {}
	for kind in MARK_KINDS:
		out[kind] = "/res/" + (UiTheme.TIP_ICON_DIR + "%s_on.png" % kind).trim_prefix("res://")
	return out


func _item_rows() -> Array:
	var out: Array = []
	for data in items():
		out.append([String(data.get("id", "")), String(data.get("display_name", ""))])
	return out


## 盘上全部道具（JSON 原样）
func items() -> Array:
	var out: Array = []
	for id in ContentPaths.ids_in(ContentPaths.AUTHORING_ITEMS):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file(KIND, id)))
		if parsed is Dictionary:
			out.append(parsed)
	return out


## 导不进来的也列出来（作者得能进去修它），算没效果、没图
static func _info_of(def: ItemDef) -> Dictionary:
	if def == null:
		return {"effect": false, "bag": false, "art": ""}
	return {"effect": def.has_effect(), "bag": def.is_bag, "art": _art_url(def)}


## 游戏里画的那张图（清单里有才算）：@2x 那一版，页面缩着画
static func _art_url(def: ItemDef) -> String:
	var id := ItemPainter.art_id_of(def)
	if id == &"":
		return ""
	return "/res/" + (ItemPainter.ART_DIR + "@2x/" + String(id) + ".png").trim_prefix("res://")
#endregion


#region 校验与预览
## 导入器的错与提醒、游戏里的悬浮说明（深底那一版的颜色）、战斗力面板的字、画哪张图
func check(data: Dictionary) -> Dictionary:
	var report := ImportReport.new()
	var ctx := AuthoringContextScript.context()
	var def := ContentImporter.import_item(data, ctx, report)
	var out := {"errors": [], "warnings": [], "tip": {}, "terms": {}, "power": {}, "auto": {}, "info": _info_of(def)}
	if def != null and def.shape != null and def.shape.is_valid():
		var full := ItemTooltip.describe_full(ItemInstance.create(def, 0))
		var tip := {}
		for k in TIP_PARTS:
			tip[k] = UiPalette.toned(String(full.get(k, "")), UiTheme.TONE_DARK)
		tip["rarity"] = int(full.get("rarity", -1))     # 外框按它换
		out["tip"] = tip
		var terms := {}
		var raw: Dictionary = full.get("terms", {})
		for k in raw:
			var t: Dictionary = raw[k]
			terms[String(k)] = {"name": UiPalette.toned(String(t.get("name", "")), UiTheme.TONE_DARK), "text": UiPalette.toned(String(t.get("text", "")), UiTheme.TONE_DARK)}
		out["terms"] = terms
		out["power"] = PowerPanel.texts(PowerEstimate.estimate(def, _weights, ctx.buffs))
		out["auto"] = {"value": ItemValue.of(def), "weight": ItemWeight.of(def)}     # 价值、重量填 0 = 按稀有度 / 尺寸 / 材质算出来的这个数
	for e in report.errors:
		(out["errors"] as Array).append({"path": String(e["path"]), "message": String(e["message"])})
	for w in report.warnings:
		(out["warnings"] as Array).append({"path": String(w["path"]), "message": String(w["message"])})
	return out


## 151：新建的武器第一次画好形状时预填的那一套（按格数给一把能打的：伤害、冷却、耐力），和 Godot 窗口版同一份
func default_weapon(cells: int) -> Dictionary:
	var d := PowerEstimate.default_weapon(maxi(1, cells), _weights)
	var prof := CombatProfile.new()
	prof.base_stats = {"damage": d["damage"]}
	var rule := AbilityRule.new()
	rule.trigger = OnSchedule.new()
	var cd := CooldownCadence.new()
	cd.seconds = d["cooldown"]
	rule.cadence = cd
	var cost := ResourceCost.new()
	cost.amount = d["stamina"]
	rule.costs.append(cost)
	rule.effects.append(DealDamage.new())
	prof.rules.append(rule)
	return ContentExporter.dump(prof)
#endregion


#region 保存
## 有错不存；JSON 存导出器的规范格式（库里的构件写回 `"@id"`），同时写 `.tres`
func save(data: Dictionary) -> Dictionary:
	var report := ImportReport.new()
	var built := ContentImporter.import_item(data, AuthoringContextScript.context(), report)
	if built == null or not report.ok():
		var errors: Array = []
		for e in report.errors:
			errors.append({"path": String(e["path"]), "message": String(e["message"])})
		return {"ok": false, "errors": errors}
	var id := String(built.id)
	var file := ContentPaths.authoring_file(KIND, id)
	if ContentExporter.save(ContentExporter.dump(built), file) != OK:
		return {"ok": false, "errors": [{"path": "", "message": "写不进 " + file}]}
	_touched()[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(asset.get_base_dir()))
	if ResourceSaver.save(built, asset) == OK:
		_touched()[asset] = true
	ContentLibrary.reset()
	_app.call("forget_others", "items")     # 事件、百科里读的道具库下次重读
	_info[id] = _info_of(built)
	var saved = JSON.parse_string(FileAccess.get_file_as_string(file))
	return {"ok": true, "item": saved, "info": _info[id], "touched": _touched().size()}


## 删一件道具：JSON 和 .tres（图不删：图归美术线程管，清单里也还记着）。谁在用它由页面先问过（[method refs]）
func delete(id: String) -> Dictionary:
	var file := ContentPaths.authoring_file(KIND, id)
	if id == "" or not FileAccess.file_exists(file):
		return {"ok": false, "text": "没有这件道具"}
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	_touched()[file] = true
	var asset := ContentPaths.asset_file(KIND, id)
	if FileAccess.file_exists(asset):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(asset))
		_touched()[asset] = true
	_info.erase(id)
	_app.call("forget_others", "items")
	return {"ok": true, "touched": _touched().size()}


## 哪些文件里写着这个 id（带引号的整词：配方、事件、商店、敌人、代码……），它自己的不算
func refs(id: String) -> Array:
	var out: Array = []
	if id == "":
		return out
	var needles := ["\"%s\"" % id, "\"@%s\"" % id]
	var own := [ContentPaths.authoring_file(KIND, id), ContentPaths.asset_file(KIND, id)]
	for dir in REF_DIRS:
		_scan(dir, needles, own, out)
	return out


static func _scan(dir: String, needles: Array, own: Array, out: Array) -> void:
	for sub in DirAccess.get_directories_at(dir):
		_scan(dir.path_join(sub), needles, own, out)
	for f in DirAccess.get_files_at(dir):
		var path := dir.path_join(f)
		if not (f.get_extension() in ["json", "gd"]) or own.has(path):
			continue
		var text := FileAccess.get_file_as_string(path)
		var n := 0
		for needle in needles:
			n += text.count(needle)
		if n > 0:
			out.append({"path": path.trim_prefix("res://"), "count": n})
#endregion
