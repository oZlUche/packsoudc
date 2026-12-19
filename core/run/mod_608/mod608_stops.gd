## MOD-608 连走同时受三类限制时的首个停点（只读）：同一起点按前缀 1..n 各问一次 ActionPreview.of，逐步看
## - 体力耗尽（vitality）：侵蚀一定扣的体力累计到现有体力（旅程结算惩罚时就战败，[method MapTravel.apply] 里）；
## - 重进节点（revisit）：回到走过的点会再开屏（[method RunState._arrived_again]：上回选了「先回地图」的点、商店、没开的精英宝箱）；
## - 倒计时归零（countdown）：这一步之后倒计时累计扣到剩余（[signal RunState.stepped] → CountdownModule._on_stepped）。
## 同一步里宿主的先后：旅程结算（体力）→ 回到走过的点（重进）→ stepped（倒计时，只在仍在地图上时判）。
## 停点之后的步数、行动、倒计时与侵蚀不算进这一段（这一段 = 起点到停点，再问一次 ActionPreview.of）。
## 有概率的（侵蚀可能扣的体力、可能侵蚀 / 毁掉道具、看得见的猎手）与终点没揭示的内容只记「可能」，不当停点。
## 不改状态、不抽随机数（调用方前后核存档与随机流）。
class_name Mod608Stops
extends RefCounted

const P := preload("res://core/run/action_preview.gd")

const VITALITY := "vitality"
const COUNTDOWN := "countdown"
const EVENT := "revisit_event"
const SHOP := "shop"
const CHEST := "elite_chest"
const END := "end"
## 「可能」
const MAYBE_VITALITY := "vitality_maybe"
const MAYBE_ITEM := "item_maybe"
const MAYBE_LOSS := "loss_maybe"
const MAYBE_HUNTER := "hunter"
const MAYBE_UNSEEN := "unseen"
## 同一步里宿主结算的先后（体力在旅程里、重进在 _after_move、倒计时在 stepped）
const ORDER := [VITALITY, "revisit", COUNTDOWN]


## 同一步几类都到线时哪一类说了算（真实地图实测，见记录）：体力见底 = 当场战败，倒计时那一步因不在地图上不再判、重进的事件不弹；
## 没有体力、有倒计时 = 倒计时判负，重进的屏排着没弹就到结算；只有重进 = 开屏、连走停下
static func outcome(hits: Array) -> String:
	if hits.has(VITALITY):
		return VITALITY
	if hits.has(COUNTDOWN):
		return COUNTDOWN
	return String(hits[0]) if not hits.is_empty() else ""


## 回到走过的点 [param id] 会不会再开屏（照 RunState._arrived_again 的先后）；"" = 不会
static func revisit_kind(run: RunState, id: int) -> String:
	var node := run.map.get_node(id)
	if node == null or run.travel.is_holding():
		return ""
	if bool(node.content.get("revisit_event", false)):
		return EVENT
	if not node.is_visited():
		return ""
	if NodeEvents.effective_type(node) == &"shop":
		return SHOP
	if ChestPlacer.is_elite(node) and ChestPlacer.waiting(node):
		return CHEST
	return ""


static func is_revisit(kind: String) -> bool:
	return kind == EVENT or kind == SHOP or kind == CHEST


