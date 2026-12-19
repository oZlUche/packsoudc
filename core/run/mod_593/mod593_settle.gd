## MOD-593：自然之神战后结算的两条路径，各自独立推导（只读，不调宿主的结算、不取随机数、不动赠物计数）。
## 路径一「收获」：读这一场终局我方身上剩下的新生层数（BattleResult.final.sides[0].buffs），每 every 层地上掉一件。
## 路径二「初种」：读这一场逐条状态事件里我方新生累计加了几层（STATUS_STACKED、side 0、delta > 0；护佑清掉的也算），
## 攒进这一阶的进度，够了进一阶（幼芽 / 新蕊等着选，硕果直接给）。
## 两条路径各读各的层数：清掉后再叠时，剩下的（终局）与累计的（逐条）不同。
class_name Mod593Settle
extends RefCounted

const P := preload("res://core/run/faith/perks/nature_cycle_perk.gd")


## 终局两边的层数：{me_renewal, foe_renewal, foe_wither}
static func final_of(result: BattleResult) -> Dictionary:
	var sides: Array = result.final.get("sides", []) if result != null else []
	var me: Dictionary = sides[0] if sides.size() > 0 else {}
	var foe: Dictionary = sides[1] if sides.size() > 1 else {}
	var mb: Dictionary = me.get("buffs", {})
	var fb: Dictionary = foe.get("buffs", {})
	return {"me_renewal": int(mb.get(String(NatureCycle.RENEWAL), 0)), "foe_renewal": int(fb.get(String(NatureCycle.RENEWAL), 0)),
		"foe_wither": int(fb.get(String(NatureCycle.WITHER), 0))}


## 逐条事件：{me_up（我方新生累计加）, me_down（我方新生累计减）, foe_up（对手同名状态加）, events（我方加的条数）}
static func stream_of(result: BattleResult) -> Dictionary:
	var out := {"me_up": 0, "me_down": 0, "foe_up": 0, "events": 0}
	if result == null:
		return out
	for raw in result.log:
		var e := raw as BattleEvent
		if e == null or e.get_name(&"buff") != NatureCycle.RENEWAL:
			continue
		var d := e.get_int(&"delta")
		if e.name == BattleEvent.STATUS_STACKED and d > 0:
			if e.side == 0:
				out["me_up"] = int(out["me_up"]) + d
				out["events"] = int(out["events"]) + 1
			else:
				out["foe_up"] = int(out["foe_up"]) + d
		elif e.name == BattleEvent.STATUS_UNSTACKED and e.side == 0:
			out["me_down"] = int(out["me_down"]) + absi(d)
	return out


## 收获这一条：{card（none / normal / up）, every, renewal, count, short（差几层到下一件）}
static func harvest(lv: LevelModule, renewal: int) -> Dictionary:
	var out := {"card": "none", "every": 0, "renewal": renewal, "count": 0, "short": 0}
	if lv == null or not lv.has_card(P.HARVEST):
		return out
	var up := lv.has_card(P.HARVEST_UP)
	var every := maxf(1.0, lv.card_value(P.HARVEST_UP if up else P.HARVEST, "every", 40.0))
	out["card"] = "up" if up else "normal"
	out["every"] = int(every)
	out["count"] = floori(renewal / every) if renewal > 0 else 0
	out["short"] = int(every) - (renewal % int(every)) if renewal >= 0 else int(every)
	return out


## 初种这一条：{has, stage, pts, need, choice（开始时等着选）, gained, kind（none / held / short / advance / reap）,
## pts_after, stage_after, choice_after, lost（过档后多出来没留下的）}
static func seed_path(lv: LevelModule, gained: int) -> Dictionary:
	var stage := P.seed_stage(lv)
	var out := {"has": stage >= 0, "stage": stage, "pts": int(lv.god_state.get(P.SEED_PTS, 0)) if lv != null else 0, "need": 0,
		"choice": P.choice_due(lv), "gained": gained, "kind": "none", "pts_after": 0, "stage_after": stage, "choice_after": false, "lost": 0}
	if stage < 0:
		return out
	out["need"] = roundi(lv.card_value(P.SEED_STAGES[clampi(stage, 0, P.SEED_STAGES.size() - 1)], "need", 100.0))
	out["pts_after"] = out["pts"]
	out["choice_after"] = out["choice"]
	if gained <= 0:
		out["kind"] = "nothing"
		return out
	if bool(out["choice"]):
		out["kind"] = "held"     # 等着选的时候这一场的新生不进
		out["lost"] = gained
		return out
	var pts := int(out["pts"]) + gained
	if pts < int(out["need"]):
		out["kind"] = "short"
		out["pts_after"] = pts
		return out
	out["lost"] = pts - int(out["need"])
	out["pts_after"] = 0
	out["stage_after"] = stage + 1
	if stage + 1 >= P.SEED_STAGES.size() - 1:
		out["kind"] = "reap"
		out["stage_after"] = -1
		out["pts_after"] = 0
	else:
		out["kind"] = "advance"
		out["choice_after"] = true
	return out


## 一场的全部推导（只读）
static func predict(lv: LevelModule, result: BattleResult) -> Dictionary:
	var f := final_of(result)
	var s := stream_of(result)
	return {"final": f, "stream": s, "harvest": harvest(lv, int(f["me_renewal"])), "seed": seed_path(lv, int(s["me_up"])),
		"cleared": int(s["me_up"]) - int(f["me_renewal"])}


## 结算前后要比的状态
static func state_of(lv: LevelModule) -> Dictionary:
	if lv == null:
		return {}
	return {"stage": P.seed_stage(lv), "pts": int(lv.god_state.get(P.SEED_PTS, 0)), "choice": P.choice_due(lv), "gift_n": int(lv.god_state.get("gift_n", 0)),
		"seed_taken": lv.count_of(P.SEED), "seed_last": String(lv.god_state.get("seed_last", "")), "near": float(lv.god_state.get(P.NEAR_KEY, 0.0)),
		"hp": float(lv.god_state.get(P.HP_KEY, 0.0))}


## 实际与推导比：{harvest_ok, seed_ok, gifts（实际赠物件数）, want（推导件数）}
static func compare(pred: Dictionary, before: Dictionary, after: Dictionary, gifts: Array) -> Dictionary:
	var h: Dictionary = pred["harvest"]
	var sd: Dictionary = pred["seed"]
	var want := int(h["count"]) + (1 if String(sd["kind"]) == "reap" else 0)
	var seed_ok := int(after["stage"]) == int(sd["stage_after"]) and int(after["pts"]) == int(sd["pts_after"]) and bool(after["choice"]) == bool(sd["choice_after"])
	if not bool(sd["has"]):
		# 没有初种牌：宿主不碰初种，结算前后原样
		seed_ok = int(after["stage"]) == int(before["stage"]) and int(after["pts"]) == int(before["pts"]) and bool(after["choice"]) == bool(before["choice"])
	return {"harvest_ok": gifts.size() == want, "seed_ok": seed_ok, "gifts": gifts.size(), "want": want,
		"gift_n": int(after["gift_n"]) - int(before["gift_n"])}
