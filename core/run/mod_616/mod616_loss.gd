## MOD-616 连走穿过不同侵蚀深度时的道具损毁预告（只读）。
## 逐步：照 ActionPreview._preview 的同一套数在副本上走（报价 → 行动累计 → 侵蚀推进 → 途经点与目的地），每个落脚点按它这一步时的实际深度
## 过「侵蚀道具」（ErodeItemLayer）的门（开关 / 起始层 / 仅终局 / 概率；走进来才算），记这一步一定 / 可能侵蚀几次。
## 首个确定停点：体力一定扣光、回到会再开屏的点、倒计时归零（宿主先后：体力 → 重进 → 倒计时），停点之后的步不算。
## 判毁：身上能被侵蚀的道具各还差几层到上限（没被侵蚀过的按这一效果的 limit），一定侵蚀 k 次、可能再多 m 次：
## - 可能毁：有一件还差的层数 ≤ k + m（全落在它身上）；
## - 一定毁：k > Σ(还差 − 1)（每件都留一层也放不下 k 次）；
## - 毁掉的那件从候选里移出（宿主 destroy_item），之后的侵蚀落到别的件上；全毁了之后的侵蚀什么也不做。
## 对照（前缀最高档）：按前缀 1..k 问 ActionPreview.of，前缀里出现过「侵蚀道具」之后每一步都算一次，最快到上限那件够了就报可能毁。
## 不改状态、不抽随机数（调用方前后核存档与随机流）；挑哪一件不说。
class_name Mod616Loss
extends RefCounted

const P := preload("res://core/run/action_preview.gd")

const NONE := "none"     # 这一段没有侵蚀道具（或没有能被侵蚀的道具）
const SAFE := "safe"     # 侵蚀但不可能毁
const MAYBE := "maybe"     # 可能毁
const SURE := "sure"     # 一定毁

const STOP_VITALITY := "vitality"
const STOP_REVISIT := "revisit"
const STOP_COUNTDOWN := "countdown"
const STOP_END := "end"


#region 道具
## 身上能被侵蚀的道具还差几层到上限：[{uid, count, limit, left}]（按 uid 升序；挑哪件不说，这里只给调用方核）
static func targets(run: RunState, fallback_limit: int = ItemErosion.DEFAULT_LIMIT) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.board == null:
		return out
	for inst in run.board.items():
		var it := inst as ItemInstance
		if not ItemErosion.eligible(it):
			continue
		var lim := int(it.state.get(ItemErosion.LIMIT_KEY, maxi(1, fallback_limit)))
		out.append({"uid": it.uid, "count": ItemErosion.count(it), "limit": lim, "left": maxi(1, lim - ItemErosion.count(it))})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["uid"]) < int(b["uid"]))
	return out


## 判毁：[param lefts] 各件还差几层，[param k] 一定侵蚀次数，[param m] 可能再多的次数
static func verdict(lefts: Array, k: int, m: int = 0) -> String:
	if lefts.is_empty() or k + m <= 0:
		return NONE
	var room := 0
	var low := 1 << 30
	for l in lefts:
		room += int(l) - 1
		low = mini(low, int(l))
	if k > room:
		return SURE
	if low <= k + m:
		return MAYBE
	return SAFE


## 小例枚举：[param lefts] 各件还差几层，侵蚀 [param k] 次，每次在还在的件里等权挑一件（毁掉的移出）。
## 返回 {seqs 合法序列数, min 最少毁几件, max 最多毁几件, p_any 至少毁一件的概率}
static func enumerate(lefts: Array, k: int) -> Dictionary:
	var acc := {"seqs": 0, "min": 1 << 30, "max": 0, "p_any": 0.0}
	_walk_enum(lefts.duplicate(), k, 0, 1.0, acc)
	if int(acc["seqs"]) == 0:
		acc["min"] = 0
	return acc


static func _walk_enum(alive: Array, k: int, lost: int, p: float, acc: Dictionary) -> void:
	if k == 0 or alive.is_empty():
		acc["seqs"] = int(acc["seqs"]) + 1
		acc["min"] = mini(int(acc["min"]), lost)
		acc["max"] = maxi(int(acc["max"]), lost)
		if lost > 0:
			acc["p_any"] = float(acc["p_any"]) + p
		return
	for i in alive.size():
		var nxt := alive.duplicate()
		var l := int(nxt[i]) - 1
		if l <= 0:
			nxt.remove_at(i)
			_walk_enum(nxt, k - 1, lost + 1, p / alive.size(), acc)
		else:
			nxt[i] = l
			_walk_enum(nxt, k - 1, lost, p / alive.size(), acc)
