## P07-L1-21：马库斯背包里拖军功牌时，松手前说清楚落下去会怎样（候选开关「军功换位预览」，默认关）。
## 拿起前（牌还在棋盘上）按当时的棋盘拍一份副本、记下这一局、角色、牌的实例、点数和原位；拖着走到一个合法落点时，
## 在副本上用 L2-20 的纯比较（[P07MarcusHonorPreview]）比原位与落点：阶位、包内空格前后、按实例新增 / 保留 / 失去受益。
## 只读：不发物、不写档、不升阶、不动随机数；落点合不合法仍由原拖放判断（这里只在原判断说「行」的落点上出预测）。
## 拖动途中棋盘、点数或角色变了，旧预测作废（[method fresh]）
class_name P07MarcusHonorRun
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const CHARACTER := &"marcus"

var run: RunState = null
var uid := -1
var character: StringName = &""
var points := 0
var origin := Vector2i.ZERO
## 真实的那枚牌（拖着时不在棋盘上，点数照样从它读）
var pin: ItemInstance = null
## 拿起前的棋盘副本（牌还在原位）；所有比较都在它上面做
var board: GridInventory = null
var _sign := ""
## 最近一次合法落点的预测（[method predict]）；拒绝 / 作废 / 回到原位时清空
var last: Dictionary = {}


## 这一局适用：开关开着、实际角色是马库斯
static func applies(p_run: RunState, on: bool) -> bool:
	return on and p_run != null and p_run.character != null and p_run.character.id == CHARACTER


## 拿起前：这件是棋盘上的军功牌才建；别的物品、别的角色、开关关着 = null（界面、移动一切照旧）
static func begin(p_run: RunState, p_uid: int, on: bool) -> P07MarcusHonorRun:
	if not applies(p_run, on) or not p_run.board.has_item(p_uid):
		return null
	var real := P.pin_of(p_run.board, p_uid)
	if real == null or real.def.id != P.PIN_ID:
		return null
	var h := P07MarcusHonorRun.new()
	h.pin = real
	h.run = p_run
	h.uid = p_uid
	h.character = p_run.character.id
	h.points = GrowthProfile.honor_of(real)
	h.origin = real.origin
	h.board = p_run.board.layout_copy()
	h._sign = h._signature()
	return h


## 现场指纹：除这枚牌外各件的位置与朝向、各件的点数，加上角色。拖着时真棋盘上没有这枚牌，所以不算它
func _signature() -> String:
	var parts: Array = []
	for inst: ItemInstance in run.board.items():
		if inst.uid == uid:
			continue
		parts.append("%d:%s:%d,%d:%d" % [inst.uid, inst.def.id, inst.origin.x, inst.origin.y, inst.rotation])
	parts.sort()
	return "%s|%d|%s" % [run.character.id if run.character != null else &"", GrowthProfile.honor_of(pin), ",".join(parts)]


## 拿起之后棋盘、点数、角色都没变（变了旧预测作废）
func fresh() -> bool:
	return run != null and run.character != null and run.character.id == character and _signature() == _sign


## 落点 [param at] 的预测：原判断说「行」时才叫。回到原位、作废、比较拒绝都返回空并清掉上一个预测
func predict(at: Vector2i, lang: String = "") -> Dictionary:
	last = {}
	if not fresh() or at == origin:
		return {}
	var cmp := P.preview(board, uid, points, at, lang if lang != "" else UiText.lang)
	if not bool(cmp.get("ok", false)):
		return {}
	last = cmp
	return cmp


## 预测的一行（拖动残影下面那张纸签）：「军功牌 银阶 · 包内空格 17 → 16 · 受益 +1 留 2 失 0」
func line(cmp: Dictionary = {}) -> String:
	var c := cmp if not cmp.is_empty() else last
	if c.is_empty():
		return ""
	var a: Dictionary = c["after"]
	var b: Dictionary = c["before"]
	return tx("line_pos" if bool(a["position_only"]) else "line") % [String(a["name"]), int(b["free"]), int(a["free"]), (c["gained"] as Array).size(), (c["kept"] as Array).size(), (c["lost"] as Array).size()]


