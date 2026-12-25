## 百科（114，作者定）：「这个游戏的所有名词和行为」，离开上下文也能查。图鉴（089）管道具、词条侧窗（087）管「此刻停着的这件」，
## 百科是 107 说的那个「将来的帮助页」。
##
## 两类页，同一张目录：
## [codeblock]
## 机制页   手写，HelpPageDef（data/authoring/help_pages）       流程 / 背包 / 战斗规则 / 信仰 / 地图 / 局外
## 词条页   自动生成，不写内容 —— 文字跟着定义改                  固定词条、标签、伤害类型、buff、属性、乘区、时机
## [endcodeblock]
## 这一层只产出**数据**（页的表、正文的 BBCode 与链接 `[url=页 id]`）；怎么画是 [code]ui/game/encyclopedia_screen.gd[/code] 的事。
## 全部页始终可见（规则不是剧透），唯一遮的是「相关道具」里图鉴没点亮的道具名（[member lit]）
class_name Encyclopedia
extends RefCounted

## 词条页的分类（排在机制页的分类之后）
const TERMS_CATEGORY := "terms"
## 词条页分类给人看的名字（机制页的分类名在 [constant HelpPageDef.CATEGORY_NAMES]）
const TERMS_CATEGORY_NAME := {"zh": "词条", "en": "Glossary"}
## 词条页的分组：来源 → 名字
const GROUPS := {
	"term": {"zh": "词条", "en": "Terms"}, "tag": {"zh": "标签", "en": "Tags"}, "dtype": {"zh": "伤害类型", "en": "Damage types"},
	"buff": {"zh": "状态", "en": "Statuses"}, "stat": {"zh": "属性", "en": "Stats"},
	"trigger": {"zh": "时机", "en": "Timings"}, "reaction": {"zh": "反应", "en": "Reactions"},
	"route": {"zh": "生效方式", "en": "Damage delivery"},
}
const GROUP_ORDER := ["term", "route", "dtype", "tag", "reaction", "buff", "stat", "trigger"]
## 463（作者 12-06）：「基础属性」一页（[StatTable]）的页 id
const STATS_PAGE := "stats:all"
## 460（作者 12-05）：伤害的词条页单独成组 —— 词条键 → 组；没列的固定词条在「词条」组
const TERM_GROUPS := {"直接伤害": "route", "持续伤害": "route", "固定伤害": "route", "真实伤害": "dtype"}
## 460：伤害类型页的先后（真实伤害那一页排最前，由 [constant TERM_GROUPS] 放进来）；没列的按 id 排在后面
const DTYPE_ORDER := [&"physical", &"fire", &"ice", &"lightning", &"poison", &"bleed", &"reflect", &"drain"]
## 460：伤害词条页的「相关」（页 id 或词条 / 页标题）
const DAMAGE_RELATED := {
	"直接伤害": ["direct_damage_and_block", "持续伤害", "固定伤害", "格挡", "庇护"],
	"持续伤害": ["direct_damage_and_block", "直接伤害", "中毒", "流血", "elements_and_reactions"],
	"固定伤害": ["direct_damage_and_block", "真实伤害", "multipliers", "护甲"],
	"真实伤害": ["direct_damage_and_block", "固定伤害", "dtype:bleed"],
	"physical": ["格挡", "庇护", "护甲", "multipliers"],
	"fire": ["庇护", "护甲", "elements_and_reactions", "multipliers"],
	"ice": ["庇护", "护甲", "elements_and_reactions", "multipliers"],
	"lightning": ["庇护", "护甲", "elements_and_reactions", "multipliers"],
	"poison": ["持续伤害", "护甲", "elements_and_reactions", "multipliers"],
	"bleed": ["真实伤害", "持续伤害", "elements_and_reactions"],
}
## 140：「合成」这一页的正文下面列全部配方（两件 → 产物，配上作者写的那句 `note`）
const RECIPE_PAGE := "crafting"
## 作者 12-05：「铸炉」这一页的正文下面列三个槽的对照表（[method Forge.codex_lines]）
const FORGE_PAGE := "forge"

