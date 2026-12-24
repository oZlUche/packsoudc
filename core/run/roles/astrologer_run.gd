## 占星师在一局里的专属部分（报告 478）。战斗里的那一半是 [AstrologerBattle]。
## 改星、星移、连星、引星报价在 [AstrologerChart]；星罗和拾光的记账在 star_visits.gd，星路的进度在 star_guide.gd，星路的奖励在 guide_rewards.gd
class_name AstrologerRun
extends RoleRun

const Roles := preload("res://core/run/role_rules.gd")
const StarItems := preload("res://core/inventory/star_items.gd")
const Visits := preload("res://core/run/star_visits.gd")
const Guide := preload("res://core/run/star_guide.gd")
const Rewards := preload("res://core/run/guide_rewards.gd")

## 【护星】到了改过的点、还没打的下一场：护甲多加
const WARD_DUE := "ward_due"
const WARD_DUE_SHARE := 0.15
const WARD_STAR_SHARE := 0.05
## 天秤座：开战护甲加生命上限的几成
const LIBRA_ARMOR := 0.15


func card_art() -> String:
	return "level/card_element_echo"


func kit_skill() -> Dictionary:
	return {"active": true,
		"name": {"zh":"改星 · 星轨仪", "en":"Rechart · Star Chart"},
		"text": {"zh":"每章可改写两处附近未访地点。经尺上排左起连放两件治疗品，首疗额外恢复三点。", "en":"Rechart two nearby unvisited stops per chapter. Two remedies at the top left of the chart add three to the first heal."}}


## 借星、合相的牌面后面写着现在借到哪件、哪件吃到
func card_note(run: RunState, card_id: StringName) -> String:
	var now := StarColumns.now_text(run, card_id) + StarGods.now_text(run, card_id)
	return " " + now if now != "" else ""


func battle_notes(run: RunState) -> Array[PassiveNote]:
	var out := StarColumns.notes(run)
	out.append_array(StarGods.notes(run))
	return out


## 拿到【渎神】那一刻线上是谁先记名，再换神牌就算换名
func card_taken(run: RunState, card_id: StringName) -> void:
	if card_id == StarGods.GOD:
		StarGods.active(run, true)


#region 开战
func compile(run: RunState, spec: CombatantSpec) -> void:
	var me := AstrologerBattle.of(spec)
	StarColumns.compile(run, spec)     # 借星、合相
	StarGods.compile(run, spec)     # 渎神
	Visits.compile(run, spec)
	if Roles.rank(run, "guide") > 0:
		Rewards.compile(run, spec)
	me.orion = AstrologerChart.sequence_ready(run, "orion")
	me.libra = AstrologerChart.sequence_ready(run, "libra")
	if me.libra:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * LIBRA_ARMOR)
	_chart(run, spec)
	_elements(run, spec)
	if Roles.rank(run, "ward") > 0:
		var ratio := AstrologerChart.stars(run) * WARD_STAR_SHARE + (WARD_DUE_SHARE if run.map.layout_meta.get(WARD_DUE, false) else 0.0)
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * ratio)


## 经尺按包内局部坐标读取首行，每件只记一次。首个匹配占用蓝色名额。
static func _chart(run: RunState, spec: CombatantSpec) -> void:
	var chart := Roles.bag(run, &"star_ruler")
	if chart == null:
		return
	var seen := {}
	var line := ""
	for x in 4:
		var pos := chart.origin + chart.def.shape.transform_point(Vector2i(x, 0), chart.rotation)
		var uid := run.board.cell_uid(pos)
		if seen.has(uid) or run.board.bag_of(uid) != chart.uid:
			continue
		seen[uid] = true
		var it := run.board.get_item(uid)
		var letter := StarItems.letter_of(it.def, it.rotation)
		line += letter if letter != "" else "-"
	for borrowed in StarColumns.tail(run, chart.uid).slice(2):     # 借星：线尾多读盘外一件
		line += borrowed
	if line.begins_with("BB"):
		AstrologerBattle.of(spec).stream = (3 + 2 * (line.count("B") - 2)) * StatMath.ONE
	elif line.begins_with("AA"):
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += (8 + 4 * (line.count("A") - 2)) * StatMath.ONE


## 【辉映】【异彩】：看参战道具带的元素
static func _elements(run: RunState, spec: CombatantSpec) -> void:
	var glow := Roles.rank(run, "glow")
	var colors := Roles.rank(run, "colors")
	if glow + colors == 0:
		return
	var sources := {}
	for item in spec.items:
		if run.board.get_item(item.source_uid) == null:
			continue
		for element in ReactionResolver.elements_of_item(item):
			if not sources.has(element):
				sources[element] = {}
			sources[element][item.source_uid] = true
	if colors > 0:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += roundi(spec.max_hp * sources.size() * colors / 100.0)
	if glow == 0:
		return
	for item in spec.items:
		var inst := run.board.get_item(item.source_uid)
		if inst == null or not inst.def.has_tag(&"weapon"):
			continue
		var shared := {}
		for element in ReactionResolver.elements_of_item(item):
			shared.merge(sources[element])
		shared.erase(item.source_uid)
		AstrologerBattle.of(spec).discount[item.source_uid] = 2 * glow * mini(5, shared.size())


