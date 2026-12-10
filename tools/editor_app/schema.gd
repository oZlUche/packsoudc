## 468：把游戏数据类的字段表交给网页编辑器 —— 和 [PropertyForm] 同一套反射（[ContentSchema] 问字段，[FieldText] 给中文名与说明）。
##
## 新加一种条件 / 后果 / 效果（加一个脚本 + 注册表登记一行），网页的「添加」下拉和表单自动多一项，这里一行不用改。
##
## 交出去的形状：
## - `classes[类名] = {label, help, fields: [字段…], when: {字段: {别的字段: [允许的值]}}}`
## - `bases[声明的类] = [{type, cls, label, help}]`：这个位置能放哪些具体类型；`type` 非空 = JSON 里要写 `"type"`
## - `keysets[名] = [[键, 显示名]…]`：属性键、标签、buff、伤害类型、轴、道具、事件……下拉用
## - `lib[声明的类] = [{ref, label, help, data}]`：库里现成的（146 规则构件写 `"@id"`、增益写 id），JSON 里就写 `ref`；`data` = 断开引用时复制出来的那一份
##
## 字段：`{name, label, tip, kind, default, …}`，kind 是 bool / int / float / enum / senum / string / text / key / pair / dict / list / objs / obj。
## 值一律是 JSON 里的写法（枚举写名字、格子写 [x, y]），网页直接改 JSON，存盘前后台再走导入器校验、导出器写成规范格式
extends RefCounted

const PropertyFormScript := preload("res://ui/editor/property_form.gd")

## 正文类的长文字（多行框）
const LONG_TEXT := ["text", "description", "hint_when_hidden", "body"]
## 字段名（或 `类名.字段`，优先）→ 指向哪一张键表：游戏表单里是手填的框，网页顺手给下拉（仍能手填）
const ID_FIELDS := {
	"item": "item", "item_id": "item", "OwnedNowhere.ids": "item",
	"event": "event", "next_event": "event", "NextEventRandom.events": "event",
	"GrantMapBuff.buff": "map_buff", "HasMapBuff.buff": "map_buff", "RemoveMapBuff.buff": "map_buff",
	"node_type": "node_type", "types": "node_type", "node_types": "node_type",
	"ItemDef.blessed_of": "item",
}

var classes := {}
var bases := {}
var keysets := {}
var lib := {}
## 由页面上专门的控件编辑、表单里跳过的字段：`类名 -> [字段]`
var skip := {}
## 额外的键表来源：`名 -> Callable() -> [[键, 显示名]…]`（道具、事件这类要读数据库的，由调用方给）
var sources := {}


func collect(root: StringName) -> Dictionary:
	var inst := ContentSchema.make(root, root)
	if inst != null:
		_walk(root, inst)
	return {"root": String(root), "classes": classes, "bases": bases, "keysets": keysets, "lib": lib, "skip": skip}


func _walk(cls: StringName, inst: Object) -> void:
	var key := String(cls)
	if classes.has(key):
		return
	var entry := {"label": FieldText.class_label(cls), "help": FieldText.type_help(inst), "fields": []}
	classes[key] = entry
	var hidden_: Array = skip.get(key, [])
	var props := {}
	for prop in ContentSchema.properties_of(inst):
		props[String(prop["name"])] = prop
	for prop in ContentSchema.properties_of(inst):
		if hidden_.has(String(prop["name"])):
			continue
		var f := _field(inst, prop)
		if not f.is_empty():
			(entry["fields"] as Array).append(f)
	var consts: Dictionary = (inst.get_script() as Script).get_script_constant_map() if inst.get_script() != null else {}
	if consts.get("FIELD_WHEN", null) is Dictionary:
		var when := {}
		var raw: Dictionary = consts["FIELD_WHEN"]
		for field in raw:
			var conds := {}
			for other in raw[field]:
				var vals: Array = []
				for v in raw[field][other]:
					vals.append(_json_value(props.get(String(other), {}), v))
				conds[String(other)] = vals
			when[String(field)] = conds
		entry["when"] = when


