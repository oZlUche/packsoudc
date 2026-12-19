## MOD-612 告示层的只读快照（按方法名 / 属性名读，不在 core 里点界面类名）：
## 每一卷的字、对应文本键、还剩几秒、挂了几秒、要不要紧、屏上矩形；排队的句子；卷顶；挂在谁身上。
## 同时给：两块矩形的交叠面积、文本键反查（发出方按键对表，表在 [constant SENDERS]）。
class_name Mod612Notice
extends RefCounted

## 已知发出方：文本键 → 谁发、走哪个入口、停多久（只列本卡追的几句；别的句子只记键）
const SENDERS := {
	"shop.first_visit": {"by": "ui/game/shop_screen.gd _first_visit_hint", "via": "notice_layer().push(…, VISIT_HINT_SEC)", "sec": 60.0,
		"clear": "ui/game/shop_screen.gd _input：店屏在树上时任一鼠标按下 → dismiss"},
}


## 文本 → 键（当前语言逐字对表；对不上空串）
static func key_of(text: String) -> String:
	for k in UiText.TEXT:
		var row: Variant = UiText.TEXT[k]
		if row is Dictionary and String((row as Dictionary).get(UiText.lang, "")) == text:
			return String(k)
	return ""


## [param layer]：告示层（导演那层或屏自己挂的那层）
static func snap(layer: Object) -> Dictionary:
	var out := {"ok": layer != null and is_instance_valid(layer), "lines": [] as Array[Dictionary], "pending": [] as Array[String], "top": 0.0, "path": "", "visible": false}
	if not bool(out["ok"]):
		return out
	out["path"] = str((layer as Node).get_path()) if layer is Node and (layer as Node).is_inside_tree() else ""
	out["visible"] = bool(layer.get("visible"))
	var col: Variant = layer.get("_col")
	if col is Control:
		out["top"] = (col as Control).offset_top
	var raw: Variant = layer.get("_lines")
	if raw is Array:
		for l: Dictionary in raw:
			var s: Object = l.get("scroll")
			var text := String(s.get("text")) if s != null and is_instance_valid(s) else ""
			var rect := (s as Control).get_global_rect() if s is Control and (s as Control).is_inside_tree() else Rect2()
			(out["lines"] as Array[Dictionary]).append({"text": text, "key": key_of(text), "left": float(l.get("left", 0.0)), "age": float(l.get("age", 0.0)),
				"urgent": bool(l.get("urgent", false)), "rect": rect})
	var pend: Variant = layer.call("pending") if layer.has_method("pending") else []
	for p in pend:
		(out["pending"] as Array[String]).append(String(p))
	return out


## 快照里这个键那一卷（没有空字典）
static func line_of(s: Dictionary, key: String) -> Dictionary:
	for l: Dictionary in s.get("lines", []):
		if String(l["key"]) == key:
			return l
	return {}


static func has_key(s: Dictionary, key: String) -> bool:
	if not line_of(s, key).is_empty():
		return true
	for p in s.get("pending", []):
		if key_of(String(p)) == key:
			return true
	return false


static func overlap(a: Rect2, b: Rect2) -> float:
	if a.size.x <= 0.0 or b.size.x <= 0.0:
		return 0.0
	var i := a.intersection(b)
	return i.size.x * i.size.y
