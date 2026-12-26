## 局内界面布局方案 §4.2（待办 2026-11-14「行动前预览实际代价与危险」）：在地图上走到某个点之前，算出这一步（或连走的一串）
## [b]真正[/b]会发生什么 —— 倒计时实际扣几（进阶七按累计多扣、向下取整之后的数，不是倍率）、走进被侵蚀的点会扣多少体力 / 金币、
## 会不会侵蚀或毁掉一件道具、看得见的猎手这一步之后够不够得着。
##
## 只读：照 [method MapTravel.apply]（行动点 = [method MapTravel.cost_of] 的算法，熟门熟路的免费步、负重倍数）、
## [method CountdownModule.spent]（累计 × (100 + 多扣) / 100 向下取整）、[method ErosionField.on_action]（推进几档）的同一套数在副本上走一遍，
## 不改任何状态、不抽随机数。规则改了这里跟着改（测试拿真实走一步的结果对这里的预测）。
##
## 不泄露：只说看得见的猎手（[method HunterSystem.visible_hunters]）；侵蚀挑中哪一件不说；有概率的效果写「可能」。
## 侵蚀的推进时刻本来就在顶栏读数里（[code]hud.erosion_band[/code]），预测它不算多给信息
class_name ActionPreview
extends RefCounted


## 预测结果的键
const COUNTDOWN := "countdown"     # 倒计时实际扣几（没有倒计时 = -1）
const ACTIONS := "actions"     # 行动点合计
const DISTANCE := "distance"
const DISCOVERIES := "discoveries"
const EXPLORATION := "exploration"
const STEPS := "steps"     # 走几步
const LOAD_MULT := "load_mult"     # 负重倍数（>1 才说）
const STARS := "star_cut"     # STAR-LINES-02：星轨少花了几点
const CUTS := "load_cuts"     # GLOVE-01：毡靴少付了几点
const VITALITY := "vitality"     # 侵蚀一定扣的体力
const VITALITY_MAYBE := "vitality_maybe"     # 侵蚀可能扣的体力（有概率的效果）
const MONEY := "money"
const MONEY_MAYBE := "money_maybe"
const ITEM_LAYER := "item_layer"     # 0 不会 / 1 可能 / 2 一定 —— 侵蚀一件随身道具（进阶九）
const ITEM_LOSS := "item_loss"     # 0 / 1 / 2 —— 毁掉一件道具
const CHILL := "chill"     # MAP05-B：[现在几级, 走完几级, 因为冷扣几点体力]；这一章没有寒意、走完没变化 = 空
const BURNED := "burned"     # MAP05-E：路上手炉要烧掉的几件的名字
const HUNTERS := "hunters"     # 看得见、这一步之后可能够得着的猎手名字
const SHOW_GOLD := "show_gold"     # 收藏家：巡展加分红一共到手几金
const SHOW_XP := "show_xp"
const BELL := "bell"     # BELL-01：其中有几点是还校钟欠的
const LOAD_ROOM := "load_room"     # 再重几就到下一档走路倍数（离得远 / 没有下一档 = 0）
const LOAD_NEXT := "load_next"     # 下一档走一步乘几
const GOAT := "goat"     # LATER-01：走完羊离家近了几步（负 = 远了）
## §4.3：负重离下一档走路倍数只差上限的这么多成以内才在地图上提（平时留在背包里）
const LOAD_NEAR := 0.1


## [param path]：要走的点（不含脚下，最后一个是终点；隔壁就是一个点）。走不通（不相邻、不在图上）返回空字典
static func of(run: RunState, path: Array[int]) -> Dictionary:
	if run == null or run.travel == null or run.map == null or run.travel.is_holding() or path.is_empty() or run.phase != RunState.Phase.ON_MAP:
		return {}
	var intents: Array[MoveIntent] = []
	var at := run.travel.current_id
	var graph := Weather.ahead(run)     # 暖冬：前面几步踩断的冰面，后面就走不了
	for to in path:
		var step := MapNavigator.resolve_step(graph, at, to)
		if step == null or step.action_cost < 0:
			return {}
		intents.append(step)
		if graph != run.map:
			Weather.crack(graph, step)
		at = to
	return _preview(run, intents, path)


