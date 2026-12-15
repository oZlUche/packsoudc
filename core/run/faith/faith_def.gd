## 一个信仰体系（第 8 阶段 8-4，报告 081；作者定）：诸神里的一位、或将来的新教。内容种类 `faiths`。
##
## 信仰是道具的一级分类，**靠标签**（作者定的机制）：信仰道具都带 `faith` 标签，再带一个「信仰对象」标签 `faith:<id>`
## （新教也是 `faith` + 自己的 `faith:church`；标签这套词汇在道具层 [FaithTags]，背包与编译器得读它，它们不该认识信仰体系）。
## 本类只提供名字、阵营、说明与校验；机制在 [FaithState]，一个字段都不认具体的神。
## 「不信者」现在只是「没激活任何信仰」这个状态，将来加专门体系时同样走标签。
class_name FaithDef
extends Resource

enum Camp { GODS, CHURCH }

@export var id: StringName = &""
@export var display_name: String = ""
## 088：别的语言的名字，`{"en": "Knife"}`；界面用 [method Names.of] 取（当前语言没有就用 display_name）
@export var display_names: Dictionary = {}
## 诸神信仰 / 新教（皇帝扶持的一神教，与诸神互斥 —— 互斥由「只激活一个」天然成立）
@export var camp: Camp = Camp.GODS
## 信仰的对象（神的名字），给文字用
@export var god: String = ""
## 221 F5：别的语言的 god 与说明（{"en": …}）
@export var gods: Dictionary = {}
@export_multiline var description: String = ""
@export var descriptions: Dictionary = {}
## 388：核心机制的一句话（神恩区神像行写它；作者牌表顶上那一行）与别的语言（{"en": …}）。空 = 不写
@export var core_line: String = ""
@export var core_lines: Dictionary = {}
## 攒信力的行为（[FaithDeed] 构件）：这个信仰认哪些事、各给几点
@export var deeds: Array[FaithDeed] = []
## 093（作者表）：献祭品 —— 满足哪些条件的道具能献到神坛上换信力，各换多少；一件满足几条结算几次
@export var offerings: Array[OfferingRule] = []
## 093（作者表）：信仰级的效果（[FaithPerk] 构件）。作者 2026-11-30 删了信力等级：奉着这位神就全部生效
@export var perks: Array[FaithPerk] = []
## 095（作者定）：赐福模板 —— 哪些道具能被这位神赐福、赐福版长什么样（加载时派生成真实道具 `<id>_<神>`）
@export var blessings: Array[Blessing] = []
## 095：激活这个信仰时每走一步掷一次的概率，中了从包里能被赐福的道具里随机挑 1 件变成赐福版（作者 2026-12-05，报告 446：8%）；0 = 不转化
@export var convert_chance: float = 0.08


## 这个信仰的道具带的标签
func tag() -> StringName:
	return FaithTags.tag_of(id)


func matches(def: ItemDef) -> bool:
	return def != null and def.tags.has(tag())


## 093：这件道具能献祭吗（至少满足一条）
func accepts_offering(def: ItemDef) -> bool:
	if def != null and def.bag_homing:
		return false     # P06-2：旅人的旧背包不献祭
	for r in offerings:
		if r != null and (r as OfferingRule).matches(def):
			return true
	return false


## 093：献祭这件换多少信力（每满足一条结算一次；不能献 0）
func offering_value(def: ItemDef) -> int:
	if def != null and def.bag_homing:
		return 0     # P06-2：旅人的旧背包不献祭
	var total := 0
	for r in offerings:
		if r != null:
			total += (r as OfferingRule).value(def)
	if total > 0 and def != null and def.is_blessed() and def.faith_tag() == tag():
		total *= 2     # 095（作者定）：自己神的赐福版献回来算双倍
	return total


## 093：奉着这位神时生效的效果（作者 2026-11-30：不再分阶，全部生效）
func active_perks() -> Array[FaithPerk]:
	var out: Array[FaithPerk] = []
	for p in perks:
		if p != null:
			out.append(p)
	return out


## 献祭品各一句
func offerings_summary() -> String:
	var parts: Array[String] = []
	for r in offerings:
		if r != null:
			parts.append((r as OfferingRule).describe())
	return UiText.t("faith.perk_sep").join(parts)


## 装回全部定义：id → FaithDef，按 id 升序
static func load_all() -> Dictionary:
	var out := {}
	for res in ContentPaths.load_resources(ContentPaths.FAITHS):
		if res is FaithDef and (res as FaithDef).id != &"":
			out[(res as FaithDef).id] = res
	return out


## 388：核心机制那句话（当前语言）
func core_text(lang: String = "") -> String:
	return Names.pick(core_lines, core_line, lang)
