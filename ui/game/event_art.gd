## 433 对话插画：事件屏左页那张图找哪个文件。
##
## 每个会弹事件屏的事件对一个「画面键」，图放在 `assets/events/<键>.png`（1280×1344，见 docs/plans/2026-12-05-event-dialog-illustrations.md）。
## 教程的各页、同一件事的几种说法共用一张；表里没写的事件，键 = id 去掉 `event_` 前缀。
## 猎手的遭遇是现编的事件（[constant HunterSystem.ENCOUNTER_PREFIX] + 猎手 id），按猎手 id 找。
## 找图的先后：画面键的图 → 事件自己配的 `image` → 都没有就画占位（左页照样留给插图）
class_name EventArt
extends RefCounted

const DIR := "res://assets/events/"

## 事件 id（或猎手 id）→ 画面键；没写的按 [method key_for] 的默认规则
const KEYS := {
	&"briefing_legion": &"briefing", &"briefing_legion_skipped": &"briefing",
	&"tut_intro": &"ruin_edge",
	&"tut2_intro": &"crossroads", &"tut2_lesson": &"crossroads",
	&"search_default": &"search", &"search_again": &"search",
	&"tut_search_1": &"search", &"tut_search_1_again": &"search",
	&"tut_search_2": &"search", &"tut_search_2_again_1": &"search", &"tut_search_2_again_2": &"search",
	&"tut2_search_1": &"search", &"tut2_search_1_again": &"search",
	&"tut2_search_2": &"search", &"tut2_search_2_again_1": &"search", &"tut2_search_2_again_2": &"search",
	&"tut_search_1_done": &"search_done", &"tut2_search_1_done": &"search_done", &"tut2_search_2_done": &"search_done",
	&"tut_search_2_encounter": &"tut_encounter",     # 序章写死的是蛮兵拿剁肉刀，和随机遭遇那张（拾荒者）对不上，单画一张
	&"tut_battle": &"guarded_path", &"tut_elite": &"elite_gate",
	&"tut2_battle_cure": &"foe_apothecary", &"tut2_battle_heavy": &"foe_bruiser",
	&"tut2_battle_swarm": &"foe_skirmisher", &"tut2_battle_ward": &"foe_shieldbearer",
	&"extract_default": &"extract", &"tut_extract": &"extract", &"tut2_extract": &"extract",
	&"tut2_shop": &"crossroads",     # 作者 12-05：商店点直接开商店，不弹事件；只剩序章二的教学页，跟序章二其余几页共用
	&"event_refugee_weaver_slice": &"refugee_weaver",
	&"event_clock_windup_gift": &"clock_windup", &"event_clock_windup_snap": &"clock_windup",     # HOUR-EVENT-01：拧两圈的两种结果与上弦盒同一张
	&"event_ruin_armor_grip": &"ruin_armor", &"event_ruin_armor_wake": &"ruin_armor",     # RUINS-EVENT-01：扳开手的两种结果与铠甲同一张
	&"event_ford_line_hook": &"ford_line", &"event_ford_line_slip": &"ford_line",     # MAP05-F：扯线的两种结果与钓线同一张
	&"event_mine_lunch_good": &"mine_lunch", &"event_mine_lunch_bad": &"mine_lunch",     # EVENT-MORE-01：后续和起头同一张
	&"event_ford_mark_safe": &"ford_mark", &"event_ford_mark_crack": &"ford_mark",
	&"event_wood_ring_gift": &"wood_ring", &"event_wood_ring_wake": &"wood_ring",     # MAP06-F：走进圈里的两种结果与蘑菇圈同一张
	&"event_page_ruins": &"log_page", &"event_page_hourglass": &"log_page", &"event_page_ridge": &"log_page",
	&"event_page_mine": &"log_page", &"event_page_ford": &"log_page", &"event_page_wood": &"log_page", &"event_page_hulk": &"log_page",     # PAGES-01、PAGES-02：七页日志共用一张
	&"event_page_market": &"log_page", &"event_page_moving": &"log_page", &"event_page_well": &"log_page", &"event_page_bees": &"log_page",     # PAGES-03
	&"event_pages_home_later": &"pages_home",     # PAGES-02：与五页纸同一张
	&"event_donkey_home_fed": &"donkey_home",     # CHAIN-01：喂过的和没喂的同一张
	&"event_letter_home_read": &"letter_home", &"event_letter_gift": &"letter_home", &"event_letter_gift_wait": &"letter_home",     # CHAIN-02：树根中间那间屋子，前后同一张
	&"event_umbrella_return": &"umbrella_lend", &"event_umbrella_return_button": &"umbrella_lend", &"event_umbrella_return_lost": &"umbrella_lend", &"event_umbrella_gift": &"umbrella_lend",
	&"event_umbrella_gift_button": &"umbrella_lend", &"event_umbrella_gift_wait": &"umbrella_lend", &"event_umbrella_gift_button_wait": &"umbrella_lend",     # CHAIN-03：同一个檐下
	&"hunter_1": &"hunter_stalker", &"hunter_2": &"hunter_warden",
}


## 画面键：表里有就用表；猎手遭遇按猎手 id；其余去掉 `event_` 前缀
static func key_for(event_id: StringName) -> StringName:
	var id := String(event_id)
	if id.begins_with(HunterSystem.ENCOUNTER_PREFIX):
		id = id.substr(HunterSystem.ENCOUNTER_PREFIX.length()).get_slice("/", 0)
	if KEYS.has(StringName(id)):
		return KEYS[StringName(id)]
	return StringName(id.trim_prefix("event_"))


static func file_for(event_id: StringName) -> String:
	return DIR + String(key_for(event_id)) + ".png"


## 这个事件左页画哪张图（路径）：画面键的图在就用它，否则事件自己配的图，都没有返回空（画占位）
static func path_for(def: EventDef) -> String:
	if def == null:
		return ""
	var keyed := file_for(def.id)
	if EventImage.load_texture(keyed) != null:
		return keyed
	return def.image if EventImage.load_texture(def.image) != null else ""