static func relocation(run: RunState, intent: MoveIntent) -> Dictionary:
	if run == null or run.phase != RunState.Phase.ON_MAP or run.travel == null or not run.travel.accepts(intent):
		return {}
	return _preview(run, [intent], [intent.to_id])


static func waiting(run: RunState, actions: int) -> Dictionary:
	if run == null or run.phase != RunState.Phase.ON_MAP or actions <= 0 or run.travel == null:
		return {}
	return _preview(run, [], [run.travel.current_id], actions)


static func _preview(run: RunState, intents: Array[MoveIntent], path: Array[int], wait_cost: int = 0) -> Dictionary:
	var travel := run.travel
	var seen := travel.arrivals.duplicate()
	var total := travel.clock.total if travel.clock != null else 0
	var paid := travel.paid_steps
	var places := travel.new_places
	var cuts := 0
	var stars := 0
	var backs := 0
	var signs := {}     # 前面已经用掉「往前走」的点
	var star_cut := 0
	var field: ErosionField = travel.erosion
	var bands := field.eroded_bands if field != null else -1
	var next_at := field.next_at_action if field != null else 0
	var balance := run.wallet.balance if run.wallet != null else 0
	var vit_left := run.vitality.current if run.vitality != null else 0
	var out := {COUNTDOWN: -1, ACTIONS: 0, STEPS: intents.size(), DISTANCE: 0, DISCOVERIES: 0, EXPLORATION: 0, LOAD_MULT: maxi(1, travel.action_cost_mult), VITALITY: 0, VITALITY_MAYBE: 0,
		MONEY: 0, MONEY_MAYBE: 0, ITEM_LAYER: 0, ITEM_LOSS: 0, HUNTERS: [] as Array[String], CHILL: [], BURNED: [] as Array[String]}
	var start_total := total
	var cd := CountdownModule.of(run)
	var appointment_used := travel.appointment_used
	var road: Dictionary = RoleRun.of(run).step_state(run)
	var arrival_refund := 0
	var chill := ChillModule.of(run)
	var bell := BellModule.of(run)
	var debt: Array[int] = []
	if bell != null:
		debt.assign(bell.parts)
	var cold := {}
	var cold_cost := 0
	var socks := OldMapEvents.sock_steps(run)
	var soles := BootsRun.dry_left(run) if wait_cost == 0 else 0     # FUSE-01：踩水靴
	var cover := run.vitality.cover if run.vitality != null else 0     # TECH-TREE-02：余粮先抵
	total += wait_cost
	for i in path.size():
		var to := path[i]
		var stops: Array[int] = []
		if wait_cost == 0:
			var intent := intents[i]
			var dest_node := run.map.get_node(to)
			var first_visit := dest_node != null and dest_node.state == MapNode.State.UNVISITED and not seen.has(to)
			var step_start := total
			var bill := travel.quote(intent, paid, places, seen, total, cuts, stars, i, backs, signs)
			if bill.get("sign", false):
				signs[intent.from_id] = true
			backs = int(bill.backs)
			stars = int(bill.stars)
			star_cut += int(bill.star_cut)
			cuts += int(bill.cut)
			paid = bill.paid
			if (bill.spared or bill.star_used) and intents.size() == 1:
				out[LOAD_MULT] = 1     # TECH-TUNE-01：配重扣抵掉了；STAR-LINES-02：压舱
			places = bill.new_places
			total += int(bill.actions)
			var step_end := total
			var repay := BellModule.due(debt, intent)
			debt.assign(repay[1])
			total += int(repay[0])
			out[BELL] = int(out.get(BELL, 0)) + int(repay[0])
			if cd != null:
				var ticket := cd.road_quote(intent, not seen.has(to), step_start, step_end, road)
				if not ticket.is_empty():
					arrival_refund += maxi(0, RoleRun.of(run).step_commit(road, ticket))
			if cd != null and cd.has_countdown() and dest_node != null and intent.kind == MoveIntent.STEP and first_visit and dest_node.content != null and dest_node.content.get("recharted", false) == true and int(bill.actions) > 0 and appointment_used < cd.appointment_rank():
				arrival_refund += int(cd.spent_delta(step_start, step_end))
				appointment_used += 1
			out[DISTANCE] += int(bill.distance)
			out[EXPLORATION] += MapTravel.register_arrival(intent, seen)
			stops.append_array(intent.passes_through)
			if chill != null:
				cold = chill.forecast(intent, cold)
				var spared := mini(cover, int(cold["vitality"]))
				cover -= spared
				cold_cost += int(cold["vitality"]) - spared
		if field != null and field.mechanic != null:
			while bands < field.max_band and field.counted(total) >= next_at:
				bands += 1
				next_at += maxi(1, field.mechanic.interval_actions)
			stops.append(to)
			var up: bool = wait_cost == 0 and OldMapEvents.row_of(run.map, to) > OldMapEvents.row_of(run.map, travel.current_id if i == 0 else path[i - 1])
			var dry := up and socks > 0     # EVENT-MORE-03：借来的袜子
			socks -= int(up)
			for id in stops:
				var node := run.map.get_node(id)
				if node == null or bands < 0 or node.erosion_band > bands or dry:
					continue
				if soles > 0:
					soles -= 1
					continue
				var hit := _erosion_at(run, field, bands - node.erosion_band, bands >= field.max_band, balance, vit_left)
				var saved := mini(cover, int(hit[VITALITY]))
				cover -= saved
				hit[VITALITY] = int(hit[VITALITY]) - saved
				for k in [VITALITY, VITALITY_MAYBE, MONEY, MONEY_MAYBE]:
					out[k] = int(out[k]) + int(hit[k])
				balance -= int(hit[MONEY])
				vit_left -= int(hit[VITALITY])
				out[ITEM_LAYER] = maxi(int(out[ITEM_LAYER]), int(hit[ITEM_LAYER]))
				out[ITEM_LOSS] = maxi(int(out[ITEM_LOSS]), int(hit[ITEM_LOSS]))
	out[DISCOVERIES] = seen.size() - travel.arrivals.size()
	out[CUTS] = cuts
	out[STARS] = star_cut
	if wait_cost > 0:
		out[ITEM_LAYER] = 0
		out[LOAD_MULT] = 1
	out[ACTIONS] = total - start_total
	if cd != null and cd.has_countdown():
		out[COUNTDOWN] = maxi(0, cd.spent_at(total) - cd.spent_at(start_total) - arrival_refund)
	if not cold.is_empty() and (int(cold["level"]) != chill.level or cold_cost > 0):
		out[CHILL] = [chill.level, int(cold["level"]), cold_cost]
	if int(cold.get("spared", 0)) > 0:
		for it in HandWarmer.fuel_of(run).slice(0, maxi(0, int(cold["spared"]) - BootsRun.rain_left(run))):
			(out[BURNED] as Array[String]).append(Names.of(it.def))
	out[HUNTERS] = _hunters_near(run, path)
	var room := load_room(run) if wait_cost == 0 else [0, 0]
	out[LOAD_ROOM] = room[0]
	out[LOAD_NEXT] = room[1]
	if wait_cost == 0:
		out[GOAT] = LaterEvents.forecast(run, intents)
		RoleRun.of(run).step_forecast(run, intents, out)     # 478
	return out