## A2：同屏那几行（[P07MarcusHonorRunNote]）—— 阶位与下一阶、包内空格前后、圈内加成、按实例新增 / 保留 / 失去，
## 铜阶写「只有位置」，最后一句写操练与协防不跟着圈走。[param names] = uid → 名字（同名两件各写一次）
func rows(names: Dictionary, cmp: Dictionary = {}) -> Array[String]:
	var c := cmp if not cmp.is_empty() else last
	var out: Array[String] = []
	if c.is_empty():
		return out
	var a: Dictionary = c["after"]
	var b: Dictionary = c["before"]
	if int(a["next_after"]) < 0:
		out.append(tx("stage_full") % [String(a["name"]), int(a["points"])])
	else:
		out.append(tx("stage") % [String(a["name"]), int(a["points"]), String(a["next_name"]), int(a["left"])])
	out.append(tx("free") % [int(b["free"]), int(a["free"])])
	if bool(a["position_only"]):
		out.append(P.text("position_only", _lang()))
	else:
		out.append(tx("mods") % P.mods_text(a["mods"], _lang()))
	var any := false
	for key in ["gained", "kept", "lost"]:
		var list: Array = c[key]
		if list.is_empty():
			continue
		any = true
		var who: Array[String] = []
		for r in list:
			who.append(String(names.get(int(r["uid"]), r["id"])))
		out.append(tx(key + ("_pos" if bool(a["position_only"]) else "")) % tx("sep").join(who))
	if not any:
		out.append(tx("nobody"))
	out.append(tx("drill"))
	return out


## A2：棋盘上的符号 —— 落点的圈（实际覆盖格）与每件受影响的武器：{cells, gained, kept, lost}（uid 列表）
func marks(cmp: Dictionary = {}) -> Dictionary:
	var c := cmp if not cmp.is_empty() else last
	if c.is_empty():
		return {}
	var out := {"cells": ((c["after"] as Dictionary)["cells"] as Array).duplicate()}
	for key in ["gained", "kept", "lost"]:
		var ids: Array = []
		for r in c[key]:
			ids.append(int(r["uid"]))
		out[key] = ids
	return out


static func _lang() -> String:
	return "en" if UiText.lang == "en" else "zh"


const TEXT := {
	"line": ["军功牌 %s · 包内空格 %d → %d · 受益 +%d 留 %d 失 %d", "Phalera %s · free bag cells %d → %d · gain %d keep %d lose %d"],
	"line_pos": ["军功牌 %s · 包内空格 %d → %d · 圈内 +%d 留 %d 出 %d", "Phalera %s · free bag cells %d → %d · circle +%d keep %d out %d"],
	"stage": ["军功牌 %s阶（%d 点，到 %s 还差 %d）", "Phalera %s (%d Honor, %s in %d)"],
	"stage_full": ["军功牌 %s阶（%d 点，已满）", "Phalera %s (%d Honor, full)"],
	"free": ["挪过去：包内空格 %d → %d", "If moved: free bag cells %d → %d"],
	"mods": ["圈内武器：%s", "Weapons in the circle: %s"],
	"gained": ["新受益：%s", "Gain: %s"],
	"kept": ["仍受益：%s", "Keep: %s"],
	"lost": ["不再受益：%s", "Lose: %s"],
	"gained_pos": ["进圈：%s", "Into the circle: %s"],
	"kept_pos": ["仍在圈内：%s", "Still in the circle: %s"],
	"lost_pos": ["出圈：%s", "Out of the circle: %s"],
	"nobody": ["圈内没有武器", "No weapon in the circle"],
	"sep": ["、", ", "],
	"drill": ["操练、协防不跟着军功牌走", "Drill and Guard do not follow the Phalera"],
}


static func tx(key: String) -> String:
	var row: Array = TEXT[key]
	return String(row[1 if UiText.lang == "en" else 0])