## 一个声明类型（数组元素 / 对象字段）下能放哪些具体类型；顺带把每种的字段表也收进来
func _walk_base(declared: StringName) -> void:
	var key := String(declared)
	if bases.has(key):
		return
	var list: Array = []
	bases[key] = list
	var abstract := ContentSchema.ABSTRACT_ROOTS.has(declared)
	var types := ContentSchema.available_types(declared)
	types.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for t in types:
		var inst := ContentSchema.make(declared, t)
		if inst == null:
			continue
		var cls := ContentSchema.class_name_of(inst)
		if cls == &"":
			continue
		list.append({"type": String(t) if abstract else "", "cls": String(cls), "label": FieldText.type_label(t), "help": FieldText.type_help(inst)})
		_walk(cls, inst)
	_library(declared)


## 库里现成的东西（规则构件、增益）：这个位置可以直接引用
func _library(declared: StringName) -> void:
	var rows: Array = []
	var abstract := ContentSchema.ABSTRACT_ROOTS.has(declared)
	if RulePartDef.SLOTS.values().has(declared):
		for def in ContentLibrary.parts_for(declared):
			var src := def.part()
			if src != null:
				rows.append({"ref": "@" + String(def.id), "label": PropertyFormScript.part_label(def), "help": def.preview(), "data": ContentExporter.dump(src, abstract)})
	elif declared == &"BuffDef":
		for id in PropertyFormScript.known_buff_ids():
			var b: BuffDef = ContentLibrary.buffs().get(StringName(id), null)
			if b != null:
				rows.append({"ref": id, "label": PropertyFormScript.buff_id_label(id), "help": "", "data": ContentExporter.dump(b, abstract)})
	if not rows.is_empty():
		lib[String(declared)] = rows


func _field(inst: Object, prop: Dictionary) -> Dictionary:
	var key := String(prop["name"])
	var type := int(prop["type"])
	var value = inst.get(key)
	var label := FieldText.label(inst, key)
	if label == key:
		label = FieldText.type_label(StringName(key))     # 有些字段的中文名登记在类型名那张表里（reward_key、takeable……）
	var f := {"name": key, "label": label, "tip": FieldText.tip(inst, key)}
	match type:
		TYPE_BOOL:
			f["kind"] = "bool"
			f["default"] = bool(value)
		TYPE_INT:
			var opts := ContentSchema.enum_options(prop)
			if not opts.is_empty():
				f["kind"] = "enum"
				f["options"] = _labeled_enum(opts)
				f["default"] = ContentSchema.enum_name(prop, int(value))
			else:
				f["kind"] = "int"
				f["default"] = int(value)
				_range(f, prop)
		TYPE_FLOAT:
			f["kind"] = "float"
			f["default"] = float(value)
			_range(f, prop)
		TYPE_STRING, TYPE_STRING_NAME:
			f["default"] = String(value)
			if int(prop["hint"]) == PROPERTY_HINT_ENUM:
				f["kind"] = "senum"
				f["options"] = _labeled_enum(ContentSchema.enum_options(prop))
			elif type == TYPE_STRING_NAME and PropertyFormScript._is_stat_field(key):
				f["kind"] = "key"
				f["set"] = _keyset("stat")
				f["nullable"] = String(value) == ""
			elif type == TYPE_STRING_NAME and _picker_set(inst, key) != "":
				f["kind"] = "key"
				f["set"] = _keyset(_picker_set(inst, key))
				f["nullable"] = String(value) == ""
			elif _id_set(inst, key) != "":
				f["kind"] = "key"
				f["set"] = _keyset(_id_set(inst, key))
				f["nullable"] = true
			else:
				f["kind"] = "text" if (type == TYPE_STRING and (LONG_TEXT.has(key) or int(prop["hint"]) == PROPERTY_HINT_MULTILINE_TEXT)) else "string"
		TYPE_VECTOR2I, TYPE_VECTOR2:
			f["kind"] = "pair"
			f["whole"] = type == TYPE_VECTOR2I
			f["default"] = [value.x, value.y]
		TYPE_DICTIONARY:
			f["kind"] = "dict"
			f["default"] = {}
			if PropertyFormScript.TEXT_DICTS.has(key) or key.begins_with("hints_") or key.ends_with("texts") or key.ends_with("labels"):
				f["flavor"] = "text"
			elif PropertyFormScript.STAT_DICTS.has(key):
				f["flavor"] = "stat"
				f["set"] = _keyset("stat")
			elif _id_set(inst, key) != "":
				f["flavor"] = "weights"     # 「id → 权重」（随机接一个事件这类）
				f["set"] = _keyset(_id_set(inst, key))
			else:
				f["flavor"] = "any"
		TYPE_ARRAY:
			var arr := value as Array
			f["default"] = []
			var builtin := arr.get_typed_builtin()
			if builtin == TYPE_OBJECT:
				var el := ContentSchema.array_element_class(arr)
				if el == &"":
					return {}
				f["kind"] = "objs"
				f["base"] = String(el)
				_walk_base(el)
			else:
				f["kind"] = "list"
				f["elem"] = {TYPE_STRING: "string", TYPE_STRING_NAME: "string", TYPE_INT: "int", TYPE_FLOAT: "float", TYPE_VECTOR2I: "cell"}.get(builtin, "any")
				if builtin == TYPE_STRING_NAME and PropertyFormScript._is_tag_field(key):
					f["set"] = _keyset("tag")
				elif builtin in [TYPE_STRING, TYPE_STRING_NAME] and _id_set(inst, key) != "":
					f["set"] = _keyset(_id_set(inst, key))
		TYPE_OBJECT:
			var declared := StringName(prop["hint_string"])
			if declared == &"" or ContentSchema.script_of(declared) == null and not ContentSchema.ABSTRACT_ROOTS.has(declared):
				return {}
			f["kind"] = "obj"
			f["base"] = String(declared)
			f["default"] = null
			_walk_base(declared)
		_:
			return {}
	return f


