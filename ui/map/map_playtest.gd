## 476：地图制作器和正式游戏之间递的条子 —— 试玩哪张图、回来时接着改哪张图。
## 放在这里而不是制作器目录：正式游戏要读它，制作器的脚本不能跟着进启动图。
##
## 只用内建类型：[code]ui/dev_nav.gd[/code] 按路径读它，类缓存坏着也得解析得了。
class_name MapPlaytest
extends RefCounted

const EDITOR := "res://ui/map_editor/map_editor.tscn"
const GAME := "res://ui/game/game.tscn"
const MAP_PATH := "user://map_playtest.json"
## 试玩用自己的一份存档，不碰玩家的
const RUN_PATH := "user://map_playtest_run.json"
const META_PATH := "user://map_playtest_meta.json"
const LOG_DIR := "user://map_playtest_calibration"

## 要试玩的章节 id；空 = 这次不是试玩。游戏一进来就拿走
static var chapter: String = ""
## 离开制作器时手上的那张图：{graph: Dictionary, name, dir, dirty, chapter}；回到制作器就接着改
static var draft: Dictionary = {}
## 正在试玩：开发期导航的「返回」回制作器，不回启动选择器
static var playing := false


## 拿走试玩请求（拿过就没了）
static func take() -> String:
	var out := chapter
	chapter = ""
	playing = out != ""
	return out
