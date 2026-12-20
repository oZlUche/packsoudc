## MOD-626 连走按真实行动时钟逐步推进侵蚀带（只读）。
## 宿主先后（MapTravel.apply）：扣行动 → 侵蚀推进（ErosionField.on_action，按 erosion 自己的有效行动点）→ 途经点与目的地结算（entered = 真）。
## 所以一次推进如果落在这一步的行动里（同拍或更早），这一步的落脚点就按推进后的深度算（落脚前扩散）；推进在落脚之后（后一拍起），
## 这一步按旧深度，下一步才更深（落脚后扩散）。到最终档之后不再推进，「仅终局」的效果从那一刻起生效。
## 对照「冻结起始档」：整条路都按出发时的侵蚀档算深度。逐步与冻结各自过效果的门（开关 / 起始层 / 仅终局 / 概率），
## 各自按扣的体力找停点；冻结报了而逐步没有的命中 = 误报，逐步有而冻结没报的 = 漏报。
## 停点：体力一定扣光 → 回到会再开屏的点 → 倒计时归零（宿主先后）；停点之后的步不走（cut）。
## 只有「可能」扣的体力才够扣光时，之后的路是未知的（unknown）：那几步的命中只说「可能」。
## 合格道具：身上能被侵蚀的道具还差的层数合计 = 能吃下的侵蚀次数；一定命中累计到合计之后，再命中什么也不做（耗尽）。
## 不改状态、不抽随机数；挑哪一件不说。
class_name Mod626Tick
extends RefCounted

const NONE := "none"
const SAFE := "safe"
const MAYBE := "maybe"
const SURE := "sure"

const STOP_VITALITY := "vitality"
const STOP_REVISIT := "revisit"
const STOP_COUNTDOWN := "countdown"
const STOP_END := "end"

const ROW_KNOWN := "known"
const ROW_CUT := "cut"
const ROW_UNKNOWN := "unknown"

## 推进时刻（相对这一步落脚的那一拍）
const AT_BEFORE := "before"     # 推进在这一步落脚之前的拍子（同一步里更早，落脚前扩散）
const AT_SAME := "same"     # 推进正好在落脚这一拍（仍在结算之前，落脚前扩散）
const AT_AFTER := "after"     # 这一步没推进，下一次推进在落脚之后（落脚后扩散）
const AT_FINAL := "final"     # 已到最终档，不再推进
const AT_OFF := "off"     # 没有侵蚀 / 侵蚀暂停


