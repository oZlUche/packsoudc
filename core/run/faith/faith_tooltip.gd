## 信仰的悬浮说明（087；188 作者 2026-10-17 重排：「信仰说明的悬浮窗需要重新排版和设计字体颜色」）。
##
## 和道具窗同一套版式：名字行（神名、休眠几件）/ 分隔线 / 神赐 / 虚线 / 赐福之物 / 虚线 / 经验值来源 / 虚线 / 献祭。
## 作者 2026-11-30 删了信力等级：不再有阶号、进度条与「到下一阶」，神赐与赐福之物奉着这位神就全亮。
## 颜色全走字色模板（`@faith` `@val` `@tip_fg` `@tip_desc` `@tip_meta` `@warn`），不写死十六进制。
## 不写：神的括号注、背景故事、阈值串、这个信仰的道具清单、机制说明。画是 [HoverTip] 的事（[method HoverTip.show_faith]）
##
## 193（作者「让所有已实装的能力标注」）：也列这位神的道具的赐福效果（[member ItemDef.faith_bonuses]：独有的道具写名字，
## 赐福版合成一行「赐福的道具」）；信力来源后面加一行包内转化。献祭图标一行排开、不写名字
##
## 257（作者 2026-10-27 定 甲 四段分立）：神赐（只有 perks，一条一行）/ 赐福之物（193 的道具加成按道具分组）/
## 经验值来源（两列：事 → 所得）/ 献祭（图标下写 ×倍率）。分色：经验值本身（所得、倍率）`@faith`；
## 加成的数 `@val`；条件里的数不上色（[method Glossary.bonus_numbers]）；联系中断整段 `@dim`。一行最多两种颜色
class_name FaithTooltip
extends RefCounted

const META_SIZE := 14
## 献祭图标（标签 → [method TagRegistry.icon_path]；体积 / 属性条件 → `<OFFER_ICON_DIR>large.png` 等）
const OFFER_ICON_DIR := "res://assets/ui/offerings/"
## 193 美术定稿（作者 2026-10-18「32像素，献祭栏里面不要名字，图标也要32像素」）
const ICON_SIZE := 32
## 193：献祭一行里规矩之间空多宽（两个全角空格，按这个字号算）
const OFFER_GAP_SIZE := 8


## 221 F1：赐福版合成一行时写的名字，按当前语言
static func blessed_name() -> String:
	return UiText.t("faith.blessed")


## `{"head": 名字行, "sections": [神赐?, 赐福之物?, 经验值来源, 献祭?]（各段 BBCode）, "text": 连起来}`。
## [param power] 不再读（经验值在顶端栏下面那根管子上，留着参数免得调用方改）；[param board] 给了就数休眠的道具；[param items] 给了就把这位神的道具的赐福效果单列一段「赐福之物」（193 / 257）。
## 没有信仰返回空字典（悬浮窗不开）。[param connection] 不是 [constant FaithState.OK]（局外看）时神赐整列灰
static func describe_full(def: FaithDef, _power: FaithPower = null, board: ItemContainer = null, items: ItemDatabase = null,
		connection: StringName = FaithState.OK) -> Dictionary:
	if def == null:
		return {}
	var lit := connection == FaithState.OK
	var dormant := FaithState.dormant_uids(board).size() if board != null else 0
	var sections: Array[String] = []
	var perks := _perk_section(def, lit)
	if perks != "":
		sections.append(perks)
	var gifts := _item_section(def, lit, items)
	if gifts != "":
		sections.append(gifts)
	var sources := _source_section(def)
	if sources != "":
		sections.append(sources)
	var offers := _offer_section(def)
	if offers != "":
		sections.append(offers)
	for i in sections.size():
		sections[i] = "[font_size=%d]%s[/font_size]" % [Glossary.BODY_SIZE, sections[i]]
	var head := _head(def, dormant)
	return {
		"head": head,
		"sections": sections,
		"text": "\n".join([head] + sections),
	}


