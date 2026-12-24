## 一个在图上活着的猎手（069）：在哪、是哪一种、领地、状态。纯状态，跟着存档；行为在 [HunterSystem] 与构件里。
class_name Hunter
extends RefCounted

var uid: int = 0
var def_id: StringName = &""
var node_id: int = -1
var home_id: int = -1
var alive: bool = true
## 领地：能走的点。空 = 整张图
var territory: Array[int] = []
## 还有几步不追（逃跑成功、退走之后）
var cooldown: int = 0
## 驻守（输了被赶走之后它不动）
var guarding: bool = false
## 玩家现在在它的感知范围内（进入那一刻提示一次）
var sensed: bool = false
## 134：生成时选定的战败结果档（[HunterLossOption.id]）。空 = 旧存档，按第一档
var loss_id: StringName = &""
## HUNTER-02：是这张图的本地猎手时他的敌人 id（出现时定，[LocalHunter]）；空 = 照旧从池里抽
var local: StringName = &""
## 320 A10：追击累计（百分数，满一百多走一步；最多攒满一次）
var chase: int = 0
## 320 A10 诊断：原有移动走了几步、追击多走了几步
var moved: int = 0
var chased: int = 0

## CHEST-01：听见哪个点的铃响，正往那边走；-1 = 没有
var heard: int = -1

## HUNTER-04：他自己的事（空 = 普通猎手）；收拾的人那辆板车
var errand: Dictionary = {}
var cart: GridInventory = null
## ESCAPE-BAG-01：扔逃生袋引开，还有几次不走
var stalled: int = 0


func is_errand() -> bool:
	return not errand.is_empty()


func to_dict() -> Dictionary:
	var out := {"uid": uid, "def": String(def_id), "node": node_id, "home": home_id, "alive": alive,
		"territory": territory.duplicate(), "cooldown": cooldown, "guarding": guarding, "sensed": sensed, "loss": String(loss_id),
		"chase": chase, "moved": moved, "chased": chased, "local": String(local)}
	if stalled > 0:
		out["stalled"] = stalled
	if heard >= 0:
		out["heard"] = heard
	if is_errand():
		out["errand"] = errand.duplicate(true)
	if cart != null:
		out["cart"] = cart.to_dict()
	return out


static func from_dict(d: Dictionary) -> Hunter:
	var h := Hunter.new()
	h.uid = int(d.get("uid", 0))
	h.def_id = StringName(String(d.get("def", "")))
	h.node_id = int(d.get("node", -1))
	h.home_id = int(d.get("home", -1))
	h.alive = bool(d.get("alive", true))
	for id in d.get("territory", []):
		h.territory.append(int(id))
	h.cooldown = int(d.get("cooldown", 0))
	h.guarding = bool(d.get("guarding", false))
	h.sensed = bool(d.get("sensed", false))
	h.loss_id = StringName(String(d.get("loss", "")))
	h.chase = int(d.get("chase", 0))
	h.local = StringName(String(d.get("local", "")))
	h.moved = int(d.get("moved", 0))
	h.chased = int(d.get("chased", 0))
	h.stalled = int(d.get("stalled", 0))
	h.heard = int(d.get("heard", -1))
	h.errand = (d["errand"] as Dictionary).duplicate(true) if d.get("errand") is Dictionary else {}
	return h