#region 从局面取数（只读）
## 一份纯数据的走法描述：walk() 只看它
static func spec(run: RunState, path: Array[int]) -> Dictionary:
	var out := {"ok": false}
	if run == null or run.travel == null or run.map == null or path.is_empty():
		return out
	var travel := run.travel
	var field: ErosionField = travel.erosion
	var total := travel.clock.total if travel.clock != null else 0
	var steps: Array = []
	var paid := travel.paid_steps
	var at := travel.current_id
	for to in path:
		var it := MapNavigator.resolve_step(run.map, at, to)
		if it == null or it.action_cost < 0:
			return out
		var bill := travel.quote(it, paid)
		paid = bill.paid
		var ids: Array[int] = it.passes_through.duplicate()
		ids.append(to)
		var stops: Array = []
		for id in ids:
			var node := run.map.get_node(id)
			stops.append({"id": id, "band": node.erosion_band if node != null else 1 << 20})
		steps.append({"id": to, "acts": int(bill.actions), "stops": stops, "revisit": revisit(run, to)})
		at = to
	var effects: Array = []
	if field != null and field.mechanic != null:
		for e in field.mechanic.effects:
			var ef := e as ErosionEffect
			if ef == null:
				continue
			var d := {"kind": "", "enabled": ef.enabled, "from_depth": ef.from_depth, "only_total": ef.only_total, "chance": ef.chance, "amount": 0, "per_depth": 0}
			if ef is ErodeSpendVitality:
				d["kind"] = "vitality"
				d["amount"] = (ef as ErodeSpendVitality).amount
				d["per_depth"] = (ef as ErodeSpendVitality).per_depth
			elif ef is ErodeDrainMoney:
				d["kind"] = "money"
				d["amount"] = (ef as ErodeDrainMoney).amount
				d["per_depth"] = (ef as ErodeDrainMoney).per_depth
			elif ef is ErodeItemLayer:
				d["kind"] = "layer"
			elif ef is ErodeDamageItem:
				d["kind"] = "damage"
			effects.append(d)
	var cd := CountdownModule.of(run)
	var has_cd := cd != null and cd.has_countdown() and not cd.paused
	var lim := 0
	var lay := _layer(run)
	out = {"ok": true, "total": total, "steps": steps, "effects": effects,
		"on": field != null and field.mechanic != null and not field.paused(),
		"bands": field.eroded_bands if field != null else -1, "next_at": field.next_at_action if field != null else 0,
		"max_band": field.max_band if field != null else 0, "interval": maxi(1, field.mechanic.interval_actions) if field != null and field.mechanic != null else 1,
		"e_skip": total - run.module_actions(&"erosion", total),
		"vit": run.vitality.current if run.vitality != null else -1, "resist": run.buff_context().erosion_resist,
		"money": run.wallet.balance if run.wallet != null else 0,
		"cd": has_cd, "cd_left": cd.left() if has_cd else -1, "cd_spent": [], "lefts": targets(run, lay.limit if lay != null else ItemErosion.DEFAULT_LIMIT)}
	if has_cd:
		lim = cd.spent_at(total)
		var acc := total
		var sp: Array = []
		for s: Dictionary in steps:
			acc += int(s["acts"])
			sp.append(cd.spent_at(acc) - lim)
		out["cd_spent"] = sp
	return out


static func _layer(run: RunState) -> ErodeItemLayer:
	var f: ErosionField = run.travel.erosion if run != null and run.travel != null else null
	if f == null or f.mechanic == null:
		return null
	for e in f.mechanic.effects:
		if e is ErodeItemLayer:
			return e as ErodeItemLayer
	return null


## 身上能被侵蚀的道具各还差几层到上限（按 uid 升序；不说是哪件）
static func targets(run: RunState, fallback_limit: int) -> Array:
	var rows: Array = []
	if run == null or run.board == null:
		return []
	for inst in run.board.items():
		var it := inst as ItemInstance
		if ItemErosion.eligible(it):
			var lim := int(it.state.get(ItemErosion.LIMIT_KEY, maxi(1, fallback_limit)))
			rows.append([it.uid, maxi(1, lim - ItemErosion.count(it))])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return rows.map(func(x: Array) -> int: return int(x[1]))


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
#endregion


#region 纯算
## 一个落脚点过一个效果的门：0 不中 / 1 可能 / 2 一定
static func gate(e: Dictionary, depth: int, total_now: bool) -> int:
	if not bool(e["enabled"]) or depth < 0 or depth < int(e["from_depth"]) or (bool(e["only_total"]) and not total_now) or float(e["chance"]) <= 0.0:
		return 0
	return 2 if float(e["chance"]) >= 1.0 else 1


## 一个落脚点（深度 [param depth]）各效果：{layer 0/1/2, vit, vit_maybe, money, money_maybe}
static func hit_at(sp: Dictionary, depth: int, total_now: bool) -> Dictionary:
	var h := {"layer": 0, "vit": 0, "vit_maybe": 0, "money": 0, "money_maybe": 0}
	if depth < 0:
		return h
	for e: Dictionary in sp["effects"]:
		var g := gate(e, depth, total_now)
		if g == 0:
			continue
		match String(e["kind"]):
			"layer":
				h["layer"] = maxi(int(h["layer"]), g)
			"vitality":
				var n := maxi(0, int(e["amount"]) + int(e["per_depth"]) * depth - int(sp.get("resist", 0)))
				h["vit" if g == 2 else "vit_maybe"] = int(h["vit" if g == 2 else "vit_maybe"]) + n
			"money":
				var n := maxi(0, int(e["amount"]) + int(e["per_depth"]) * depth)
				h["money" if g == 2 else "money_maybe"] = int(h["money" if g == 2 else "money_maybe"]) + n
	return h


