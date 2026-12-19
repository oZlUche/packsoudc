## MOD-411：状态浮窗的层数、剩余时间与效果段。独立推时间行（运行中剩余向上取整 / 按层时长 / 定义时长 / 永久无时间行）、
## 名字行的层数、效果段的条数与顺序（说明在前、效果行、时间行在最后），与 Glossary.buff_tip_parts / buff_body / buff_time_line 对照。
## 只读：语言临时切换后恢复；不改倒数或到期逻辑。
class_name Mod411Buff
extends RefCounted

const K := preload("res://core/run/mod_411/mod411_keys.gd")


static func _in(lang: String, fn: Callable) -> Variant:
	var keep := UiText.lang
	if lang != "":
		UiText.lang = lang
	var out: Variant = fn.call()
	UiText.lang = keep
	return out


## 时间行（独立推）：{kind, seconds, text}
static func expect_time(def: BuffDef, time_left: float, lang: String = "") -> Dictionary:
	if def == null:
		return {"kind": "none", "seconds": 0, "text": ""}
	if time_left >= 0.0:
		var s := int(ceil(time_left))
		return {"kind": "left", "seconds": s, "text": _in(lang, func() -> String: return UiText.t("gloss.time_left") % s)}
	if def.stackable and def.seconds_per_stack > 0:
		return {"kind": "per_stack", "seconds": def.seconds_per_stack, "text": _in(lang, func() -> String: return UiText.t("gloss.time_per_stack") % def.seconds_per_stack)}
	if def.stackable or def.duration_sec <= 0.0:
		return {"kind": "none", "seconds": 0, "text": ""}
	return {"kind": "lasts", "seconds": def.duration_sec, "text": _in(lang, func() -> String: return UiText.t("gloss.time_lasts") % TextTemplate.num(def.duration_sec))}


## 浮窗对照：名字行层数、效果段逐行归类与顺序、条数
static func check(def: BuffDef, stacks: int = 0, time_left: float = -1.0, lang: String = "") -> Dictionary:
	var parts: Dictionary = _in(lang, func() -> Dictionary: return Glossary.buff_tip_parts(def, stacks, time_left))
	var effects: Array = _in(lang, func() -> Array: return Array(Glossary.buff_effect_lines(def, stacks)))
	var desc: String = _in(lang, func() -> String: return Names.description_of(def).strip_edges())
	var tm := expect_time(def, time_left, lang)
	var host_time: String = _in(lang, func() -> String: return Glossary.buff_time_line(def, time_left))
	var head := TextTemplate.strip_bbcode(String(parts["head"]))
	var body_lines := TextTemplate.strip_bbcode(String(parts["body"])).split("\n")
	var want: Array = []
	if desc != "":
		want.append(TextTemplate.strip_bbcode(desc))
	for e in effects:
		want.append(TextTemplate.strip_bbcode(String(e)))
	if tm["text"] != "":
		want.append(tm["text"])
	var want_lines: Array = "\n".join(want).split("\n")     # 一条效果里自带换行的也拆开比
	var count_shown := stacks > 0 and def.stackable
	return {"head": head, "count_shown": head.contains("×%d" % stacks), "count_want": count_shown,
		"time": tm, "time_same": host_time == tm["text"], "lines": Array(body_lines), "want": want_lines, "body_same": Array(body_lines) == want_lines,
		"effects": effects.size(), "desc": desc != "", "multiplier": maxi(1, stacks)}


static func detail(def: BuffDef, stacks: int = 0, time_left: float = -1.0, lang: String = "", cfg: Variant = {}) -> Dictionary:
	var sw := K.resolve(cfg)
	if not sw["on"]:
		return sw
	var out := check(def, stacks, time_left, lang)
	out["on"] = true
	out["why"] = sw["why"]
	return out