## §4.3：[再重几就到下一档走路倍数, 那一档乘几]；离得远（超过上限的 [constant LOAD_NEAR]）、没有更重的一档、这一章不算负重 = [0, 0]
static func load_room(run: RunState) -> Array:
	var enc := run.encumbrance if run != null else null
	var cap := run.carry_capacity() if enc != null else 0
	if enc == null or cap <= 0:
		return [0, 0]
	var w := run.road_weight()
	var now := enc.travel_mult_of(enc.level_of(w, cap))
	for i in enc.levels.size():
		var lv := enc.levels[i]
		if lv.travel_mult <= now:
			continue
		var room := floori(float(cap) * lv.over) + 1 - w     # 超过 上限 × over 才算这一档
		if room > 0 and room <= maxi(1, ceili(float(cap) * LOAD_NEAR)):
			return [room, lv.travel_mult]
		return [0, 0]
	return [0, 0]


## 走进一个被侵蚀了 [param depth] 层的点：各效果构件（[ErosionEffect] 的四道门里不抽随机的那三道 + 概率）
static func _erosion_at(run: RunState, field: ErosionField, depth: int, total_now: bool, balance: int, vit_left: int) -> Dictionary:
	var hit := {VITALITY: 0, VITALITY_MAYBE: 0, MONEY: 0, MONEY_MAYBE: 0, ITEM_LAYER: 0, ITEM_LOSS: 0}
	var legacy_no_layer := ItemErosion.retired(run)
	for e in field.mechanic.effects:
		var effect := e as ErosionEffect
		if effect == null or not effect.enabled or depth < effect.from_depth or (effect.only_total and not total_now) or effect.chance <= 0.0:
			continue
		var sure := effect.chance >= 1.0
		if effect is ErodeSpendVitality:
			var s := effect as ErodeSpendVitality
			var n := mini(maxi(0, s.amount + s.per_depth * depth - run.buff_context().erosion_resist), maxi(0, vit_left))
			hit[VITALITY if sure else VITALITY_MAYBE] = int(hit[VITALITY if sure else VITALITY_MAYBE]) + n
		elif effect is ErodeDrainMoney:
			var m := effect as ErodeDrainMoney
			var n := mini(maxi(0, m.amount + m.per_depth * depth), maxi(0, balance))
			hit[MONEY if sure else MONEY_MAYBE] = int(hit[MONEY if sure else MONEY_MAYBE]) + n
		elif effect is ErodeItemLayer:
			if legacy_no_layer:
				continue
			hit[ITEM_LAYER] = maxi(int(hit[ITEM_LAYER]), 2 if sure else 1)
		elif effect is ErodeDamageItem:
			hit[ITEM_LOSS] = maxi(int(hit[ITEM_LOSS]), 2 if sure else 1)
	return hit