## 逐步走一遍：逐步（按行动时钟推进）与冻结起始档两套并排
static func walk(sp: Dictionary) -> Dictionary:
	var out := {"rows": [], "stop": 0, "why": STOP_END, "frozen_stop": 0, "frozen_why": STOP_END, "unknown_from": 0,
		"sure": 0, "maybe": 0, "frozen_sure": 0, "frozen_maybe": 0, "false_hits": 0, "miss_hits": 0, "money": 0, "frozen_money": 0,
		"lefts": sp.get("lefts", []), "cap": 0, "verdict": NONE, "frozen_verdict": NONE, "next_at": int(sp.get("next_at", 0)), "bands": int(sp.get("bands", -1))}
	if not bool(sp.get("ok", false)):
		return out
	var cap := 0
	for l in sp["lefts"]:
		cap += int(l)
	out["cap"] = cap
	var on := bool(sp["on"])
	var b0 := int(sp["bands"])
	var bands := b0
	var next_at := int(sp["next_at"])
	var max_band := int(sp["max_band"])
	var interval := maxi(1, int(sp["interval"]))
	var total := int(sp["total"])
	var vit := int(sp["vit"])
	var vit_t := 0
	var vit_tm := 0
	var vit_f := 0
	var stop := 0
	var why := STOP_END
	var fstop := 0
	var fwhy := STOP_END
	var unknown_from := 0
	var used := 0
	var steps: Array = sp["steps"]
	for i in steps.size():
		var s: Dictionary = steps[i]
		var k := i + 1
		total += int(s["acts"])
		var ea := total - int(sp["e_skip"])
		var next_before := next_at
		var bands_before := bands
		var pushes := 0
		var last_push := -1
		while on and bands < max_band and ea >= next_at:
			last_push = next_at
			bands += 1
			next_at += interval
			pushes += 1
		var timing := AT_OFF
		var lag := 0
		if on and b0 >= -1:
			if pushes > 0:
				lag = ea - last_push
				timing = AT_SAME if lag == 0 else AT_BEFORE
			elif bands >= max_band:
				timing = AT_FINAL
			else:
				lag = next_at - ea
				timing = AT_AFTER
		var status := ROW_KNOWN
		if stop > 0:
			status = ROW_CUT
		elif unknown_from > 0:
			status = ROW_UNKNOWN
		var row := {"k": k, "id": s["id"], "acts": s["acts"], "total": total, "eff": ea, "next_before": next_before, "pushes": pushes, "timing": timing, "lag": lag,
			"bands_before": bands_before, "bands": bands, "next_after": -1 if bands >= max_band or not on else next_at, "final": on and bands >= max_band,
			"stops": [], "sure": 0, "maybe": 0, "f_sure": 0, "f_maybe": 0, "vit": 0, "vit_maybe": 0, "f_vit": 0, "money": 0, "f_money": 0, "status": status,
			"left_before": 0, "left_layers": 0, "exhausted": false}
		for st: Dictionary in s["stops"]:
			var band := int(st["band"])
			var d_t := bands - band if on and bands >= 0 and band <= bands else -1
			var d_f := b0 - band if on and b0 >= 0 and band <= b0 else -1
			var ht := hit_at(sp, d_t, bands >= max_band)
			var hf := hit_at(sp, d_f, b0 >= max_band)
			(row["stops"] as Array).append({"id": st["id"], "band": band, "depth": d_t, "depth_frozen": d_f, "hit": ht["layer"], "hit_frozen": hf["layer"]})
			if int(ht["layer"]) == 2:
				row["sure"] = int(row["sure"]) + 1
			elif int(ht["layer"]) == 1:
				row["maybe"] = int(row["maybe"]) + 1
			if int(hf["layer"]) == 2:
				row["f_sure"] = int(row["f_sure"]) + 1
			elif int(hf["layer"]) == 1:
				row["f_maybe"] = int(row["f_maybe"]) + 1
			row["vit"] = int(row["vit"]) + int(ht["vit"])
			row["vit_maybe"] = int(row["vit_maybe"]) + int(ht["vit_maybe"])
			row["f_vit"] = int(row["f_vit"]) + int(hf["vit"])
			row["money"] = int(row["money"]) + int(ht["money"])
			row["f_money"] = int(row["f_money"]) + int(hf["money"])
		## 逐步一边（停点之后不算；未知路径的一定也只算可能）
		row["left_before"] = maxi(0, cap - used)
		if status == ROW_KNOWN:
			out["sure"] = int(out["sure"]) + int(row["sure"])
			out["maybe"] = int(out["maybe"]) + int(row["maybe"])
			out["money"] = int(out["money"]) + int(row["money"])
			used += int(row["sure"])
		elif status == ROW_UNKNOWN:
			out["maybe"] = int(out["maybe"]) + int(row["sure"]) + int(row["maybe"])
		row["left_layers"] = maxi(0, cap - used)
		row["exhausted"] = cap > 0 and used >= cap and status == ROW_KNOWN
		## 冻结一边
		if fstop == 0:
			out["frozen_sure"] = int(out["frozen_sure"]) + int(row["f_sure"])
			out["frozen_maybe"] = int(out["frozen_maybe"]) + int(row["f_maybe"])
			out["frozen_money"] = int(out["frozen_money"]) + int(row["f_money"])
		## 误报 / 漏报：逐个落脚点比一定命中（逐步只数已知的，冻结只数它自己停点之前的）
		var t_live := status == ROW_KNOWN
		var f_live := fstop == 0
		for x: Dictionary in row["stops"]:
			var t2 := t_live and int(x["hit"]) == 2
			var f2 := f_live and int(x["hit_frozen"]) == 2
			x["diff"] = "false" if f2 and not t2 else ("miss" if t2 and not f2 else "")
			if f2 and not t2:
				out["false_hits"] = int(out["false_hits"]) + 1
			elif t2 and not f2:
				out["miss_hits"] = int(out["miss_hits"]) + 1
		## 停点（宿主先后：体力 → 重进 → 倒计时）
		if stop == 0 and unknown_from == 0:
			vit_t += int(row["vit"])
			vit_tm += int(row["vit_maybe"])
			if vit > 0 and vit_t >= vit:
				stop = k
				why = STOP_VITALITY
			elif bool(s["revisit"]):
				stop = k
				why = STOP_REVISIT
			elif bool(sp["cd"]) and int((sp["cd_spent"] as Array)[i]) >= int(sp["cd_left"]):
				stop = k
				why = STOP_COUNTDOWN
			elif vit > 0 and vit_t + vit_tm >= vit:
				unknown_from = k + 1
		if fstop == 0:
			vit_f += int(row["f_vit"])
			if vit > 0 and vit_f >= vit:
				fstop = k
				fwhy = STOP_VITALITY
			elif bool(s["revisit"]):
				fstop = k
				fwhy = STOP_REVISIT
			elif bool(sp["cd"]) and int((sp["cd_spent"] as Array)[i]) >= int(sp["cd_left"]):
				fstop = k
				fwhy = STOP_COUNTDOWN
		(out["rows"] as Array).append(row)
		if stop == 0:
			out["next_at"] = next_at
			out["bands"] = bands
		elif stop == k:
			out["next_at"] = next_at
			out["bands"] = bands
	out["stop"] = stop if stop > 0 else steps.size()
	out["why"] = why
	out["frozen_stop"] = fstop if fstop > 0 else steps.size()
	out["frozen_why"] = fwhy
	out["unknown_from"] = unknown_from if unknown_from > 0 and unknown_from <= steps.size() else 0
	var lefts: Array = sp["lefts"]
	out["verdict"] = verdict(lefts, int(out["sure"]), int(out["maybe"]))
	out["frozen_verdict"] = verdict(lefts, int(out["frozen_sure"]), int(out["frozen_maybe"]))
	return out