func fight_started(run: RunState, me: CombatantSpec, type: StringName) -> void:
	run.map.layout_meta.erase(WARD_DUE)
	StarGods.active(run, true)     # 开战：记名
	Visits.consume(run)
	var role := me.role as AstrologerBattle
	if role == null:
		return
	# 编译也用于预览。只有真正进入指引目标的核心战才消费额外首攻。
	var guide: Dictionary = run.map.layout_meta.get("star_guide", {})
	if role.guide_strike > 0:
		if type == &"core" and int(guide.get("target", -1)) == run.travel.current_id and not guide.get("opening_used", false):
			guide.opening_used = true
		else:
			role.guide_strike = 0
	if role.orion:
		AstrologerChart.sequence_spend(run, "orion")
	if role.libra:
		AstrologerChart.sequence_spend(run, "libra")


## 只有真正进入指引目标的核心战才有额外首攻
func rehearse(run: RunState, me: CombatantSpec, type: StringName, _loss_cost: int) -> void:
	var guide: Dictionary = run.map.layout_meta.get("star_guide", {})
	if me.role is AstrologerBattle and not (type == &"core" and int(guide.get("target", -1)) == run.travel.current_id and not guide.get("opening_used", false)):
		(me.role as AstrologerBattle).guide_strike = 0
#endregion


#region 走路
func set_out(run: RunState) -> void:
	StarGods.set_out(run)


func arrived(run: RunState, intent: MoveIntent, _fresh: bool, first_visit: bool) -> void:
	StarGods.arrived(run, first_visit)
	if first_visit:
		AstrologerChart.route_arrive(run, intent)
	Visits.arrive(run, intent, first_visit)
	if not run.map.layout_meta.has("star_guide") or run.active_faith_id() != &"":
		return
	var progress := Guide.arrive(run.map.layout_meta.star_guide, intent)
	if int(progress.get("milestone", 0)) > 0 and Roles.rank(run, "guide") > 0:
		# entering 先于节点地面还原，给原物预留位置。
		var ns := NodeStorageModule.of(run)
		var waiting := ns.stored_at(intent.to_id).size() if ns != null else 0
		if run.storage != null and run.storage.room_for(waiting + 1):
			Rewards.award(run, progress)


## 【应验】
func first_step(run: RunState, intent: MoveIntent) -> void:
	AstrologerChart.first_step(run, intent)


## 【护星】
func node_opened(run: RunState, node: MapNode) -> void:
	if node.content.get("recharted", false) and not node.content.get("route_free", false) and Roles.rank(run, "ward") > 0:
		run.map.layout_meta[WARD_DUE] = true


## 【赴约】
func appointments(run: RunState) -> int:
	return Roles.rank(run, "appointment")
#endregion


#region 搜索
## 旅人座摆出两件任选其一；【星罗】集齐三种首访后，多翻几件同池的
func search_drew(run: RunState, session: SearchSession, _got: Array[StringName]) -> Array[StringName]:
	if session.kind == SearchSession.KIND_SEARCH and AstrologerChart.sequence_ready(run, "traveler"):
		_offer_traveler(session)
	var out: Array[StringName] = []
	var meta := run.map.layout_meta
	if not meta.get(Visits.META_CONST_READY, false) or meta.get(Visits.META_CONST_DONE, false):
		return out
	var layers := Roles.rank(run, "constellation")
	if layers <= 0:
		return out
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([session.rng.state, session.searches_done, "star_constellation"])
	var blocked := {}
	for id in session.fixed_finds:
		blocked[id] = true
	var pool := SearchSession.candidates(session.rules, session.items, -1, session.extra_ids)
	var weights := _weights(session, pool)
	for i in range(pool.size() - 1, -1, -1):
		var def := session.items.get_def(pool[i])
		if blocked.has(pool[i]) or (def != null and def.is_unique()):
			pool.remove_at(i)
			weights.remove_at(i)
	for _k in layers:
		if pool.is_empty():
			break
		var idx := MapRng.pick_index(weights, draw)
		out.append(pool[idx if idx >= 0 else draw.randi_range(0, pool.size() - 1)])
	if not out.is_empty():
		meta[Visits.META_CONST_DONE] = true
		meta[Visits.META_CONST_READY] = false
	return out


func search_choice_taken(run: RunState, _id: StringName) -> bool:
	return AstrologerChart.sequence_spend(run, "traveler")


static func _offer_traveler(session: SearchSession) -> void:
	var pool := SearchSession.candidates(session.rules, session.items, -1, session.extra_ids)
	var weights := _weights(session, pool)
	for i in range(pool.size() - 1, -1, -1):
		if session.items.get_def(pool[i]).is_unique() or session.fixed_finds.has(pool[i]) or weights[i] <= 0:
			pool.remove_at(i)
			weights.remove_at(i)
	if pool.size() < 2:
		return
	var draw := RandomNumberGenerator.new()
	draw.seed = hash([session.rng.state, session.searches_done, "traveler"])
	session.choice_from = "旅人座"
	for i in 2:
		var idx := MapRng.pick_index(weights, draw)
		session.choices.append(pool[idx])
		pool.remove_at(idx)
		weights.remove_at(idx)


static func _weights(session: SearchSession, pool: Array[StringName]) -> Array[float]:
	return SearchSession.item_weights(pool, session.rules, session.items, session.depth, session.node.danger, session.produce, session.extra_ids)
#endregion


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"star_astrolabe"