static func _range(f: Dictionary, prop: Dictionary) -> void:
	if int(prop.get("hint", 0)) != PROPERTY_HINT_RANGE:
		return
	var bits := String(prop["hint_string"]).split(",")
	if bits.size() >= 2 and bits[0].strip_edges().is_valid_float() and bits[1].strip_edges().is_valid_float():
		f["min"] = float(bits[0])
		f["max"] = float(bits[1])
		if bits.size() >= 3 and bits[2].strip_edges().is_valid_float():
			f["step"] = float(bits[2])


static func _labeled_enum(opts: Array[String]) -> Array:
	var out: Array = []
	for o in opts:
		out.append([o, FieldText.enum_label(o)])
	return out


## FIELD_WHEN 里写的是内存里的值（枚举是整数）：换成 JSON 的写法
static func _json_value(prop: Dictionary, v: Variant) -> Variant:
	if prop.is_empty():
		return v
	if int(prop["type"]) == TYPE_INT and v is int:
		return ContentSchema.enum_name(prop, v)
	if v is StringName:
		return String(v)
	return v


## 这个字段指向哪张数据键表（道具、事件、地图增益、点的类型）；没有返回空
func _id_set(inst: Object, key: String) -> String:
	var full := String(ContentSchema.class_name_of(inst)) + "." + key
	var name := String(ID_FIELDS.get(full, ID_FIELDS.get(key, "")))
	return name if name != "" and sources.has(name) else ""


static func _picker_set(inst: Object, key: String) -> String:
	if key == "damage_type":
		return "damage_type"
	if key == "axis":
		return "axis"
	if PropertyFormScript._is_buff_id_field(inst, key):
		return "buff_id"
	if PropertyFormScript._is_tag_field(key):
		return "tag"
	return ""


## 键表只收一次；返回它的名字
func _keyset(name: String) -> String:
	if keysets.has(name):
		return name
	var rows: Array = []
	match name:
		"stat":
			for k in PropertyFormScript.known_stat_keys():
				rows.append([k, PropertyFormScript.stat_label(k)])
		"tag":
			for k in PropertyFormScript.known_tags():
				rows.append([k, PropertyFormScript.tag_label(k)])
		"buff_id":
			for k in PropertyFormScript.known_buff_ids():
				rows.append([k, PropertyFormScript.buff_id_label(k)])
		"damage_type":
			for k in DamageTypes.ids():
				rows.append([String(k), PropertyFormScript.damage_type_label(String(k))])
		"axis":
			for k in StatAxes.ORDER:
				rows.append([String(k), PropertyFormScript.axis_label(String(k))])
		_:
			if sources.has(name):
				rows = (sources[name] as Callable).call()
	keysets[name] = rows
	return name
