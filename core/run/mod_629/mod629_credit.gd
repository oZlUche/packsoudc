## MOD-629 「亲近自然」到达记账（只读）。宿主：MapTravel.apply 以「目的地还没标走过」判 first_visit，
## 选了「先回地图」的点不标走过（只记 revisit_event），回来又算首访 → on_node_entered 再加一次（35 → 70 → 105）。
## 本卡把每一次到达分开记：到达、事件完成、visited、first_visit、奖励来源（谁加的、加了多少）；
## 副本按「同一局同一地点首次进入只奖一次」重算累计（已奖过的点再来不奖），未完成事件照样能再进（本卡不碰 revisit_event）。
## 不改正式状态，不抽随机数。
class_name Mod629Credit
extends RefCounted

const NEAR := NatureCyclePerk.NEAR
const NEAR_UP := NatureCyclePerk.NEAR_UP
const NEAR_KEY := NatureCyclePerk.NEAR_KEY

const SRC_NONE := ""
const SRC_FIRST := "first"     # 头一回踩上
const SRC_AGAIN := "again"     # 先回地图后又走回来（宿主仍当首访）
const WHY_NO_CARD := "no_card"
const WHY_NOT_CALM := "not_calm"
const WHY_BATTLE := "battle_content"
const WHY_NOT_FIRST := "not_first"
const WHY_ZERO := "zero_hp"
const WHY_SEEN := "rewarded_before"     # 副本：这一局这个点已经奖过


## 这一次到达宿主会不会加、加多少（照 on_node_entered 的条件读，不写）：{give, hp, why}
static func host_gate(lv: LevelModule, node: MapNode, first_visit: bool) -> Dictionary:
	if lv == null or not lv.has_card(NEAR):
		return {"give": false, "hp": 0.0, "why": WHY_NO_CARD}
	if node == null or not NatureCyclePerk.CALM_TYPES.has(node.type):
		return {"give": false, "hp": 0.0, "why": WHY_NOT_CALM}
	if not first_visit:
		return {"give": false, "hp": 0.0, "why": WHY_NOT_FIRST}
	if NodeEvents.effective_type(node) in [&"battle", &"elite", &"core"]:
		return {"give": false, "hp": 0.0, "why": WHY_BATTLE}
	var hp := lv.god_value(NEAR_UP if lv.has_card(NEAR_UP) else NEAR, "hp")
	if hp <= 0.0:
		return {"give": false, "hp": 0.0, "why": WHY_ZERO}
	return {"give": true, "hp": hp, "why": ""}


## 副本重算：[param rows] 是到达记录（按顺序，每行带 run、node、gate、near_after 与宿主是否清零 cleared_before），
## 同一局同一个点只奖一次。返回每行 {copy_give, copy_near, copy_why} 与合计
static func replay(rows: Array) -> Dictionary:
	var seen := {}
	var near := 0.0
	var out: Array = []
	var run_id := ""
	for r: Dictionary in rows:
		if String(r.get("run", "")) != run_id:
			run_id = String(r.get("run", ""))
			seen = {}
			near = 0.0
		if bool(r.get("cleared_before", false)):
			near = 0.0
		var g: Dictionary = r["gate"]
		var key := "%s@%d" % [run_id, int(r["node"])]
		var give := bool(g["give"]) and not seen.has(key)
		var why := String(g["why"]) if not bool(g["give"]) else (WHY_SEEN if seen.has(key) else "")
		if give:
			seen[key] = true
			near += float(g["hp"])
		out.append({"copy_give": give, "copy_near": near, "copy_why": why})
	return {"rows": out, "near": near}


## 一行给人看的（中 / 英）
const TEXT := {
	"zh": {SRC_FIRST: "首访 +%s", SRC_AGAIN: "折返又算首访 +%s", "none": "不加", "copy": "只奖一次：%s", "total": "累计 %s"},
	"en": {SRC_FIRST: "first visit +%s", SRC_AGAIN: "came back, counted as first +%s", "none": "no bonus", "copy": "once only: %s", "total": "total %s"},
}


static func line(row: Dictionary, lang: String) -> String:
	var w: Dictionary = TEXT[lang]
	var src := String(row.get("source", SRC_NONE))
	var s := String(w[src]) % _n(float(row["gain"])) if src != SRC_NONE else String(w["none"])
	return "%s · %s" % [s, String(w["total"]) % _n(float(row["near_after"]))]


static func _n(v: float) -> String:
	return str(int(v)) if is_equal_approx(v, roundf(v)) else str(v)
