## 百科的一页机制说明（114，作者定）：「每个词条和行为都有专门的一页」里**手写**的那一类（流程、背包、战斗规则、信仰、地图、局外）。
## 词条页（固定词条、标签、伤害类型、buff、属性……）不写这个，[Encyclopedia] 按定义自动生成。
##
## 走内容管线：`data/authoring/help_pages/*.json` → `data/help_pages/*.tres`。正文走 [TextTemplate]（占位符、样式码、`{item:…}` 上色），
## 出现的词条词在百科里画成链接
class_name HelpPageDef
extends Resource

## 分类（目录里的分组），先后即目录顺序
const CATEGORIES := ["map", "combat", "bag", "meta", "faith"]
## 分类给人看的名字
const CATEGORY_NAMES := {
	"map": {"zh": "走图", "en": "On the Road"}, "combat": {"zh": "打架", "en": "Fighting"}, "bag": {"zh": "背包", "en": "Inventory"},
	"meta": {"zh": "营地", "en": "Camp"}, "faith": {"zh": "人和阵营", "en": "People and Factions"},
}
## CODEX-03：一类太长时再分的小组，先后即目录顺序；没列的分类不分组
const GROUPS := {
	"map": ["map_way", "map_place", "map_start", "map_region", "map_met"], "combat": ["combat_rule", "combat_foe", "combat_play"],
	"bag": ["bag_more"], "meta": ["camp_place", "camp_people"],
}
const GROUP_NAMES := {
	"map_way": {"zh": "赶路和撤离", "en": "Travel and Extraction"}, "map_place": {"zh": "路上的地点", "en": "Places on the Map"},
	"map_start": {"zh": "出发以前", "en": "Before You Leave"},
	"map_region": {"zh": "各张图", "en": "The Maps"}, "map_met": {"zh": "路上碰见的", "en": "Met on the Road"},
	"combat_rule": {"zh": "规则", "en": "Rules"}, "combat_foe": {"zh": "对手和场地", "en": "Foes and Ground"}, "combat_play": {"zh": "特别的打法", "en": "Other Ways to Fight"},
	"bag_more": {"zh": "改包和特别的东西", "en": "Bag Work and Oddities"},
	"camp_place": {"zh": "几处设施", "en": "Facilities"}, "camp_people": {"zh": "来客和信", "en": "Visitors and Letters"},
}

@export var id: StringName = &""
## 页标题
@export var display_name: String = ""
## 别的语言的标题，`{"en": "..."}`
@export var display_names: Dictionary = {}
## 分类：[constant CATEGORIES] 之一
@export var category: StringName = &"map"
## 分类里的小组：[constant GROUPS] 之一；空 = 不进小组，排在这一类最前
@export var group: StringName = &""
## 分类里的先后（小的在前）
@export var order: int = 0
## 正文（多行；占位符与样式码照用，不写阿拉伯数字 —— 数从定义里读）
@export_multiline var text: String = ""
## 别的语言的正文
@export var texts: Dictionary = {}
## 「相关」：别的页的 id，或词条名（[constant Glossary.TERMS] 的键）
@export var related: Array[String] = []
## 「相关道具」：道具 id（图鉴没点亮的写「？」）
@export var see_items: Array[StringName] = []
## 377：这一页讲的是神、祭坛 —— 万神院到营地之前百科不列（[method GameFlow.visible_help_pages]）
@export var needs_faith: bool = false
## CHAIN-02：立过这面局外旗标才列出（空 = 一直在）
@export var needs_flag: StringName = &""
## CODEX-01：在哪遇到（一两句，规则同正文）。写了的接在正文后面
@export_multiline var where: String = ""
## 别的语言的「在哪遇到」
@export var wheres: Dictionary = {}
## CODEX-01：这一页讲的东西玩家遇到过才给看正文，之前只有名字和 [member where]。[constant CodexMet.ALL] 之一；空 = 一直能看
@export var met: StringName = &""
## 别的叫法，中英文写在一起，搜索时用（「背包」页也认「行囊」）；不给玩家看
@export var aliases: Array[String] = []
## 分批露面的编号（[Pace]）：还没轮到的这一页不列；空 = 一直列
@export var pace: StringName = &""
## 377：页头的截图（名字；图在 [constant SHOT_DIR]`<语言>/<名字>.png`，中英各一套，`tools/help_shots.gd` 出）
@export var shots: Array[String] = []