static func _head(def: FaithDef, dormant: int) -> String:
	var right := ""
	if dormant > 0:
		right = _meta("[color=%swarn]%s[/color]" % [TextTemplate.STYLE_PREFIX, UiText.t("faith.dormant") % dormant])
	var name := "[font_size=%d]%s[/font_size]" % [Glossary.NAME_SIZE, Glossary.NAME_OUTLINE % ("[b][color=%sfaith]%s[/color][/b]" % [TextTemplate.STYLE_PREFIX, Names.of(def)])]
	return "%s　　%s" % [name, right] if right != "" else name


## 257 神赐：只有 perks，一条一行（[method Glossary.bonus_numbers]：加成的数金、条件的数不染）；[param lit] = 联系正常（中断整段 `@dim`）
static func _perk_section(def: FaithDef, lit: bool) -> String:
	var rows: Array = []
	for pk in def.perks:
		var perk := pk as FaithPerk
		if perk == null:
			continue
		var line := perk.summary_for(def)
		if line == "":
			continue
		rows.append([_fg(Glossary.bonus_numbers(line)) if lit else _dim(line)])
	if rows.is_empty():
		return ""
	return _meta(UiText.t("faith.perks")) + "
" + Glossary.columns(rows, [Glossary.TIP_WIDTH - Glossary.COL_SLACK] as Array[int], false)


## 257 赐福之物：193 的道具赐福效果单列一段，一件道具一组 —— 名字行 + 每条效果缩进一行（作者 2026-11-30：赐福不再分阶，奉着这位神就全亮）。
## [param lit] = 联系正常（联系中断整段灰）。[param items] 为 null 或这位神没有归神道具返回空
static func _item_section(def: FaithDef, lit: bool, items: ItemDatabase) -> String:
	var rows: Array = []
	for g in item_groups(def, items):
		rows.append([_fg(String(g["name"])) if lit else _dim(String(g["name"]))])
		for line in g["lines"]:
			rows.append(["[indent]%s[/indent]" % (_fg(Glossary.bonus_numbers(String(line))) if lit else _dim(String(line)))])
	if rows.is_empty():
		return ""
	return _meta(UiText.t("faith.items")) + "\n" + Glossary.columns(rows, [Glossary.TIP_WIDTH - Glossary.COL_SLACK] as Array[int], false)


## 257：[method _item_section] 的分组：`[{name, lines: [效果…]}]`，一件道具一组，按道具 id；赐福版合成「赐福的道具」一组，同一句只列一次
static func item_groups(def: FaithDef, items: ItemDatabase) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if def == null or items == null:
		return out
	var ids := items.ids_where(func(d: ItemDef) -> bool: return d.faith_tag() == def.tag() and not d.faith_bonuses.is_empty())
	Ids.sort(ids)
	var at := {}     # 名字 → out 里第几组
	for id in ids:
		var item := items.get_def(id)
		var name := blessed_name() if item.is_blessed() else Names.of(item)
		for fb in item.faith_bonuses:
			var b := fb as FaithBonus
			if b == null:
				continue
			var line := b.effect_text().strip_edges()
			if not at.has(name):
				at[name] = out.size()
				out.append({"name": name, "lines": []})
			var g: Dictionary = out[int(at[name])]
			if not (g["lines"] as Array).has(line):
				(g["lines"] as Array).append(line)
	return out


## 257 经验值来源：两列「事 → 所得」（[method FaithDeed.parts]；所得 `@faith`），段末接包内转化（[method convert_parts]）
static func _source_section(def: FaithDef) -> String:
	var rows: Array = []
	for d in def.deeds:
		if d == null:
			continue
		for pair in (d as FaithDeed).parts():
			rows.append([_fg(String(pair[0])), Glossary.faith(String(pair[1])) if String(pair[1]) != "" else ""])
	var conv := convert_parts(def)
	if not conv.is_empty():
		rows.append([_fg(conv[0]), Glossary.faith(conv[1])])
	if rows.is_empty():
		return ""
	return _meta(UiText.t("faith.sources")) + "\n" + Glossary.columns(rows, Glossary.two_widths(rows))


