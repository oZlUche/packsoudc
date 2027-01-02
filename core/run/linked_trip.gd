## LINK-01 接着走下一张图（docs/plans/2026-12-24-linked-expedition.md）：打赢一张主图的核心首领以后，结算前多一个选择，一趟最多两张图。
##
## **换图 = 照正常开局新开一张图，再把「整趟」的东西搬过去。** 两份存档字典（旧图、新图）拼成一份再读回来，走的就是平常的存读，
## 所以换图前后和存档退出再进是同一条路。哪些算整趟、哪些算这张图写成下面几张表：
## [constant TRIP] / [constant MAP] / [constant MIXED] 是一局存档的每一个键，[constant MODULES] 是每个模块。
## **加了新的存档键或模块，得在表里写上归哪边**（tests/run/test_link_01.gd 会数）。
##
## 卡面、说明写「一局」「每趟」「本趟」的归整趟，写「本图」「每张图」的归这张图；记在 [member MapGraph.layout_meta] 里的都归这张图
## （行商的运输单、赌徒的赌桌、园丁的田地、星图的每图次数）。
##
## 状态在 [member RunState.link]：{"leg": 2, "first": 第一张图的账（[method record]）, "xp_from": 换图时的经验值}
class_name LinkedTrip
extends RefCounted

const SCAVENGER := preload("res://core/run/scavenger_bundle.gd")
const INPUT := &"link"
const HP_MULT := 1.25
const XP_MULT := 1.5
const HOME_SIZE := Vector2i(3, 3)
const HEAL := &"linked_trip"
const SCALING := "mod171_scaling"     # = GameFlow.SCALING_KEY
## 阵营专精记着的「头一个点」
const SPEC_NODES := ["first_search"]

## 整趟的：原样搬
const TRIP: Array[String] = ["version", "run_id", "departed", "character", "resource_pick", "difficulty", "difficulty_rules", "wallet", "board",
	"skills", "faith_selection", "faith_access", "faith_power", "faith_history", "owned_uids", "item_sources", "trades", "acquired_ids", "placed_ids",
	"lore", "buffs", "battle_scale", "mod07", "mod08", "mod09", "mod09_ledger", "mod175_order", "gallery", "pawn", "gardener", "escape_bag",
	"temp_issued", "earth_events", "earth_trial", "marcus_guard", "earth_tools", "earth_pref", "earth_avoid", "hunt_run", "sun_run",
	"brute_delay_run", "nature_graft_run", "skill_yield_run", "battle_receipt", "build_sample", "ballast_spent", "guests", "rep_moves", "ways_out",
	"p06_parcel", "loot_commits", "found_ids", "found_marks", "item_story", "faithless_run", "star_core", "p06_bags", "odd_shops", "fair", "later", "unopened", "affix_clues", "cursed"]
## 这张图的：用新图开局时的
const MAP: Array[String] = ["seed", "chapter", "map_scale", "intel_seen", "intel_at", "hunters", "erosion", "phase", "end_reason",
	"map", "travel", "storage", "rng", "events", "pending_loot", "boss_cleared", "boss_stay", "searched_nodes", "module_switches", "module_manifest",
	"paused_modules", "module_skipped", "held_hunter", "mod06", "ground_kept", "weather", "library", "library_destination", "loft", "ice_road",
	"bunkhouse", "cart", "root_house", "rolling_hold", "side_pick", "cloud", "smoke", "supply", "supply_check", "core_sign", "station_destination", "hourglass_station",
	"rack_destination", "guardian_rack", "clock_vent_destination", "clock_vent", "locked_store", "scene", "magus_lamp_destination", "magus_lamp",
	"core_reward", "core_encounter", "parcel_trip", "parcel_box", "core_negotiated", "link", "event_chain", "sides", "boots", "night", "pen"]