## 判毁：各件还差几层 [param lefts]，一定侵蚀 [param k] 次，可能再多 [param m] 次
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


static func plan(run: RunState, path: Array[int]) -> Dictionary:
	return walk(spec(run, path))
#endregion


#region 文案（只说可能 / 一定，不说哪一件）
const WORD := {
	"zh": {"step": "第 %d 步", "acts": "行动 %d", "next": "下次推进 %s", "next_none": "已到最终档", "depth": "深度 %d", "depth_none": "未侵蚀",
		"sure": "一定侵蚀道具", "maybe": "可能侵蚀道具", "no": "不侵蚀道具", "left": "道具还能吃 %d 层", "gone": "合格道具已耗尽",
		"before": "落脚前扩散", "same": "落脚同拍扩散", "after": "落脚后扩散", "final": "最终档", "off": "",
		"cut": "不会走到", "unknown": "未知，只算可能", "money": "金币 −%d", "vit": "体力 −%d"},
	"en": {"step": "Move %d", "acts": "cost %d", "next": "next spread at %s", "next_none": "final band", "depth": "depth %d", "depth_none": "not eroded",
		"sure": "erodes an item", "maybe": "may erode an item", "no": "no item erosion", "left": "items can take %d more", "gone": "no item left to erode",
		"before": "spreads before landing", "same": "spreads on landing", "after": "spreads after landing", "final": "final band", "off": "",
		"cut": "not reached", "unknown": "unknown, possible only", "money": "coins −%d", "vit": "vitality −%d"},
}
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