## 页 id → 页：`{id, title, category, group, order, text, related: Array[String], items: Array[StringName]}`
var _pages: Dictionary = {}
## 目录顺序的页 id
var _order: Array[String] = []
## 正文里认得的词 → 页 id（画链接用）；长的先认
var _links: Dictionary = {}
## 道具库（「相关道具」的名字、标签页「带这个标签的道具」、buff 页「来自」）
var items: ItemDatabase = null
## 图鉴点亮了没有：`func(id: StringName) -> bool`；无效 = 全当亮了
var lit: Callable = Callable()
## DISH-01：`func(配方 id) -> bool` 学会了没；要在某张图学会的配方，没学会不列
var learned: Callable = Callable()
## 140：全部配方（「合成」页列出来）
var recipes: Array[RecipeDef] = []
## 175：反应引发过没有：`func(id: StringName) -> bool`；无效 = 全当引发过。没引发过的反应页只写两种元素，不写效果
var reaction_lit: Callable = Callable()
## 跟着玩家走的几句，接在一页正文后面：`func(页 id) -> Array[String]`（DISPUTE-01 选过哪一边）
var extra_lines: Callable = Callable()
## CODEX-01：遇到过没有：`func(HelpPageDef.met) -> bool`；无效 = 全当遇到过。没遇到过的页只写在哪遇到
var met: Callable = Callable()
const FACTION_PAGE := "commissions"


