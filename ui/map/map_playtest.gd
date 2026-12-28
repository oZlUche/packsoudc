## 476：地图制作器和正式游戏之间递的条子 —— 试玩哪张图、回来时接着改哪张图。
## 放在这里而不是制作器目录：正式游戏要读它，制作器的脚本不能跟着进启动图。
##
## 只用内建类型：[code]ui/dev_nav.gd[/code] 按路径读它，类缓存坏着也得解析得了。
class_name MapPlaytest
extends RefCounted

const EDITOR := "res://ui/map_editor/map_editor.tscn"
const BENCH := "res://ui/trial/trial_bench.tscn"
const GAME := "res://ui/game/game.tscn"
const MAP_PATH := "user://map_playtest.json"
## 试玩用自己的一份存档，不碰玩家的
const RUN_PATH := "user://map_playtest_run.json"
const META_PATH := "user://map_playtest_meta.json"
const LOG_DIR := "user://map_playtest_calibration"

## 这次打开程序以来，试过的事件选过哪几项（[member MetaState.event_seen]）：试玩每次用新存档，这一样留着，才看得到「选过以后」的样子
static var seen := {}
## 要试玩的章节 id；空 = 这次不是试玩。游戏一进来就拿走
static var chapter: String = ""
## 离开制作器时手上的那张图：{graph: Dictionary, name, dir, dirty, chapter}；回到制作器就接着改
static var draft: Dictionary = {}
## 正在试玩：开发期导航的「返回」回制作器，不回启动选择器
static var playing := false
## 「返回」回哪个工具：制作器，或 477 的试用台
static var back := EDITOR
## 477：试用台挑的那个环节（[NodeTrial] 的字典）；空 = 试玩的是制作器的图
static var spec: Dictionary = {}


## 477：下一次进游戏直接站到这个环节上
static func request(p_spec: Dictionary) -> void:
	spec = p_spec
	chapter = String(p_spec["chapter"])
	back = BENCH


## 拿走试玩请求（拿过就没了）
static func take() -> String:
	var out := chapter
	chapter = ""
	playing = out != ""
	return out