## {path, rows[{k, id, cum_actions, cum_countdown, cum_vit, cum_vit_maybe, hits[], maybe[]}], stop（第几步，1 起）, first（说了算的那类，见 [method outcome]）,
##  hits（这一步到线的几类，宿主先后）, also（同一步也到线、但不生效的其余几类）, seg, seg_pre, full_pre, dropped{steps, actions, countdown, vit, item_layer}, vit_now, left}
static func plan(run: RunState, path: Array[int]) -> Dictionary:
	var out := {"path": path.duplicate(), "rows": [], "stop": 0, "first": "", "hits": [], "also": [], "seg": [] as Array[int], "seg_pre": {}, "full_pre": {},
		"dropped": {}, "vit_now": -1, "left": -1}
	if run == null or path.is_empty():
		return out
	var full := ActionPreview.of(run, path)
	out["full_pre"] = full
	if full.is_empty():
		return out
	var cd := CountdownModule.of(run)
	var left := cd.left() if cd != null and cd.has_countdown() and not cd.paused else -1
	var vit := run.vitality.current if run.vitality != null else -1
	out["vit_now"] = vit
	out["left"] = left
	var prefix: Array[int] = []
	for i in path.size():
		var id: int = path[i]
		prefix.append(id)
		var p := ActionPreview.of(run, prefix)
		var row := {"k": i + 1, "id": id, "type": String(NodeEvents.effective_type(run.map.get_node(id))), "visited": run.map.get_node(id).is_visited(),
			"cum_actions": int(p[P.ACTIONS]), "cum_countdown": int(p[P.COUNTDOWN]), "cum_vit": int(p[P.VITALITY]), "cum_vit_maybe": int(p[P.VITALITY_MAYBE]),
			"item_layer": int(p[P.ITEM_LAYER]), "item_loss": int(p[P.ITEM_LOSS]), "hits": [], "maybe": []}
		var hits: Array = row["hits"]
		if vit >= 0 and int(p[P.VITALITY]) > 0 and int(p[P.VITALITY]) >= vit:
			hits.append(VITALITY)
		var rk := revisit_kind(run, id)
		if rk != "":
			hits.append(rk)
		if left >= 0 and int(p[P.COUNTDOWN]) >= left:
			hits.append(COUNTDOWN)
		var maybe: Array = row["maybe"]
		if not hits.has(VITALITY) and vit >= 0 and int(p[P.VITALITY_MAYBE]) > 0 and int(p[P.VITALITY]) + int(p[P.VITALITY_MAYBE]) >= vit:
			maybe.append(MAYBE_VITALITY)
		if not (p[P.HUNTERS] as Array).is_empty():
			maybe.append(MAYBE_HUNTER)
		if not run.map.get_node(id).is_visited():
			maybe.append(MAYBE_UNSEEN)     # 没去过的点里有什么不说，只说「可能」
		(out["rows"] as Array).append(row)
		if not hits.is_empty() and int(out["stop"]) == 0:
			out["stop"] = i + 1
			out["first"] = outcome(hits)
			out["hits"] = hits.duplicate()
			out["also"] = hits.filter(func(h: Variant) -> bool: return String(h) != String(out["first"]))
			break
	if int(out["stop"]) == 0:
		out["stop"] = path.size()
		out["first"] = END
	var seg: Array[int] = []
	for i in int(out["stop"]):
		seg.append(path[i])
	out["seg"] = seg
	var sp := ActionPreview.of(run, seg)
	# 道具侵蚀在 ActionPreview 里是「最高档」，也不看身上有没有能被侵蚀的：没有就什么也不会发生（ErodeItemLayer 没合格道具什么也不做），这一段不报
	var rows_: Array = out["rows"]
	var last: Dictionary = rows_[rows_.size() - 1]
	var room := -1
	var targets := 0
	if run.board != null:
		for inst in run.board.items():
			if ItemErosion.eligible(inst):
				targets += 1
				var rm := ItemErosion.limit(inst) - ItemErosion.count(inst)
				room = rm if room < 0 else mini(room, rm)
	out["item_targets"] = targets
	out["no_item_target"] = targets == 0 and int(sp[P.ITEM_LAYER]) > 0
	if bool(out["no_item_target"]):
		sp = sp.duplicate()
		sp[P.ITEM_LAYER] = 0
	elif int(sp[P.ITEM_LAYER]) > 0:
		# 挑哪一件随机：这一段侵蚀道具的步数够把最快到上限那件侵蚀到头 = 可能毁掉一件（到上限那一次永久损毁）
		var layered := 0
		for r: Dictionary in rows_:
			if int(r["item_layer"]) > 0:
				layered += 1
		out["item_room"] = room
		out["item_steps"] = layered
		if int(sp[P.ITEM_LAYER]) == 1:
			(last["maybe"] as Array).append(MAYBE_ITEM)
		if room > 0 and room <= layered:
			(last["maybe"] as Array).append(MAYBE_LOSS)
	out["seg_pre"] = sp
	out["dropped"] = {"steps": path.size() - seg.size(), "actions": int(full[P.ACTIONS]) - int(sp[P.ACTIONS]),
		"countdown": int(full[P.COUNTDOWN]) - int(sp[P.COUNTDOWN]) if int(full[P.COUNTDOWN]) >= 0 else -1,
		"vit": int(full[P.VITALITY]) - int(sp[P.VITALITY]), "item_layer_full": int(full[P.ITEM_LAYER]), "item_layer_seg": int(sp[P.ITEM_LAYER]),
		"item_loss_full": int(full[P.ITEM_LOSS]), "item_loss_seg": int(sp[P.ITEM_LOSS])}
	if out.has("item_room"):
		var layered_full := 0
		for k in range(1, path.size() + 1):
			if int(ActionPreview.of(run, path.slice(0, k) as Array[int])[P.ITEM_LAYER]) > 0:
				layered_full += 1
		(out["dropped"] as Dictionary)["item_steps_full"] = layered_full
	return out


## 这一段所有「可能」（去重，按出现先后）：[{k, why}]
static func maybes(q: Dictionary) -> Array:
	var out: Array = []
	var seen := {}
	for r: Dictionary in q["rows"]:
		for m in r["maybe"]:
			if not seen.has(m):
				seen[m] = true
				out.append({"k": int(r["k"]), "why": String(m)})
	return out