## 看得见的猎手里，这一串走完之后可能够得着终点的（距离 ≤ 开打距离 + 这几步里它最多能走的步数，追击攒满再多一步）。
## 猎手往哪走由它的行动逻辑定、有随机，所以只说「可能」；还没出现的、看不见的一律不说
static func _hunters_near(run: RunState, path: Array[int]) -> Array[String]:
	var names: Array[String] = []
	var hs := run.hunters
	if hs == null or not hs.has_spawned or hs.metric == null:
		return names
	var dest: int = path[path.size() - 1]
	for h in hs.visible_hunters():
		var def := hs.def_of(h)
		if def == null:
			continue
		var reach := def.engage_range + float(maxi(0, def.speed) * path.size()) if not h.guarding else def.engage_range
		if hs.chase_percent() > 0 and not h.guarding:
			reach += 1.0
		if hs.metric.distance(h.node_id, dest) <= reach:
			var n := Names.of(def)
			if not names.has(n):
				names.append(n)
	return names


## 浮窗里的几行（BBCode，钱是 `[coin=N]` 记号，显示方换成金币图）。什么都不用说返回空串
static func lines(p: Dictionary) -> String:
	if p.is_empty():
		return ""
	var out: Array[String] = []
	var head := UiText.t("preview.walk") % int(p[STEPS]) if int(p[STEPS]) > 1 else UiText.t("preview.step")
	var parts: Array[String] = []
	if int(p[COUNTDOWN]) >= 0:
		parts.append(UiText.t("preview.countdown") % int(p[COUNTDOWN]))
	if int(p[LOAD_MULT]) > 1:
		parts.append(UiText.t("preview.load") % int(p[LOAD_MULT]))
	if int(p.get(CUTS, 0)) > 0:
		parts.append(UiText.t("preview.load_cut") % int(p[CUTS]))
	if int(p.get(STARS, 0)) > 0:
		parts.append(UiText.t("preview.star_cut") % int(p[STARS]))
	if int(p.get(BELL, 0)) > 0:
		parts.append(UiText.t("bell.preview") % int(p[BELL]))
	if int(p[LOAD_MULT]) <= 1 and int(p.get(LOAD_ROOM, 0)) > 0:
		parts.append(UiText.t("preview.load_near") % [int(p[LOAD_ROOM]), int(p[LOAD_NEXT])])
	var ledger := UiText.t("preview.ledger") % [int(p[ACTIONS]), int(p[DISTANCE]), int(p[DISCOVERIES]), int(p[EXPLORATION])]
	if not parts.is_empty():
		out.append("{c:dim}%s{/c}%s" % [head, UiText.t("preview.sep").join(parts)])
	out.append(ledger)
	var shown: Array[String] = []
	if int(p.get(SHOW_GOLD, 0)) > 0: shown.append(UiText.t("preview.show_gold") % int(p[SHOW_GOLD]))
	if int(p.get(SHOW_XP, 0)) > 0: shown.append(UiText.t("preview.show_xp") % int(p[SHOW_XP]))
	if not shown.is_empty():
		out.append(UiText.t("preview.show") + UiText.t("preview.sep").join(shown))
	var sure: Array[String] = []
	var maybe: Array[String] = []
	if int(p[VITALITY]) > 0: sure.append(UiText.t("preview.vitality") % int(p[VITALITY]))
	if int(p[MONEY]) > 0: sure.append("−" + CoinShort.coin(int(p[MONEY])))
	if int(p[ITEM_LAYER]) == 2: sure.append(UiText.t("erosion.entry_warning").trim_suffix("。").trim_suffix("."))
	if int(p[ITEM_LOSS]) == 2: sure.append(UiText.t("preview.item_loss"))
	if int(p[VITALITY_MAYBE]) > 0: maybe.append(UiText.t("preview.vitality") % int(p[VITALITY_MAYBE]))
	if int(p[MONEY_MAYBE]) > 0: maybe.append("−" + CoinShort.coin(int(p[MONEY_MAYBE])))
	if int(p[ITEM_LAYER]) == 1: maybe.append(UiText.t("erosion.entry_warning").trim_suffix("。").trim_suffix("."))
	if int(p[ITEM_LOSS]) == 1: maybe.append(UiText.t("preview.item_loss"))
	if not sure.is_empty():
		out.append("{c:danger}%s{/c}%s" % [UiText.t("preview.erosion"), UiText.t("preview.sep").join(sure)])
	if not maybe.is_empty():
		out.append("{c:warn}%s{/c}%s" % [UiText.t("preview.maybe"), UiText.t("preview.sep").join(maybe)])
	var chill: Array = p.get(CHILL, [])
	if not chill.is_empty():
		var cold: Array[String] = []
		if int(chill[0]) != int(chill[1]):
			cold.append(UiText.t("preview.chill") % [int(chill[0]), int(chill[1])])
		if int(chill[2]) > 0:
			cold.append(UiText.t("preview.chill_vitality") % int(chill[2]))
		out.append(("{c:good}%s{/c}" if int(chill[1]) < int(chill[0]) and int(chill[2]) == 0 else "{c:warn}%s{/c}") % UiText.t("preview.sep").join(cold))
	var burned: Array = p.get(BURNED, [])
	if not burned.is_empty():
		out.append("{c:warn}%s{/c}" % (UiText.t("preview.warmer") % UiText.t("preview.sep").join(burned)))
	var goat := int(p.get(GOAT, 0))
	if goat != 0:
		out.append(("{c:good}%s{/c}" if goat > 0 else "{c:warn}%s{/c}") % (UiText.t("preview.goat_near" if goat > 0 else "preview.goat_far") % absi(goat)))
	var hunters: Array = p[HUNTERS]
	if not hunters.is_empty():
		out.append("{c:danger}%s{/c}%s" % [UiText.t("preview.hunter"), UiText.t("preview.sep").join(hunters)])
	return TextTemplate.render("\n".join(out), {})
