## MOD-630：升级选牌窗口的两层标题（外层标题条 + 面板里那一行）逐批从哪来、显不显、什么时候刷新（核查用，不改宿主）。
##
## 宿主：外层标题条只在开窗那一刻按「当前等级」写一次（1 级 = level.title_opening，否则 level.title % 当前等级），
## 之后同一个窗换批只刷新面板那一行（按这一批的级别与类型），面板那行在「只欠一张普通牌」时藏起来，默认外层已经写了级别。
## 副本：外层每批按这一批自己的级别写；面板那行普通牌一律不写级别（外层已写），质变 / 初种 / 甄选 / 改信照旧写。
## 本文件只算「应该是什么」与比对，不碰界面节点；读实际文字的那一半在 tools/mod_630_caption_*。
class_name Mod630Caption
extends RefCounted

## 开关：关掉只停本项核查
const SWITCH := &"ui.pick_caption_sync"


## 这一批的类型：opening_qual / qual / normal / seed / earth / convert
static func kind_of(cur: Dictionary) -> String:
	if cur.is_empty():
		return ""
	if bool(cur.get("convert", false)):
		return "convert"
	if bool(cur.get("earth_select", false)):
		return "earth"
	if bool(cur.get("seed", false)):
		return "seed"
	if bool(cur.get("qual", false)):
		return "opening_qual" if int(cur.get("level", 0)) <= 1 else "qual"
	return "normal"


## 面板那一行的文案键（宿主 LevelPickPanel.rebuild 的分支照抄）
static func inner_key(cur: Dictionary) -> String:
	match kind_of(cur):
		"convert":
			return "level.convert_pick"
		"earth":
			return "level.earth_select"
		"seed":
			return "level.seed_choice"
		"opening_qual":
			return "level.qual_opening"
		"qual":
			return "level.qual_of"
		"normal":
			return "level.pick_of"
	return ""


## 宿主：面板那一行显不显
static func inner_shown_host(cur: Dictionary, pending: int) -> bool:
	var k := kind_of(cur)
	return k in ["convert", "seed", "earth", "opening_qual", "qual"] or pending > 1


## 副本：普通牌的级别交给外层，面板那行只留质变 / 初种 / 甄选 / 改信
static func inner_shown_copy(cur: Dictionary, _pending: int) -> bool:
	return kind_of(cur) in ["convert", "seed", "earth", "opening_qual", "qual"]


## 宿主外层：开窗那一刻的等级
static func outer_host(level_at_open: int) -> Dictionary:
	if level_at_open > 1:
		return {"key": "level.title", "arg": level_at_open}
	return {"key": "level.title_opening", "arg": -1}


## 副本外层：这一批自己的级别（初种 / 甄选 / 改信用当前等级，开局那次质变写「进入对局」）
static func outer_copy(cur: Dictionary) -> Dictionary:
	var lv := int(cur.get("level", 1))
	if kind_of(cur) == "opening_qual" or lv <= 1:
		return {"key": "level.title_opening", "arg": -1}
	return {"key": "level.title", "arg": lv}


static func text(key: String, arg: int) -> String:
	if key == "":
		return ""
	var raw := UiText.t(key)
	return raw % arg if arg >= 0 and raw.contains("%d") else raw


## 面板那一行的文字（按宿主同一套参数）
static func inner_text(cur: Dictionary, repicks_left: int) -> String:
	var k := inner_key(cur)
	match kind_of(cur):
		"convert":
			return text(k, repicks_left)
		"qual", "normal":
			return text(k, int(cur.get("level", 0)))
	return text(k, -1)


## 外层写的级别（「进入对局」= 1）
static func outer_level(o: Dictionary) -> int:
	return int(o["arg"]) if int(o["arg"]) > 0 else 1


## 一批的判定：外层级别对不对得上这一批、单批有没有一处写级别、两处是否重复写同一个级别
static func judge(cur: Dictionary, outer: Dictionary, inner_shown: bool) -> Dictionary:
	var k := kind_of(cur)
	var lv := int(cur.get("level", 1))
	var batch_level := 1 if k == "opening_qual" else lv
	var o_lv := outer_level(outer)
	var says_level := o_lv == batch_level or (inner_shown and k in ["normal", "qual", "opening_qual"])
	var dup := inner_shown and k == "normal" and o_lv == batch_level
	return {"kind": k, "batch_level": batch_level, "outer_level": o_lv, "outer_ok": o_lv == batch_level or k in ["seed", "earth", "convert"],
		"level_shown": says_level, "dup": dup}


## 开关看法：写了 false 才关
static func on(switches: Dictionary) -> bool:
	return bool(switches.get(String(SWITCH), true)) if switches != null else true
