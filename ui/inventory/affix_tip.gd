## 悬浮窗的「词条」小节（作者 12-24）：后来加在这一件上的都收在这里 —— 词条、附魔、染色、冲孔。
##
## 每条一行：左边图标和名字，右边它给了多少。上面的属性写总值，这里写其中的一份，不用再加一遍。
## 没成立的整行灰，名字下面一行小字写条件。只排字，条件和数值都来自 [BuildTip]、[LineMarks]、[Forge]。
class_name AffixTip
extends RefCounted

const STAT_ICONS := {
	&"damage": "res://assets/ui/tags/weapon.png",
	&"block": "res://assets/ui/tags/shield.png",
	&"max_armor": "res://assets/ui/tags/armor.png",
}
const SMALL := 17
## 右列最宽占多少；再宽就把几项拆成几行
const RIGHT_MAX := 0.76
const PLAIN: Array[String] = ["flat", "pct"]

static var _tail := RegEx.create_from_string("^(.*?)\\s*([+\\-−]\\d[\\d.]*%?)$")
static var _small := RegEx.create_from_string("\\[font_size=17\\](.*?)\\[/font_size\\]")
static var _lead := RegEx.create_from_string("^([+\\-−]\\d[\\d.]*%?)\\s+(.+)$")


## 整栏的字；什么都没加过返回空串。[param rows] 是 [method BuildTip.rows] 里带 affix 的，[param marks] 是 [method LineMarks.tip_rows]
static func section(inst: ItemInstance, rows: Array, enchant: String, marks: Array) -> String:
	var blocks: Array[String] = []
	var table: Array = []
	var plain := {}     # 主属性名 → 已经写在第几行：固定增量和比例增量并成一行
	for row: Dictionary in rows:
		var off: bool = row["ok"] is bool and not bool(row["ok"])
		var moved := String(row["layer"]) == BuildTip.RUN
		var icon := _stat_icon(inst, off)
		var text := String(row["text"])
		if PLAIN.has(String(row["affix"])):
			var m := _tail.search(text)
			var word := m.get_string(1)
			if plain.has(word) and not moved:
				table[plain[word]][1] += "　" + _num(m.get_string(2), off)
				continue
			if not moved:
				plain[word] = table.size()
			table.append([icon + word + _run_word(moved), _num(m.get_string(2), off)])
			continue
		var hint := String(row["why"]) if String(row["why"]) != "" else String(row.get("hint", ""))
		table.append_array(_named(icon, text, _run_word(moved), hint, off))
	if not table.is_empty():
		blocks.append(_table(table))
	if enchant != "":
		var line := "%s [color=@grant]%s[/color]" % [ItemTooltip.icon("enchant"), enchant]
		blocks.append(EffectRows.layout([EffectRows.mark(line)] as Array[String]))
	table = []
	for mark: Array in marks:
		var icon := ItemTooltip.icon("weight") if mark[0] == "weight" else "[img=20x20]%s[/img]" % ItemTooltip.PUNCH_ICON
		table.append_array(_named(icon + " ", String(mark[1]), "", "", false))
	if not table.is_empty():
		blocks.append(_table(table))
	return "\n".join(blocks)


## 单独编这一件时带上的改动：不看摆法的词条和冲孔。要看摆法的词条留着不带，不然一件的小棋盘上「贴边」总是成立
static func copy_always(from: ItemInstance, to: ItemInstance) -> void:
	var data := MovedAffix.live(from).duplicate(true)
	if not data.is_empty():
		data["rolls"] = (data["rolls"] as Array).filter(func(r: Dictionary) -> bool:
			var id := StringName(String(r["id"]))
			return id != ItemAffixes.EDGE and id != ItemAffixes.ROOM and not AffixKinds.LINKED.has(id))
		to.state[ItemAffixes.KEY] = data
	if LineMarks.punched(from):
		LineMarks.punch(to)


## 「冲过孔：伤害 −5%，攻击速度 +8%」→ 左名字、右边几项；一行放不下就一项一行
static func _named(icon: String, text: String, suffix: String, hint: String, off: bool) -> Array:
	var zh := text.contains("：")
	var cut := text.split("：" if zh else ": ", true, 1)
	var left := icon + cut[0] + suffix
	if off:
		left = "[color=@dim]%s[/color]" % left
	if hint != "":
		left += "[br][font_size=%d][color=%s]%s[/color][/font_size]" % [SMALL, "@dim" if off else "@tip_meta", hint]
	if cut.size() < 2:
		return [[left, ""]]
	var items: Array[String] = []
	for part in cut[1].split("，" if zh else ", "):
		items.append(_item(part, off))
	var line := "　".join(items)
	var room := (Glossary.TIP_WIDTH - Glossary.COL_SLACK) * RIGHT_MAX
	if items.size() == 1 or _width(line) <= room:
		return [[left, line]]
	var out: Array = [[left, items[0]]]
	for i in range(1, items.size()):
		out.append(["", items[i]])
	return out


static func _item(part: String, off: bool) -> String:
	var m := _tail.search(part)
	if m != null:
		return _word(m.get_string(1), off) + " " + _num(m.get_string(2), off)
	m = _lead.search(part)
	if m != null:
		return _num(m.get_string(1), off) + " " + _word(m.get_string(2), off)
	return _word(part, off)


static func _word(text: String, off: bool) -> String:
	return "[font_size=%d][color=%s]%s[/color][/font_size]" % [SMALL, "@dim" if off else "@tip_meta", text]


static func _num(text: String, off: bool) -> String:
	return "[b][color=%s]%s[/color][/b]" % ["@dim" if off else "@grant", text]


static func _run_word(moved: bool) -> String:
	return " " + _word(UiText.t("build.run"), false) if moved else ""


static func _stat_icon(inst: ItemInstance, off: bool) -> String:
	var stat := ItemAffixes.main_stat(inst.def)
	return "[img=20x20%s]%s[/img] " % [" color=#ffffff66" if off else "", STAT_ICONS[stat]] if STAT_ICONS.has(stat) else ""


## 估宽：小字按小字号算，免得明明放得下也拆行
static func _width(bb: String) -> float:
	var w := Glossary.est_width(bb, EffectRows.SIZE)
	for m in _small.search_all(bb):
		w -= Glossary.est_width(m.get_string(1), EffectRows.SIZE) - Glossary.est_width(m.get_string(1), SMALL)
	return w * 1.03 + 4.0


static func _table(rows: Array) -> String:
	var avail := Glossary.TIP_WIDTH - Glossary.COL_SLACK
	var right := 0
	for row: Array in rows:
		right = maxi(right, ceili(_width(String(row[1]))))
	right = mini(right, int(avail * RIGHT_MAX))
	return Glossary.columns(rows, [avail - right, right] as Array[int])