## 记在旧图 [member MapGraph.layout_meta] 里、却是整趟的几样：翻出过的碎块、镜子用过没有、来客写给这一趟的
const ON_MAP: Array[String] = [Relics.PLACED, Relics.MIRROR_USED, GateCallers.IN_RUN, RoadSigns.SPENT, RoleEvents.KEY]
## 两边都有份的：[method _mix] 里各写各的
const MIXED: Array[String] = ["vitality", "tally", "exhibit", "encounter_actions", "theft_settlement", "andreus_ten", "modules"]

## 模块：整份搬（&"trip"）、整份换新（&"map"）、有的搬有的不搬（写出搬哪几个键，其余用新图的）
const MODULES := {
	&"safe": &"trip",
	&"node_storage": &"map",
	&"crafting": &"trip",
	&"buff": &"trip",
	&"altar": ["rituals", "stat_bonus", "axis_bonus"],
	&"countdown": ["carry_value", "hour_used"],     # 【多出来的一小时】每趟一次，多给的几点留在用掉它的那张图；带入价值沿用出发时的：第二张图不拿一路挣来的东西再罚一次时间
	&"belt": &"trip",
	&"wear": &"trip",
	&"growth": &"trip",
	&"honor": &"trip",
	&"commission": &"map",     # 换图那一刻先并进局外，再照最新进度重新带上（[method GameFlow._commit_leg]）；没兑现的几条在 [method carry] 里接过来
	&"meal": &"trip",
	&"level": &"trip",     # 走到更深一环按图重新算，见 [method _mix_modules]
	&"food": &"trip",
	&"kits": ["sleeve_used", "seals", "seals_made", "seal_paid", "seal_done"],
	&"field_bags": ["steps", "uses", "bundle_paid"],
	&"garden": &"trip",
	&"pack_bags": ["uses", "pair_steps", "deeds"],
	&"trade_kits": ["steps", "uses", "marked"],
	&"marcus_veteran": &"trip",
	&"chill": &"map",
	&"roots": &"map",
	&"hull": &"map",
	&"wagon": &"map",
	&"specialty": ["slots"],     # FACTION-HIRE：雇的几项是整趟的，到第二张图不再付钱；认着旧图的几样见 [method _mix_modules]
	&"shelf": &"trip",
	&"road_sketch": &"trip",
	&"route_quote": &"map",
	&"waymark": ["level", "compared"],
	&"advance_order": &"map",
	&"bell": ["used"],
	&"joint": ["service", "tier", "used", "kept", "scouted", "want"],
	&"rule_run": &"trip",
	&"trophy": &"map",
	&"guild": ["open", "baited", "released", "dress"],
	&"stagger": &"trip",
	&"knacks": ["levels"],     # TECH-NEW-01：几级是整趟的，用了几次按图算
	&"lantern": &"map",
	&"moving": &"map",
	&"well": &"map",
	&"bees": &"map",
	&"side_area": &"map",
	&"tech_modes": ["modes", "looks_left", "ration_used"],
	&"cargo": &"trip",     # CARGO-01：送到了的记着；没送到的在新图另定一个收货点，见 [method _mix_modules]
}


#region 能不能接着走
## 这一趟打完这张图能不能接着走（只看这一趟；有没有别的图可去看 [method GameFlow.link_targets]）
static func allowed(run: RunState) -> bool:
	return run != null and run.phase == RunState.Phase.ON_MAP and run.link.is_empty() and run.boss_cleared and not run.core_negotiated and run.ways_out and formal_map(run)


## 正式的主图：教学、演练、固定地图不算
static func formal_map(run: RunState) -> bool:
	if run.chapter == null or run.chapter.main_role == &"" or run.chapter.profile != &"" or Feats.is_tutorial(run.chapter) or run.module_inputs.has(Mod06Run.INPUT):
		return false
	# 固定地图没有规模；选了正式规模之外的（比小图还小的试验局）也不行
	var sizes := run.chapter.map_source.scale_options() if run.chapter.map_source != null else [] as Array[Dictionary]
	return sizes.any(func(o: Dictionary) -> bool: return o["id"] == run.scale_id())


static func second(run: RunState) -> bool:
	return run != null and int(run.link.get("leg", 1)) == 2