## 一步的一行
static func row_line(r: Dictionary, lang: String) -> String:
	var w: Dictionary = WORD[lang]
	var parts: Array[String] = [String(w["step"]) % int(r["k"]), String(w["acts"]) % int(r["acts"])]
	if String(r["status"]) == ROW_CUT:
		parts.append(String(w["cut"]))
		return " · ".join(parts)
	var deepest := -1
	for x: Dictionary in r["stops"]:
		deepest = maxi(deepest, int(x["depth"]))
	parts.append(String(w["depth"]) % deepest if deepest >= 0 else String(w["depth_none"]))
	if String(w[String(r["timing"])]) != "" and int(r["pushes"]) > 0 or String(r["timing"]) == AT_FINAL:
		parts.append(String(w[String(r["timing"])]))
	parts.append(String(w["next"]) % str(r["next_after"]) if int(r["next_after"]) >= 0 else String(w["next_none"]))
	var unknown := String(r["status"]) == ROW_UNKNOWN
	if int(r["sure"]) > 0 and not unknown:
		parts.append(String(w["sure"]))
	elif int(r["sure"]) + int(r["maybe"]) > 0:
		parts.append(String(w["maybe"]))
	else:
		parts.append(String(w["no"]))
	if int(r["vit"]) > 0:
		parts.append(String(w["vit"]) % int(r["vit"]))
	if int(r["money"]) > 0:
		parts.append(String(w["money"]) % int(r["money"]))
	if bool(r["exhausted"]):
		parts.append(String(w["gone"]))
	if unknown:
		parts.append(String(w["unknown"]))
	return " · ".join(parts)


## 整段的一行（空 = 不说）
static func line(q: Dictionary, lang: String) -> String:
	var v := String(q.get("verdict", NONE))
	var s := String((TEXT[v] as Dictionary)[lang])
	var why := String(q.get("why", ""))
	if STOP_TEXT.has(why) and s != "":
		s = (String((STOP_TEXT[why] as Dictionary)[lang]) % int(q["stop"])) + ("：" if lang == "zh" else ": ") + s
	return s
#endregion