## 257：转化一句拆成两列 [什么时候, 所得]；没有返回空
static func convert_parts(def: FaithDef) -> Array[String]:
	if def == null or def.blessings.is_empty():
		return [] as Array[String]
	var chance := def.convert_chance
	if chance <= 0.0:
		return [] as Array[String]
	var pct := String.num(chance * 100.0, 1).trim_suffix(".0")
	return [UiText.t("faith.convert_when"), UiText.t("faith.convert_gain") % pct] as Array[String]


## 献祭：每条规矩的图标都在 → 一行图标（193：不写名字；同一条规矩的图标间一个半角空格，规矩之间两个全角空格），
## 257 起排成两行的表、图标下写倍率；有一枚缺图就整段退回文字
static func _offer_section(def: FaithDef) -> String:
	var rules: Array[OfferingRule] = []
	for r in def.offerings:
		if r != null:
			rules.append(r as OfferingRule)
	if rules.is_empty():
		return ""
	var groups: Array[String] = []
	var mults: Array[String] = []
	var all_art := true
	for r in rules:
		var icons := icon_paths(r)
		if icons.is_empty():
			all_art = false
			break
		var imgs: Array[String] = []
		for path in icons:
			imgs.append("[img=%d]%s[/img]" % [ICON_SIZE, path])
		groups.append(" ".join(imgs))
		mults.append(Glossary.faith(UiText.t("faith.offer_mult") % TextTemplate.num(r.multiplier)))
	if all_art:     # 257：一条规矩一列，图标下写倍率（信力色），列间仍隔两个全角空格
		var gap := "[font_size=%d]　　[/font_size]" % OFFER_GAP_SIZE
		var cells := ""
		for row in [groups, mults]:
			for i in row.size():
				cells += "[cell][center]%s[/center][/cell]" % row[i]
				if i < row.size() - 1:
					cells += "[cell]%s[/cell]" % gap
		return _meta(UiText.t("faith.offering")) + "\n" + "[table=%d]%s[/table]" % [groups.size() * 2 - 1, cells]
	var lines: Array[String] = []
	for r in rules:
		lines.append(_fg(Glossary.faith_numbers(r.describe())))
	return _section(UiText.t("faith.offering"), lines)


## 一条献祭规矩的图标（标签各一枚、体积 / 属性条件一枚）；有一枚没有图就返回空
static func icon_paths(r: OfferingRule) -> Array[String]:
	var out: Array[String] = []
	for t in r.tags:
		var path := TagRegistry.icon_path(t)     # 193：按标签的 icon 字段（空 = id）
		if path == "":
			return [] as Array[String]
		out.append(path)
	if r.min_cells > 0:
		out.append(OFFER_ICON_DIR + ("large" if ItemVolume.grade_of_cells(r.min_cells) >= 3 else "medium") + ".png")
	if r.exact_grade >= 0:
		out.append(OFFER_ICON_DIR + ("large" if r.exact_grade >= 3 else "medium") + ".png")
	if r.has_stat != &"":
		out.append(OFFER_ICON_DIR + ("crit" if String(r.has_stat).begins_with("crit") else String(r.has_stat)) + ".png")
	for path in out:
		if not ResourceLoader.exists(path):
			return [] as Array[String]
	return out


static func _section(title: String, lines: Array[String]) -> String:
	return _meta(title) + "\n" + "\n".join(lines)


static func _meta(text: String) -> String:
	return "[font_size=%d][color=%stip_meta]%s[/color][/font_size]" % [META_SIZE, TextTemplate.STYLE_PREFIX, text]


static func _dim(text: String) -> String:
	return "[color=%sdim]%s[/color]" % [TextTemplate.STYLE_PREFIX, text]


static func _fg(text: String) -> String:
	return "[color=%stip_fg]%s[/color]" % [TextTemplate.STYLE_PREFIX, text]