#endregion


#region 第二张图的规矩
static func hp_mult(run: RunState) -> float:
	return HP_MULT if second(run) else 1.0


## 掉落「更深一层」：深度按这张图的环数多一环
static func deeper(run: RunState) -> float:
	if not second(run) or run.map == null:
		return 0.0
	var tiers := {}
	for id in run.map.node_ids():
		tiers[run.map.get_node(id).tier] = true
	return 1.0 / maxi(1, tiers.size() - 1)


static func ring(run: RunState) -> int:
	return 1 if second(run) else 0


## 算等级用的经验值：换图以后挣的打折，等于升级要的多一半
static func level_xp(run: RunState, xp: float) -> float:
	if not second(run):
		return xp
	var from := float(run.link.get("xp_from", 0.0))
	return from + maxf(0.0, xp - from) / XP_MULT
#endregion


#region 第一张图的账
## 打赢那一刻记下来的：结算页写一段，局外照它记（[method GameFlow._commit_leg]）。[param sent] 是要送回营的几件，只看不动
static func record(run: RunState, sent: Array[ItemInstance]) -> Dictionary:
	var out := {
		"chapter": String(run.chapter.id), "name": Names.of(run.chapter), "seed": run.run_seed, "weather": String(run.weather),
		"steps": run.travel.clock.total, "visited": RunResult.arrived_count(run), "distance": run.travel.distance,
		"discoveries": maxi(0, run.travel.arrivals.size() - 1), "exploration": run.travel.exploration,
		"battles_won": int(run.tally.get("battles_won", 0)), "battles_lost": int(run.tally.get("battles_lost", 0)),
		"elite_won": int(run.tally.get("elite_won", 0)), "boss_won": int(run.tally.get("boss_won", 0)),
		"searches": int(run.tally.get("searches", 0)), "crafts": int(run.tally.get("crafts", 0)),
		"cores": Feats.cores_won(run), Regulars.CHESTS: int(run.tally.get(Regulars.CHESTS, 0)), "learned": learned(run), "core_encounter": run.core_encounter.duplicate(true), "clue": clue_of(run),
		"sent": [], "sent_value": 0, "sent_net": 0, "certified": [], "credit": [],
	}
	var signs := RoadSigns.ledger(run)     # SIGN-01
	if not signs.is_empty():
		out["signs"] = signs
	var home: Array[ItemInstance] = []
	for inst in sent:
		if not inst.def.is_bullion():     # 和结算同一条：金银不算搜刮成绩
			out["sent_value"] += ItemValue.of_in(inst, null)
			out["sent_net"] += ItemValue.net_in(inst, null)
		home.append_array(SCAVENGER.unpack(ItemInstance.from_dict(inst.to_dict(), run.items)))
	for inst in home:
		var id := String(inst.def.id)
		var from: Dictionary = run.item_sources.get(str(inst.uid), {})
		if String(run.found_marks.get(str(inst.uid), "")) == id and String(from.get("source", "")) in ["search", "loot"] and not out["certified"].has(id):
			out["certified"].append(id)
		StoryLedger.sent_home(run, inst)
	ItemErosion.clear_all(home)
	RunMarks.undo_all([home], run.items)     # 和结算同一条
	out["sent"] = home.map(func(inst: ItemInstance) -> Dictionary: return inst.to_dict())
	return out


## 这张图上头一次进去过的几处
static func learned(run: RunState) -> Array:
	var out: Array = []
	if int(run.library.get("stage", 0)) >= 2:
		out.append("library")
	for key in ["loft", "ice_road", "bunkhouse", "cloud", "root_house", "rolling_hold"]:
		if bool((run.get(key) as Dictionary).get("entered", false)):
			out.append(key)
	return out


## 首领留下的线索看过了没有；没有 = 空
static func clue_of(run: RunState) -> String:
	return CoreRewards.clue_key(run.core_reward) if run.core_reward.get("result", {}).get("kind") == "clue" and run.core_reward.spent else ""