const SHOT_DIR := "res://assets/help/shots/"


## 这一页的截图在当前语言下的路径（没有那一语言的图就用中文的）
func shot_paths(lang: String = "") -> Array[String]:
	var l := lang if lang != "" else UiText.lang
	var out: Array[String] = []
	for n in shots:
		var p := "%s%s/%s.png" % [SHOT_DIR, l, n]
		out.append(p if ResourceLoader.exists(p) else "%szh/%s.png" % [SHOT_DIR, n])
	return out


## 467（作者 12-07 选 A）：正文里任意位置插图 —— 单独一行写 `{img:名字}`，图和页头截图同一个目录（[constant SHOT_DIR]`<语言>/<名字>.png`，
## 没有那一语言的图就用中文的）。[TextTemplate] 不认识这个记号、原样留着，百科屏画页时（[method expand_images]）换成图
const IMG_PATTERN := "\\{img:([A-Za-z0-9_\\-]+)\\}"


## 正文里插了哪些图（名字，按出现先后，不去重）
static func image_names(body: String) -> Array[String]:
	var out: Array[String] = []
	for m in TextTemplate.cached_regex(IMG_PATTERN).search_all(body):
		out.append(m.get_string(1))
	return out


## 一张图在某语言下的路径（那一语言没有就用中文的）。[param exists] 换成别的判断（编辑器里刚插进来、还没导入的图用文件在不在）
static func image_path(img: String, lang: String = "", exists: Callable = Callable()) -> String:
	var l := lang if lang != "" else UiText.lang
	var p := "%s%s/%s.png" % [SHOT_DIR, l, img]
	var has: bool = bool(exists.call(p)) if exists.is_valid() else ResourceLoader.exists(p)
	return p if has else "%szh/%s.png" % [SHOT_DIR, img]


## 把 `{img:名字}` 换成 BBCode 的图（宽 [param width]，高按比例；图本来就窄的照原宽，不拉大）。找不到的图整行去掉，不给玩家看记号
static func expand_images(bbcode: String, width: int, lang: String = "") -> String:
	var re := TextTemplate.cached_regex(IMG_PATTERN)
	var out := ""
	var at := 0
	for m in re.search_all(bbcode):
		out += bbcode.substr(at, m.get_start() - at)
		var p := image_path(m.get_string(1), lang)
		if ResourceLoader.exists(p):
			out += "[img width=%d]%s[/img]" % [mini(width, (load(p) as Texture2D).get_width()), p]
		at = m.get_end()
	return out + bbcode.substr(at)


## 去掉正文里的插图记号（搜索、比对纯文字用）
static func strip_images(body: String) -> String:
	return TextTemplate.cached_regex(IMG_PATTERN).sub(body, "", true)


## 467：`{link:页 id}` 指名链到另一页（编辑器的「链接到页」按钮；[method Encyclopedia.expand_links] 换成那页标题的链接）
const LINK_PATTERN := "\\{link:([A-Za-z0-9_:\\-]+)\\}"
## 插图与页链接两种记号（百科渲染时先拿出来、再放回去）
const MARK_PATTERN := "\\{(?:img|link):[A-Za-z0-9_:\\-]+\\}"


## 去掉插图记号；页链接只留 id（搜索用）
static func strip_marks(body: String) -> String:
	return TextTemplate.cached_regex(LINK_PATTERN).sub(strip_images(body), "$1", true)


func text_for(lang: String = "") -> String:
	var l := lang if lang != "" else UiText.lang
	var v := String(texts.get(l, ""))
	return v if v != "" else text


func where_for(lang: String = "") -> String:
	var v := String(wheres.get(lang if lang != "" else UiText.lang, ""))
	return v if v != "" else where


## 分类在当前语言下的名字
static func category_name(cat: String) -> String:
	return UiText.pick(CATEGORY_NAMES.get(cat, null), cat)