#endregion


#region 逐步
## 「侵蚀道具」效果（没有 = null）
static func layer_effect(run: RunState) -> ErodeItemLayer:
	var f: ErosionField = run.travel.erosion if run != null and run.travel != null else null
	if f == null or f.mechanic == null:
		return null
	for e in f.mechanic.effects:
		if e is ErodeItemLayer:
			return e as ErodeItemLayer
	return null


## 这一个落脚点：0 不侵蚀道具 / 1 可能 / 2 一定
static func gate(e: ErodeItemLayer, depth: int, total_now: bool) -> int:
	if e == null or not e.enabled or depth < 0 or depth < e.from_depth or (e.only_total and not total_now) or e.chance <= 0.0:
		return 0
	return 2 if e.chance >= 1.0 else 1


## 逐步实际深度：[{k, id, total, bands, stops: [{id, band, depth, hit}], sure, maybe}]（不停在停点，整条路）
static func rows(run: RunState, path: Array[int]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.travel == null or run.map == null or path.is_empty():
		return out
	var travel := run.travel
	var field: ErosionField = travel.erosion
	var e := layer_effect(run)
	var paused := field != null and field.paused()
	var total := travel.clock.total if travel.clock != null else 0
	var paid := travel.paid_steps
	var bands := field.eroded_bands if field != null else -1
	var next_at := field.next_at_action if field != null else 0
	var at := travel.current_id
	for i in path.size():
		var to: int = path[i]
		var it := MapNavigator.resolve_step(run.map, at, to)
		if it == null or it.action_cost < 0:
			return [] as Array[Dictionary]
		var bill := travel.quote(it, paid)
		paid = bill.paid
		total += int(bill.actions)
		var row := {"k": i + 1, "id": to, "total": total, "bands": bands, "stops": [], "sure": 0, "maybe": 0}
		if field != null and field.mechanic != null and not paused:
			while bands < field.max_band and run.module_actions(&"erosion", total) >= next_at:
				bands += 1
				next_at += maxi(1, field.mechanic.interval_actions)
			row["bands"] = bands
			var ids: Array[int] = it.passes_through.duplicate()
			ids.append(to)
			for id in ids:
				var node := run.map.get_node(id)
				var depth := bands - node.erosion_band if node != null and bands >= 0 and node.erosion_band <= bands else -1
				var g := gate(e, depth, bands >= field.max_band)
				(row["stops"] as Array).append({"id": id, "band": node.erosion_band if node != null else -1, "depth": depth, "hit": g})
				if g == 2:
					row["sure"] = int(row["sure"]) + 1
				elif g == 1:
					row["maybe"] = int(row["maybe"]) + 1
		out.append(row)
		at = to
	return out


## 回到走过的点会不会再开屏（照 RunState._arrived_again）
static func revisit(run: RunState, id: int) -> bool:
	var node := run.map.get_node(id)
	if node == null or run.travel.is_holding():
		return false
	if bool(node.content.get("revisit_event", false)):
		return true
	if not node.is_visited():
		return false
	return NodeEvents.effective_type(node) == &"shop" or (ChestPlacer.is_elite(node) and ChestPlacer.waiting(node))


## 首个确定停点：{stop 第几步（1 起）, why}（按前缀问 ActionPreview.of，同一步宿主先后体力 → 重进 → 倒计时）
static func first_stop(run: RunState, path: Array[int]) -> Dictionary:
	var cd := CountdownModule.of(run)
	var left := cd.left() if cd != null and cd.has_countdown() and not cd.paused else -1
	var vit := run.vitality.current if run.vitality != null else -1
	for i in path.size():
		var p := ActionPreview.of(run, path.slice(0, i + 1) as Array[int])
		if p.is_empty():
			return {"stop": 0, "why": ""}
		if vit >= 0 and int(p[P.VITALITY]) > 0 and int(p[P.VITALITY]) >= vit:
			return {"stop": i + 1, "why": STOP_VITALITY}
		if revisit(run, path[i]):
			return {"stop": i + 1, "why": STOP_REVISIT}
		if left >= 0 and int(p[P.COUNTDOWN]) >= left:
			return {"stop": i + 1, "why": STOP_COUNTDOWN}
	return {"stop": path.size(), "why": STOP_END}


## 前缀最高档估算（对照）：前缀 1..stop 里 ActionPreview.of 报「侵蚀道具」的步数
static func prefix_steps(run: RunState, path: Array[int], stop: int) -> int:
	var n := 0
	for i in stop:
		if int(ActionPreview.of(run, path.slice(0, i + 1) as Array[int])[P.ITEM_LAYER]) > 0:
			n += 1
	return n


## 整个判断：{rows, stop, why, sure, maybe, lefts, verdict, prefix_steps, prefix_verdict, over（前缀报可能、逐步判不可能）, under, host_layer, host_lines}
static func plan(run: RunState, path: Array[int]) -> Dictionary:
	var out := {"path": path.duplicate(), "rows": [], "stop": 0, "why": "", "sure": 0, "maybe": 0, "lefts": [], "verdict": NONE,
		"prefix_steps": 0, "prefix_verdict": NONE, "over": false, "under": false, "host_layer": 0, "host_lines": ""}
	if run == null or path.is_empty():
		return out
	var full := ActionPreview.of(run, path)
	if full.is_empty():
		return out
	out["host_layer"] = int(full[P.ITEM_LAYER])
	out["host_lines"] = ActionPreview.lines(full)
	var rs := rows(run, path)
	out["rows"] = rs
	var st := first_stop(run, path)
	var stop := int(st["stop"])
	out["stop"] = stop
	out["why"] = st["why"]
	var k := 0
	var m := 0
	for i in stop:
		k += int(rs[i]["sure"])
		m += int(rs[i]["maybe"])
	out["sure"] = k
	out["maybe"] = m
	var e := layer_effect(run)
	var lefts: Array = targets(run, e.limit if e != null else ItemErosion.DEFAULT_LIMIT).map(func(d: Dictionary) -> int: return int(d["left"]))
	out["lefts"] = lefts
	out["verdict"] = verdict(lefts, k, m)
	var ps := prefix_steps(run, path, stop)
	out["prefix_steps"] = ps
	var low := 1 << 30
	for l in lefts:
		low = mini(low, int(l))
	out["prefix_verdict"] = NONE if lefts.is_empty() or ps == 0 else (MAYBE if low <= ps else SAFE)
	var exact_may := String(out["verdict"]) in [MAYBE, SURE]
	var pre_may := String(out["prefix_verdict"]) == MAYBE
	out["over"] = pre_may and not exact_may
	out["under"] = exact_may and not pre_may
	return out
#endregion


#region 文案（只说可能 / 一定，不说哪一件）
const TEXT := {
	MAYBE: {"zh": "可能毁掉一件道具", "en": "may destroy an item"},
	SURE: {"zh": "会毁掉一件道具", "en": "will destroy an item"},
	SAFE: {"zh": "侵蚀道具，不会毁掉", "en": "erodes an item, none destroyed"},
	NONE: {"zh": "", "en": ""},
}
const STOP_TEXT := {
	STOP_VITALITY: {"zh": "停在第 %d 步（体力耗尽）", "en": "Stops at move %d (out of vitality)"},
	STOP_REVISIT: {"zh": "停在第 %d 步（回到的点会再开）", "en": "Stops at move %d (revisit opens)"},
	STOP_COUNTDOWN: {"zh": "停在第 %d 步（倒计时归零）", "en": "Stops at move %d (countdown ends)"},
}


## 这一段给玩家看的一行（空 = 不说）
static func line(q: Dictionary, lang: String) -> String:
	var v := String(q.get("verdict", NONE))
	var s := String((TEXT[v] as Dictionary)[lang])
	var why := String(q.get("why", ""))
	if STOP_TEXT.has(why) and s != "":
		s = (String((STOP_TEXT[why] as Dictionary)[lang]) % int(q["stop"])) + ("：" if lang == "zh" else ": ") + s
	return s
#endregion