static func sent_items(first: Dictionary, items: ItemDatabase) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for raw in first.get("sent", []):
		var inst := ItemInstance.from_dict(raw, items)
		if inst != null and inst.def != null:
			out.append(inst)
	return out
#endregion


#region 换图
## [param old]（打赢了，送回营的已经不在背包和地上）和 [param fresh]（新图，刚开、还没站上出生点）拼成接着走的那一局，[param held] 是还没兑现的委托进度。两份都不动；拼不成返回 null
static func carry(old: RunState, fresh: RunState, first: Dictionary, held: Array = []) -> RunState:
	if old == null or fresh == null or fresh.phase != RunState.Phase.PICK_SPAWN:
		return null
	var a := old.to_dict()
	var d := fresh.to_dict()
	for key in TRIP:
		if a.has(key):
			d[key] = a[key]
		else:
			d.erase(key)
	_mix(a, d)
	if d["modules"].get("commission") is Dictionary:
		var was: Dictionary = a["modules"].get("commission", {})
		d["modules"]["commission"]["rows"] = held
		for key in ["taken_here", "trip"]:
			if was.has(key):
				d["modules"]["commission"][key] = was[key]
	d["link"] = {"leg": 2, "first": first, "xp_from": LevelModule.of(old).xp if LevelModule.of(old) != null else 0.0}
	var text := JSON.stringify(d, "", false)     # 和真的存读一样过一遍文本
	var out := RunState.from_dict(JSON.parse_string(text), fresh.chapter, old.items, old.enemies, old.sets)
	if out == null:
		return null
	out.module_inputs = fresh.module_inputs.duplicate(true)
	for inst: ItemInstance in out.board.items():
		if String(inst.def.id) in [String(MerchantRoute.CARGO), String(MerchantRoute.PACK)]:
			out.board.remove(inst.uid)     # 上一张图的运输单作废，货不带走
		else:
			inst.state.erase(ShopSession.SOLD_IN_KEY)     # 「在哪家店卖过」认的是上一张图的点
	for key in ON_MAP:
		if old.map.layout_meta.has(key):
			out.map.layout_meta[key] = MapGraph.normalize(old.map.layout_meta[key]) if old.map.layout_meta[key] is Dictionary else old.map.layout_meta[key]
	out.vitality.restore(1, HEAL)
	return out


static func _mix(a: Dictionary, d: Dictionary) -> void:
	d["vitality"] = a["vitality"]
	var tally: Dictionary = (a["tally"] as Dictionary).duplicate()
	for key: String in tally.keys():
		if key.begins_with(Feats.CORE_TALLY) or key == String(Feats.ROOT_CLUSTER) or key == Regulars.CHESTS:
			tally.erase(key)     # 已经随第一张图记过
	d["tally"] = tally
	if a.has("exhibit"):     # 随行商人、投资、账本是整趟的；每个地方到过几次按图算
		var ex: Dictionary = (a["exhibit"] as Dictionary).duplicate(true)
		for key in ["visits", "locked", "wealth"]:
			ex.erase(key)
		d["exhibit"] = ex
	if a.has("encounter_actions"):     # 次数是整趟的，停在哪个点、最近一次不是
		var enc: Dictionary = (a["encounter_actions"] as Dictionary).duplicate(true)
		enc["stay"] = -1
		enc["last"] = {}
		d["encounter_actions"] = enc
	if a.has("theft_settlement"):
		var theft: Dictionary = (a["theft_settlement"] as Dictionary).duplicate(true)
		theft["foes"] = {}
		d["theft_settlement"] = theft
	if a.has("andreus_ten"):
		var ten: Dictionary = (a["andreus_ten"] as Dictionary).duplicate(true)
		ten["seen"] = []
		ten["foes"] = {}
		ten["chaos"] = {}
		d["andreus_ten"] = ten
	_mix_modules(a["modules"], d["modules"])


