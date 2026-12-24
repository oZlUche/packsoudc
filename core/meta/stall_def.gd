## 270（作者 2026-10-31 12:01 / 12:58）：集市的一个摊位。五个固定摊（药铺 / 粮铺 / 兵器铺 / 甲胄铺 / 杂货铺）按标签自动列货单、
## 稀有度到集市本级上限（[method Market.catalogue]），买了不减；散货摊（`fixed` 为假）是原来的木凉棚，随机进战斗道具（[method Market.restock]）。
##
## 走内容管线：`data/authoring/market_stalls/*.json` → `data/market_stalls/*.tres`（[method Market.stalls]）。加新道具贴对标签就自动上架
class_name StallDef
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
## 别的语言的摊名（`{"en": "Apothecary"}`，[Names]）
@export var display_names: Dictionary = {}
## 左列摊位键的先后（小的在上）
@export var order: int = 0
## 固定摊：货单固定、不断货；假 = 散货摊（随机、能换货、能锁）
@export var fixed: bool = true
## 带其中一个标签就进这个摊的货单（散货摊不看，看 [member MarketRules.battle_tags]）
@export var tags: Array[StringName] = []
## 355：点名常备、不看标签的几件（粮铺常备几样一格的小食材）
@export var extra_ids: Array[StringName] = []
## 作者 2026-11-30：常备货 —— 点名、不看标签，也不受本级稀有度上限（1 级就卖）。杂货铺靠它常备铁匠铺 1 级基础配方的料，
## 新玩家接了「照抄也要做得出」能直接买齐（项目原则：接委托不依赖当下能否完成）
@export var staple_ids: Array[StringName] = []
## 到了几级才常备的货（`{道具 id: 集市级数}`）：不看标签和稀有度上限，价钱照旧。杂货铺二级起卖钢锭
@export var staple_from: Dictionary = {}
## 点名不进这个摊（集市整体的排除在 [member MarketRules.excluded_ids]）
@export var excluded_ids: Array[StringName] = []


## 这一件在 [param lv] 级是不是常备
func is_staple(item_id: StringName, lv: int) -> bool:
	return staple_ids.has(item_id) or (staple_from.has(String(item_id)) and lv >= int(staple_from[String(item_id)]))