## 造一本：手写的机制页 + 按当前内容生成的词条页
static func build(help: Array, item_db: ItemDatabase, p_recipes: Array = []) -> Encyclopedia:
	var e := Encyclopedia.new()
	e.items = item_db
	for r in p_recipes:
		if r is RecipeDef:
			e.recipes.append(r as RecipeDef)
	e._generate_terms()
	var authored: Array = help.duplicate()
	authored.sort_custom(func(a: HelpPageDef, b: HelpPageDef) -> bool:
		var ca := HelpPageDef.CATEGORIES.find(String(a.category))
		var cb := HelpPageDef.CATEGORIES.find(String(b.category))
		if ca != cb:
			return ca < cb
		return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	var head: Array[String] = []
	for h in authored:
		var def := h as HelpPageDef
		if def == null or def.id == &"":
			continue
		var id := String(def.id)
		e._pages[id] = {"id": id, "title": Names.of(def), "category": String(def.category), "group": String(def.group), "order": def.order,
			"names": [Names.of(def), def.display_name] + def.display_names.values(), "aliases": def.aliases, "text": def.text_for(), "where": def.where_for(), "met": def.met, "related": Array(def.related, TYPE_STRING, "", null), "items": Array(def.see_items, TYPE_STRING_NAME, "", null)}
		head.append(id)
		e._links[Names.of(def)] = id     # 机制页的标题压过同名词条（「合成」先跳那一页）
	head.append_array(e._order)
	e._order = head
	return e


#region 生成词条页
func _add(id: String, title: String, group: String, text: String, related: Array[String] = [], with_items: Array[StringName] = []) -> void:
	if _pages.has(id) or title == "":
		return
	if text == "" and with_items.is_empty():     # 2026-10-17：没写说明的页不生成，不给玩家看空页
		return
	_pages[id] = {"id": id, "title": title, "category": TERMS_CATEGORY, "group": group, "order": _order.size(),
		"text": text, "related": related, "items": with_items}
	_order.append(id)
	if not _links.has(title):
		_links[title] = id


func _generate_terms() -> void:
	_add(STATS_PAGE, UiText.pick(StatTable.TITLE, ""), "term", StatTable.page_text())     # 463：词条最前面一页
	for name in Glossary.TERMS:
		var key := String(name)
		_add("term:" + key, Glossary.term_name(key), String(TERM_GROUPS.get(key, "term")), Glossary.term_text(key), _related_of(key))     # 221 F4：页 id 用中文键，标题按语言
	for id in CardTerms.MECHANICS:     # 作者 12-05：神的机制词（怒气、连击、白昼……）效果牌上能开说明，百科也有一页
		_add(CardTerms.MECH_PREFIX + String(id), CardTerms.mechanic_name(String(id)), "term", CardTerms.mechanic_text(String(id)))
	for t in TagRegistry.ids():
		var tag := StringName(String(t))
		if TagRegistry.is_internal(tag) or FaithTags.id_of_tag(tag) != &"":
			continue
		_add("tag:" + String(tag), TagRegistry.name_of(tag), "tag", TagRegistry.describe(tag), [], _items_with_tag(tag))
	for d in _dtype_ids():
		_add("dtype:" + String(d), DamageTypes.name_of(d), "dtype", DamageTypes.describe(d), _related_of(String(d)))
	for def in ReactionResolver.all():     # 175：一种反应一页
		_add("reaction:" + String(def.id), Names.of(def), "reaction", reaction_text(def))
	var buffs := _all_buffs()
	var buff_ids: Array = buffs.keys()
	buff_ids.sort_custom(func(a, b) -> bool: return String(a) < String(b))
	for bid in buff_ids:
		var def: BuffDef = buffs[bid]["def"]
		var name := Names.of(def) if Names.of(def) != "" else String(bid)
		_add("buff:" + String(bid), name, "buff", Glossary.buff_body(def), [], buffs[bid]["from"])     # 185：效果与时长（名字是页标题）
	# 属性 / 时机（133：乘区取消，不再有乘区页）：名字和固定词条同名的（急速、冷却、自发……）不另开页，那一页就是它
	for key in Glossary.STAT_NAMES:
		_add_named("stat:" + String(key), Glossary.stat_name(StringName(key)), "stat")
	for key in Glossary.TRIGGER_NAMES:
		_add_named("trigger:" + String(key), Glossary.trigger_key_name(String(key)), "trigger")


## 460：伤害类型按 [constant DTYPE_ORDER] 排，别的跟在后面
static func _dtype_ids() -> Array:
	var out: Array = []
	var all_ids := DamageTypes.ids()
	for d in DTYPE_ORDER:
		if all_ids.has(d):
			out.append(d)
	for d in all_ids:
		if not out.has(d):
			out.append(d)
	return out


static func _related_of(key: String) -> Array[String]:
	var out: Array[String] = []
	for r in DAMAGE_RELATED.get(key, []):
		out.append(String(r))
	return out


func _add_named(id: String, title: String, group: String) -> void:
	if Glossary.term_key(title) != "" or _links.has(title):
		return
	_add(id, title, group, Glossary.term_text(title))


## 175：反应页的正文：哪两种元素、一句说明、按字段生成的效果
static func reaction_text(def: ReactionDef) -> String:
	var lines: Array[String] = [pair_line(def)]
	var desc := Names.description_of(def)
	if desc != "":
		lines.append(desc)
	lines.append(UiText.t("codex.effects") % def.describe_effects())     # 175 补充四：随 N 变的标「× 反应层数」
	return "\n".join(lines)


## 220：回放里第一次打出元素反应时停下来说的那一句（教练纸条，纯文字；作者 10-24：整个存档只说一次，讲的是机制）：「【元素反应】{名字}：{元素甲}碰上{元素乙}。{说明}　机制一句」
static func reaction_intro(def: ReactionDef) -> String:
	var a := ReactionResolver.element_name(def.elements[0]) if def.elements.size() > 0 else "?"
	var b := ReactionResolver.element_name(def.elements[1]) if def.elements.size() > 1 else "?"
	var desc := Glossary.strip_bbcode(Names.description_of(def)).strip_edges()
	return UiText.t("codex.reaction_intro") % [Names.of(def), a, b, desc]


## 175：「火 + 毒」
static func pair_line(def: ReactionDef) -> String:
	var a := ReactionResolver.element_name(def.elements[0]) if def.elements.size() > 0 else "?"
	var b := ReactionResolver.element_name(def.elements[1]) if def.elements.size() > 1 else "?"
	return "%s + %s" % [a, b]


## 带这个标签的道具 id（按 id 排）
func _items_with_tag(tag: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if items == null:
		return out
	for id in items.ids():
		var d := items.get_def(id)
		if d != null and d.tags.has(tag):
			out.append(id)
	Ids.sort(out)
	return out


## 全部 buff：id → {def, from: [施加它的道具 id]}。146：库里的（`data/buffs`）+ 道具里还内联着的
func _all_buffs() -> Dictionary:
	var out := {}
	if items == null:
		return out
	for bid in ContentLibrary.buffs():
		out[bid] = {"def": ContentLibrary.buffs()[bid], "from": [] as Array[StringName]}
	var ids_: Array[StringName] = []
	ids_.assign(items.ids(true))
	Ids.sort(ids_)
	for id in ids_:
		var found := Glossary.buffs_in_item(items.get_def(id))
		for bid in found:
			if not out.has(bid):
				out[bid] = {"def": found[bid], "from": [] as Array[StringName]}
			(out[bid]["from"] as Array[StringName]).append(id)
	return out
#endregion


#region 查
## 目录顺序的全部页 id
func ids() -> Array[String]:
	return _order.duplicate()


func page(id: String) -> Dictionary:
	return _pages.get(id, {})


func has_page(id: String) -> bool:
	return _pages.has(id)


## 这个词有没有自己的一页（词条名、页标题）；有返回页 id，没有空
func page_for(word: String) -> String:
	return String(_links.get(word, ""))


## 目录：`[{category, name, groups: [{group, name, ids}]}]`，机制页的分类在前、词条页在后
func toc() -> Array:
	var out: Array = []
	var cats: Array = HelpPageDef.CATEGORIES.duplicate()
	cats.append(TERMS_CATEGORY)
	for cat in cats:
		var groups: Array = []
		var keys: Array = [""] + HelpPageDef.GROUPS.get(cat, []) if cat != TERMS_CATEGORY else GROUP_ORDER
		for g in keys:
			var ids_: Array[String] = []
			for id in _order:
				var p: Dictionary = _pages[id]
				if String(p["category"]) == cat and (String(p["group"]) == g or (g == "" and not keys.has(String(p["group"])))):
					ids_.append(id)
			if not ids_.is_empty():
				groups.append({"group": g, "name": group_name(g), "ids": ids_})
		if not groups.is_empty():
			out.append({"category": cat, "name": category_name(cat), "groups": groups})
	return out


static func category_name(cat: String) -> String:
	if cat == TERMS_CATEGORY:
		return UiText.pick(TERMS_CATEGORY_NAME, cat)
	return HelpPageDef.category_name(cat)


static func group_name(g: String) -> String:
	return UiText.pick(GROUPS.get(g, HelpPageDef.GROUP_NAMES.get(g, null)), g) if g != "" else ""


## 搜索（[PageSearch]）：标题、别名、正文（去掉记号），标题命中的排前面；一页都没有时放宽到问话、同音、拼音和错字。空查询返回空。
## MOD-395：搜的是玩家看得到的正文；没遇到过的页只认标题
func search(query: String, ctx: Dictionary = {}) -> Array[String]:
	var pages: Array = []
	for id in _order:
		var p: Dictionary = _pages[id]
		pages.append({"id": id, "names": p.get("names", [p["title"]]), "aliases": [] if hidden(id) else p.get("aliases", []),
			"text": func() -> String: return TextTemplate.strip_bbcode(TextTemplate.plain(HelpPageDef.strip_marks(_shown_text(id, p)), ctx))})
	return PageSearch.find(query, pages)
#endregion


#region 画
## 一页的正文（BBCode，颜色还是 TextTemplate 的颜色名 —— 界面画之前过 `UiPalette.resolve_styles`）：
## 占位符换掉、认得的词画成链接 `[url=页 id]`，下面接「相关」与「相关道具」
func render(id: String, ctx: Dictionary = {}) -> String:
	var p: Dictionary = _pages.get(id, {})
	if p.is_empty():
		return ""
	var body := render_body(_shown_text(id, p), id, ctx)
	if id == STATS_PAGE:     # 463：表格里名称、状态只链整词
		body = StatTable.page_text(func(w: String) -> String:
			var to := page_for(w)
			return "[url=%s]%s[/url]" % [to, w] if to != "" and to != id else w,
			func(w: String) -> String: return link_words(w, id))
	if hidden(id):
		return body
	var tail: Array[String] = []
	var rel: Array[String] = []
	for r in p.get("related", []):
		var target := String(r) if _pages.has(String(r)) else ("term:" + String(r) if _pages.has("term:" + String(r)) else page_for(String(r)))     # 221 F4：「相关」写的是词条中文键，英文下标题不同
		if target != "" and target != id:
			rel.append(link(target))
	if not rel.is_empty():
		tail.append(UiText.t("codex.see_also") % UiText.t("codex.sep").join(rel))
	var names: Array[String] = []
	for item_id in p.get("items", []):
		names.append(_item_name(StringName(String(item_id))))
	if not names.is_empty():
		tail.append(UiText.t("codex.from" if String(p["group"]) == "buff" else "codex.items") % UiText.t("hud.buff_sep").join(names))
	if id == RECIPE_PAGE:
		tail.append_array(recipe_lines())
	if id == FORGE_PAGE:
		var rows := Forge.codex_lines()
		if not rows.is_empty():
			tail.append(UiText.t("forge.codex_intro"))
			tail.append_array(rows)
	if tail.is_empty():
		return body
	return body + "\n\n" + "\n".join(tail)


## 一页现在给玩家看的正文（未经占位符）：没引发过的反应页只写两种元素 + 未触发提示（175），其余原文。
## MOD-395：[method search] 与 [method render] 共用 —— 隐藏的效果词搜不到
func _shown_text(id: String, p: Dictionary) -> String:
	if String(p.get("group", "")) == "reaction" and reaction_lit.is_valid() and not bool(reaction_lit.call(StringName(id.trim_prefix("reaction:")))):
		var def := ReactionResolver.by_id(StringName(id.trim_prefix("reaction:")))     # 175：没引发过 —— 只写两种元素
		return (pair_line(def) if def != null else "") + "\n" + UiText.t("codex.not_triggered")
	var where := String(p.get("where", ""))
	if where != "":
		where = UiText.t("codex.where") % where
	if hidden(id):
		return where
	var own: Array[String] = []
	if where != "":
		own.append(where)
	if extra_lines.is_valid():
		own.append_array(extra_lines.call(id))
	return String(p.get("text", "")) + ("\n\n" + "\n".join(own) if not own.is_empty() else "")


## CODEX-01：这一页讲的东西还没遇到过
func hidden(id: String) -> bool:
	var key := StringName(String((_pages.get(id, {}) as Dictionary).get("met", "")))
	return key != &"" and met.is_valid() and not bool(met.call(key))


## 指向一页的链接（标题）
func link(id: String) -> String:
	var p: Dictionary = _pages.get(id, {})
	return "[url=%s]%s[/url]" % [id, String(p.get("title", id))] if not p.is_empty() else id


## 正文里认得的词画成链接（不链自己；已经在 BBCode 标签里的不动）。长的词先认、占位挡住免得短词把长词切开 —— [method Glossary.wrap_terms]
## 467：一段正文 → BBCode（占位符、词条链接、`{link:}` 页链接；`{img:}` 原样留着给画的那边）。百科编辑器的预览也用它
func render_body(text: String, id: String, ctx: Dictionary = {}) -> String:
	# 467：插图、页链接记号先拿出来，免得名字里的英文词被词条链接切开（英文界面下 armor_xxx 会撞上「Armor」）
	var marks: Array[String] = []
	var body := TextTemplate.render(text, ctx)
	for m in TextTemplate.cached_regex(HelpPageDef.MARK_PATTERN).search_all(body):
		marks.append(m.get_string(0))
	body = TextTemplate.cached_regex(HelpPageDef.MARK_PATTERN).sub(body, "\u0001", true)
	body = link_words(body, id)
	for mark in marks:
		var at := body.find("\u0001")
		if at >= 0:
			body = body.left(at) + mark + body.substr(at + 1)
	body = expand_links(body)     # `{link:页 id}` 指名链到某一页
	return body


## 467：`{link:页 id}` → 那一页标题的链接（BBCode `[url]`）。页不存在写 id 本身、不链
func expand_links(text: String) -> String:
	var re := TextTemplate.cached_regex(HelpPageDef.LINK_PATTERN)
	var out := ""
	var at := 0
	for m in re.search_all(text):
		out += text.substr(at, m.get_start() - at)
		var target := m.get_string(1)
		out += "[url=%s]%s[/url]" % [target, String(_pages[target]["title"])] if _pages.has(target) else target
		at = m.get_end()
	return out + text.substr(at)


func link_words(text: String, self_id: String = "") -> String:
	var words: Array[String] = []
	var own: Array[String] = []     # 自己的名字：不链，但也别让短词切开
	for w in _links:
		if String(_links[w]) == self_id:
			own.append(String(w))
		elif String(w).length() >= 2:
			words.append(String(w))
	return Glossary.wrap_terms(text, words, func(w: String) -> String:
		return "[url=%s]%s[/url]" % [String(_links[w]), w], own)


## 140：配方一行一条「甲 + 乙 → 产物：说明」。三件里有图鉴没点亮的：名字遮成「？」、不写说明（说明里有道具名）
func recipe_lines() -> Array[String]:
	var out: Array[String] = []
	if recipes.is_empty():
		return out
	out.append(UiText.t("codex.recipes"))
	for r in recipes:
		if r.inputs.size() != 2 or (r.learned_at != &"" and learned.is_valid() and not bool(learned.call(r.id))):
			continue
		var ids_: Array[StringName] = [r.inputs[0], r.inputs[1], r.output]
		var names: Array[String] = []
		var all_lit := true
		for item_id in ids_:
			names.append(_item_name(item_id))
			all_lit = all_lit and not (lit.is_valid() and not bool(lit.call(item_id)))
		var line := UiText.t("codex.recipe_line") % names
		if all_lit and r.note != "":
			line += UiText.t("codex.recipe_note") % Names.pick(r.notes, r.note)
		out.append(line)
	return out


func _item_name(id: StringName) -> String:
	var def := items.get_def(id) if items != null else null
	if def == null:
		return String(id)
	if lit.is_valid() and not bool(lit.call(id)):
		return UiText.t("codex.unknown")
	return Names.of(def)
#endregion