static func _mix_modules(a: Dictionary, d: Dictionary) -> void:
	for id in MODULES:
		var key := String(id)
		var rule: Variant = MODULES[id]
		if not a.has(key):
			if rule is Array or rule == &"trip":
				d.erase(key)
			continue
		if rule is Array:
			var out: Dictionary = (d.get(key, {}) as Dictionary).duplicate(true) if d.get(key) is Dictionary else {}
			for k: String in rule:
				if (a[key] as Dictionary).has(k):
					out[k] = a[key][k]
				else:
					out.erase(k)
			d[key] = out
		elif rule == &"trip":
			d[key] = (a[key] as Dictionary).duplicate(true)
	if d.get("level") is Dictionary:
		d["level"]["depth_reached"] = -1
	if d.get("kits") is Dictionary:
		var kits: Dictionary = d["kits"]
		for uid in kits.get("seals", {}):     # 封蜡记的价带过去，新图的每一家都算「另一家店」
			kits["seals"][uid] = (kits["seals"][uid] as Dictionary).merged({"node": -1}, true)
		var from: Dictionary = (a["kits"] as Dictionary).get("tools", {})
		var tools: Dictionary = kits.get("tools", {})
		for k in ["wheel_steps", "wheel_used", "prism_uid", "prism_to", "folder_keep", "folder_rolls", "folder_done"]:
			if from.has(k):
				tools[k] = from[k]
		var spent := {}
		for k in from.get("rubbed", {}):     # 拓板一局几次按拓过几种野兽算：种类留着，地点换成不在图上的号
			spent[str(-1 - spent.size())] = from["rubbed"][k]
		tools["rubbed"] = spent
		kits["tools"] = tools
	if a.has("route_quote"):
		var asked := int(a["route_quote"].get("first", -1)) != -1     # 「一局里头一家店」已经过了
		d["route_quote"] = {"first": RouteQuoteModule.DONE, "node": RouteQuoteModule.DONE, "kind": -1} if asked else a["route_quote"]
	if a.has("advance_order"):
		d["advance_order"] = {"goods": {}, "left": 0, "from": -1 if int(a["advance_order"].get("from", -1)) == -1 else AdvanceOrderModule.DONE}     # 离开这张图还没取，定金不退
	if d.get("guild") is Dictionary and not (d["guild"].get("dress", {}) as Dictionary).has("used"):
		d["guild"]["dress"] = {}
	if d.get("specialty") is Dictionary:
		d["specialty"] = d["specialty"].duplicate(true)
		for s: Dictionary in d["specialty"]["slots"]:
			s["hints"] = []     # 指的是旧图上的点
			for k in SPEC_NODES:
				if s["data"].has(k):
					s["data"][k] = -1     # 「一局里头一个」已经过了：认的点换成不在图上的号
			for k in ["helped", "blessed"]:
				s["data"].erase(k)     # 新图上的休息点、神坛重新算
	if a.get(SCALING) is Dictionary:
		d[SCALING] = {"cfg": a[SCALING]["cfg"], "written": {}}     # 敌人倍率的开关是整趟的，写过哪些点不是
	if d.get("cargo") is Dictionary and not bool(d["cargo"]["delivered"]):
		d["cargo"]["to"] = -1     # 站上新图的出生点再定
	if d.get("joint") is Dictionary:
		d["joint"]["kept_at"] = -1
#endregion


#region 存读
static func to_save(run: RunState, out: Dictionary) -> void:
	if not run.link.is_empty():
		out["link"] = run.link.duplicate(true)


static func read(raw: Variant) -> Dictionary:
	if not raw is Dictionary or int(raw.get("leg", 0)) != 2 or not raw.get("first") is Dictionary:
		return {}
	var d: Variant = MapGraph.normalize(raw)
	d["leg"] = 2
	d["xp_from"] = float(d.get("xp_from", 0.0))
	return d


## 读回来还没站上出生点：特殊的点站上去那一刻才挑，开关得还在
static func resume(run: RunState) -> void:
	if not second(run) or run.phase != RunState.Phase.PICK_SPAWN:
		return
	run._new_departure = true
	run.store_enabled = run.ways_out
	run.library_enabled = run.ways_out
#endregion
