## MOD-589 分段报价：连走一条路（[脚下之后…终点]，地图屏 walk_path 给的那条）实际会在哪一步停下、这一段要花多少。
## 只用玩家已知的信息、只读（ActionPreview 本身不改状态、不抽随机数）：
## - 确定会停（certain）：途经走过的点时原「回到走过的点」（RunState._arrived_again）会开屏的三种 ——
##   上回选了「先回地图 / 再整理一下」的点（revisit_event，玩家自己选的）、商店点（回头再开店）、精英打赢后没开的宝箱（图上看得见）；
##   以及倒计时这一段走完就归零（顶栏数字 + 预览同一算法）、侵蚀必扣的体力扣光。
## - 可能中断（maybe）：看得见的猎手这一段走完可能够得着（猎手往哪走有随机）、侵蚀可能扣体力扣光。
## 停点之后的路不报价：走到停点要重新确认。不读点里没揭示的内容（事件是什么、宝箱里有什么）。
class_name Mod589Quote
extends RefCounted

const SHOP := "shop"
const EVENT := "revisit_event"
const CHEST := "elite_chest"
const COUNTDOWN := "countdown"
const VITALITY := "vitality"
const END := "end"
const HUNTER := "hunter"
const VITALITY_MAYBE := "vitality_maybe"


## 回到走过的点 [param id] 会不会开屏（照 RunState._arrived_again 的先后）
static func revisit_stop(run: RunState, id: int) -> String:
	var node := run.map.get_node(id)
	if node == null or run.travel.is_holding():
		return ""
	if bool(node.content.get("revisit_event", false)):
		return EVENT     # 选了「先回地图」的点宿主不记走过，到了照样再开
	if not node.is_visited():
		return ""
	if NodeEvents.effective_type(node) == &"shop":
		return SHOP
	if ChestPlacer.is_elite(node) and ChestPlacer.waiting(node):
		return CHEST
	return ""


static func plan(run: RunState, path: Array[int]) -> Dictionary:
	var out := {"path": path.duplicate(), "rows": [], "stop": -1, "why": "", "maybe": [], "seg": [] as Array[int], "seg_pre": {}, "full_pre": {}, "end_open": ""}
	if run == null or path.is_empty():
		return out
	out["full_pre"] = ActionPreview.of(run, path)
	var cd := CountdownModule.of(run)
	var left := cd.left() if cd != null and cd.has_countdown() else -1
	var vit := run.vitality.current if run.vitality != null else -1
	var prefix: Array[int] = []
	for i in path.size():
		var id: int = path[i]
		prefix.append(id)
		var p := ActionPreview.of(run, prefix)
		var row := {"i": i, "id": id, "type": String(NodeEvents.effective_type(run.map.get_node(id))), "visited": run.map.get_node(id).is_visited(),
			"actions": int(p.get(ActionPreview.ACTIONS, 0)), "countdown": int(p.get(ActionPreview.COUNTDOWN, -1)), "why": "", "maybe": []}
		var why := ""
		if left >= 0 and int(row["countdown"]) >= left:
			why = COUNTDOWN
		elif vit >= 0 and int(p.get(ActionPreview.VITALITY, 0)) >= vit:
			why = VITALITY
		elif i < path.size() - 1:
			why = revisit_stop(run, id)
		if not (p.get(ActionPreview.HUNTERS, []) as Array).is_empty():
			(row["maybe"] as Array).append(HUNTER)
		if vit >= 0 and int(p.get(ActionPreview.VITALITY, 0)) + int(p.get(ActionPreview.VITALITY_MAYBE, 0)) >= vit and why != VITALITY:
			(row["maybe"] as Array).append(VITALITY_MAYBE)
		row["why"] = why
		(out["rows"] as Array).append(row)
		for m in row["maybe"]:
			(out["maybe"] as Array).append({"i": i, "id": id, "why": m})
		if why != "":
			out["stop"] = i
			out["why"] = why
			break
	if int(out["stop"]) < 0:
		out["stop"] = path.size() - 1
		out["why"] = END
		out["end_open"] = revisit_stop(run, path[path.size() - 1])
	var seg: Array[int] = []
	for i in int(out["stop"]) + 1:
		seg.append(path[i])
	out["seg"] = seg
	out["seg_pre"] = ActionPreview.of(run, seg)
	return out


## 玩家能看的一行：停在第几步、为什么、这一段多少；可能中断的另列
static func text(q: Dictionary) -> String:
	if (q["path"] as Array).is_empty():
		return ""
	var stop := int(q["stop"])
	var s := ""
	if String(q["why"]) == END:
		s = "连走到终点（%d 步）" % (q["path"] as Array).size()
		if String(q.get("end_open", "")) != "":
			s += "（终点会再开屏：%s）" % why_text(String(q["end_open"]))
	else:
		s = "连走到第 %d 步停下（%s）" % [stop + 1, why_text(String(q["why"]))]
	var sp: Dictionary = q["seg_pre"]
	if not sp.is_empty():
		s += "，这一段行动 %d" % int(sp.get(ActionPreview.ACTIONS, 0))
		if int(sp.get(ActionPreview.COUNTDOWN, -1)) >= 0:
			s += "、倒计时 −%d" % int(sp[ActionPreview.COUNTDOWN])
	var maybes: Array[String] = []
	for m: Dictionary in q["maybe"]:
		maybe_line(maybes, "第 %d 步可能%s" % [int(m["i"]) + 1, why_text(String(m["why"]))])
	if not maybes.is_empty():
		s += "；" + "，".join(maybes)
	return s


static func maybe_line(into: Array[String], line: String) -> void:
	if not into.has(line):
		into.append(line)


static func why_text(w: String) -> String:
	match w:
		SHOP:
			return "回到商店会再开店"
		EVENT:
			return "上回选了先回地图，会再弹事件"
		CHEST:
			return "精英宝箱还没开"
		COUNTDOWN:
			return "倒计时归零"
		VITALITY:
			return "体力扣光"
		HUNTER:
			return "被猎手拦下"
		VITALITY_MAYBE:
			return "体力扣光"
	return w
