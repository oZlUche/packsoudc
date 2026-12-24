## 336（阵营与委托 W0，报告 335）：委托与声望的规则 —— 纯逻辑，状态在 [CommissionBook]（局外存档），定义在 [CommissionDef] / [FactionDef]。
##
## 规则（方案「接取、交付与声望」，数值是候选）：
## - 报告 389（作者 2026-11-24）：没有档位了，每方一串声望节点（[member FactionDef.nodes]）：声望到了那个数，效果就生效（开放、提升）。
##   节点只看声望（不再要求先做完结案）；最后一个节点之后声望照涨，不再给东西。
## - 剧情（不是模板的委托）：够格就自动接上（[method auto_take]），常驻到办成，不占位、不能暂缓或放弃；办成开放写在 [member CommissionDef.opens] 的设施。
## - 常规（模板）：同时最多接 [constant SLOTS] 份；暂缓不占位，进度保留；放弃清掉进度，可以重接。模板给的声望不封顶（391：作者 11-25 去掉原来的 50 上限）。
## - 正常战败不扣声望。现场交付的步骤失败也算；带回的步骤只在撤离成功（或写明托付算数时托付成功）才算（[method merge_run]）。
## - 同一委托、同一步、同一处（节点 id / 实例 uid）只记一次（去重键），读档重进、反复进同一节点不重复记账。
class_name Commissions
extends RefCounted

## 342 B2：手头（接下的常规纸条）最多几份（报告 341 第 3.1 节）
const SLOTS := 3
## 报告 389：节点的两种（[member FactionDef.nodes] 的 `kind`）。赠礼不做成节点（作者 11-24 16:44：单独一个【赠礼】键，声望每攒一定数量 +1 份，规则等报告 389 改）
const KIND_OPEN := &"open"
const KIND_BOOST := &"boost"
const KINDS: Array[StringName] = [KIND_OPEN, KIND_BOOST]
## 报告 389：认得的效果（`effect`）。空串只给占位节点用
const EFFECT_INQUIRY := &"inquiry"     # 调查委托和许可单（委托自己的 min_rep 是真门槛，这一条给刻度显示）
const EFFECT_FINALE := &"finale"     # 结案委托；办完许可单后告示栏出这一方的常规委托（[method regular_open]）
## 396：不走调查 / 许可单 / 结案那条线的一方（万神院），这个节点直接开告示栏的常规委托
const EFFECT_REGULAR := &"regular"
const EFFECTS: Array[StringName] = [EFFECT_INQUIRY, EFFECT_FINALE, EFFECT_REGULAR, &"commission", &"god", &"faith_xp", &"altar_bless",
	&"alchemy_loss", &"canteen_pot", &"canteen_store", &"nursery_plot", &"temple", &"pick_aids", &"convert",
	&"trail_sense",     # GUILD-01：追迹者看得更细（[method Specialties.keen]）
	&"bait_house", &"full_dress", &"release_log",     # GUILD-02（[GuildPerks]）
	&"specialty",     # FACTION-01：出征能带这一方的专精（[Specialties]）
	&"share_order", &"return_cart", &"full_load", &"seed_book", &"hasten_bed", &"crop_rotation",     # FACTION-03
	&"field_gear",     # FIELD-01
	&"cookware",     # POT-01
	&"spare_meal", &"shared_table", &"terrain_legend", &"road_sketch", &"second_map",     # FACTION-04
	&"route_quote",     # ENVOY-01
	&"exhibit_hall", &"advance_order", &"tariff_pact",     # ENVOY-02
	&"pick_still", &"pick_late", &"twin_trial",     # FACTION-05
	&"array_bench",     # BENCH-01
	&"rack_rental",     # RACK-01
	&"bell_room",     # BELL-01
	&"sluice",     # SLUICE-01
	&"map_rubbing"]     # RUBBING-01
## 没写 min_rep 的委托按档位默认要多少声望：调查要到 [constant EFFECT_INQUIRY] 那个节点、结案要到 [constant EFFECT_FINALE]（这一方没写就用这两个数）
const INQUIRY_REP := 10
const FINALE_REP := 25
## 342 B2：能由剧情开放的基地设施
const FACILITIES: Array[StringName] = [&"smithy", &"tech", &"market"]
## 342 B3：后来几方剧情开的功能（材料倾向、种地；354 炼金）—— 老档也要办成才开（不像 [constant FACILITIES] 那样老档照开）
const FEATURES: Array[StringName] = [&"bias", &"nursery", &"alchemy", &"canteen"]     # 355：灰灯食堂
## 342 B3：阵营什么时候来营地（[member FactionDef.arrives]）：教程后第一次正式探索结算时
const ARRIVES_FIRST_RUN := &"first_run"
## 377：教程后第 N 次成功撤离结算时（N = [member FactionDef.arrive_after]）。万神院 396 第九节起改走 [constant ARRIVES_HERALD]
const ARRIVES_EXTRACTIONS := &"extractions"
## 396 第九节（作者 11-26 00:08）：第 N 次成功撤离后告示栏出一份剧情委托（[member FactionDef.herald]），办成了才来（万神院）
const ARRIVES_HERALD := &"herald"
## GUILD-01：打赢 [member FactionDef.arrive_chapter] 的首领之后（北境猎盟）
const ARRIVES_CORE := &"core_clear"
## 去重键：委托 id | 第几步 | 那一处
const KEY_FMT := "%s|%d|%s"
## COMM-01：「每张图一次」（`params.per` = "chapter"）的那一处
const MAP_KEY := "map:%s"
## 跨几局也不重复记的步骤：`params.per` → 去重键（COMM-01 每张图一次；NOTE-04 每种来头的精英一次）
const ONCE_KEYS := {"chapter": MAP_KEY, "origin": "origin:%s"}

## 目标种类 → 允许的完成地点（[member CommissionStage.where]）。按批次加，每种对应一个真实事件（报告 335 第三节）
const GOALS := {
	&"inspect_extracts": [CommissionStage.FIELD],     # 撤离点上的「查验」：不同的撤离点 N 处
	&"smith_forge": [CommissionStage.CAMP],     # 接单后在铁匠铺真的打一次（接单时选的那张配方）
	&"deliver_letter": [CommissionStage.FIELD],     # 撤离点上的「交信」：把任务信交出去
	&"camp_report": [CommissionStage.CAMP],     # 342 B2：营地里找对应的人办一次（委托页卡上的【办理】）
	&"hand_in": [CommissionStage.CAMP],     # 342 B2：营地交货 —— 仓库里合格的几件（`params` 的 material / min，或 id），可以分批
	&"defeat_enemies": [CommissionStage.FIELD, CommissionStage.CARRY],     # 342 B2：打赢 N 场（`params.kind` = normal 只认普通敌人、core 只认核心首领；`params.enemy` 认一种；COMM-01：`params.per` = "chapter" 每张图只记一次）
	&"visit_nodes": [CommissionStage.FIELD, CommissionStage.CARRY],     # COMM-01：`params.top` = 只认最上一层；COMM-02：`params.per` = "glade" 同一块空地只记一次；COMM-03："low_side" 船歪着时走到低的那一舷，左右各记一次
	&"nursery_plant": [CommissionStage.CAMP],     # 342 B3：苗圃里种下一畦（`params.crop` 认一种）
	&"nursery_harvest": [CommissionStage.CAMP],     # 342 B3：苗圃里收一畦     # 342 B2：到访 N 处（`params.type` = 节点类型），同一局同一处只记一次
	&"altar_offer": [CommissionStage.FIELD],     # 377：在休息点的神坛献祭（每座神坛记一次）
	&"faith_levels": [CommissionStage.CARRY],     # 377：奉着神的时候升级（每升一级记一次），撤离才算
	&"faith_runs": [CommissionStage.FIELD],     # 396：奉着神出征（一局记一次）；第九节作者选 B：战败也算
	&"temple_visit": [CommissionStage.CAMP],     # 396 第十节：在万神院拜访一座神殿，奉着祂打一局（胜负都算），打完记一次（[method Pantheon.finish_visit]）
	&"envoy_talk": [CommissionStage.CARRY],     # 415：在撤离点和万神院的代表谈一次（剧情委托《远道而来》）；作者 154 改 B：谈过还要撤离才算，战败不算
	&"carry_kinds": [CommissionStage.CARRY],     # NOTE-01：撤离时带出几种（`params`：tags 全带、not_tags 不带、rarity_max、ids；`per` = "item" 改成计件）
	&"visit_kinds": [CommissionStage.CARRY],     # NOTE-01：同一局到访几种不同类别的点（撤离才算）
	&"altar_visit": [CommissionStage.CARRY],     # NOTE-01：到访几座神坛，看过就算、不要求献祭（撤离才算）
	&"choose": [CommissionStage.CAMP],     # GUILD-01：营地里从几样里挑一样（`params.options`；有写 `right` 的就只有它对，选错能重来；都没写 = 哪样都行，记下来）
	&"visit_tracks": [CommissionStage.FIELD],     # GUILD-01：走到委托标在地图上的足迹（`params.found` = 每处看见了什么）
	&"pick_camp": [CommissionStage.FIELD],     # GUILD-01：标出来的几处歇脚处里挑对一处（`params.spots`，`right` 的那处；`params.found` = 一起标出来的线索，看不看随玩家）
	&"hunt_proof": [CommissionStage.CARRY],     # GUILD-01：打赢出征前选定的猎物（`params.options` 里挑），把 `params.proof` 那件证明带回来
	&"wild_family": [CommissionStage.FIELD],     # GUILD-01：找到带崽的母兽，放走或打下来
	&"near_beast": [CommissionStage.FIELD],     # GUILD-02：到访标着的野兽旁边的点
	&"watch_beast": [CommissionStage.FIELD],     # GUILD-02：在同一头标着的野兽旁边看两处不同的点（放归的也算）
	&"one_trip": [CommissionStage.CARRY],     # JOINT-01：同一局里做齐几样（`params.parts`，[constant JointNotes.ROWS]）
	&"leave_item": [CommissionStage.FIELD],     # COMM-02：在某一类点（`params.type`）留下一件（`params.id`）
	&"carry_parcel": [CommissionStage.CARRY],     # NOTE-02：借来的货捆带出去、带回来（[SecondNotes]）
	&"rest_exit": [CommissionStage.CARRY],     # NOTE-02：到过休息点，再从指定的撤离点离开
	&"donate_meal": [CommissionStage.FIELD],     # NOTE-02：在休息点留下一份自带的普通餐食，救护交付也算
	&"sow_change": [CommissionStage.CAMP],     # NOTE-02：同一块地换种另一种作物
	&"compare_quotes": [CommissionStage.CAMP],     # NOTE-02：同一张配方看过真料、补料两种报价
	&"use_aid": [CommissionStage.FIELD],     # NOTE-02：升级选牌时重选或跳过一次
	&"light_fire": [CommissionStage.CARRY],     # COMM-01：在火堆点一次火（MAP05-B，每处火堆一局记一次；撤离才算）
	&"compare": [CommissionStage.CAMP],     # ENVOY-01：并排看两份材料，点出对不上的那一处（[CaseFile]）
	&"verify": [CommissionStage.FIELD],     # ENVOY-01：到标出来的点，拿证词和现场比，点出对不上的那一处
	&"testify": [CommissionStage.CARRY],     # ENVOY-01：在标出来的点取实物（`params.relic`）或拓印（`params.rubbing`），带出哪一样都算
	&"sell_found": [CommissionStage.FIELD],     # ENVOY-01：在店里卖出本局捡的货，一件记一次
	&"brew_open": [CommissionStage.CAMP],     # NOTE-04：开出一桶酿成了的酒（没到时候的、酸了的不算）
	&"trophy_home": [CommissionStage.CARRY],     # NOTE-04：带回一件首领留下的大件（[Trophies]），先送回营也算
	&"ring_pairs": [CommissionStage.FIELD],     # NOTE-04：一场战斗里两件乐器合上 `params.times` 次，胜负都算
}
## 342 B2：营地当场能办的目标（卡上有【办理】）
const CAMP_GOALS: Array[StringName] = [&"camp_report", &"hand_in"]

## 不能接的原因（字表键 `commission.why_<原因>`）
const WHY_HIDDEN := "hidden"
const WHY_DONE := "done"
const WHY_TAKEN := "taken"
const WHY_SLOTS := "slots"
const WHY_REP := "rep"
const WHY_REQUIRES := "requires"
const WHY_MUTEX := "mutex"
const WHY_PICK := "pick"

static var _factions: Array[FactionDef] = []
static var _defs: Array[CommissionDef] = []
## 342 B2：现在用着的委托簿（告示栏的纸条按它查，[method def]）。建簿、读档时设
static var active: CommissionBook = null


#region 定义
static func factions() -> Array[FactionDef]:
	if _factions.is_empty():
		_factions.assign(ContentPaths.load_typed(ContentPaths.FACTIONS, FactionDef))
		_factions.sort_custom(func(a: FactionDef, b: FactionDef) -> bool: return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	return _factions


## 委托簿里列出来的几方（342 B3：还没来营地的不列，[method present]）
static func listed_factions() -> Array[FactionDef]:
	return factions().filter(func(f: FactionDef) -> bool: return f.listed and present(active, f))


## 396 第九节：剧情页上列的几方 = 在营地的，加上剧情委托已经上了告示栏、人还没来的（[method heralding]）
static func story_factions() -> Array[FactionDef]:
	return factions().filter(func(f: FactionDef) -> bool: return f.listed and (present(active, f) or heralding(active, f)))


## 396 第九节：这一方还没来，但「接应」它的那份剧情委托已经该上告示栏了
static func heralding(book: CommissionBook, f: FactionDef) -> bool:
	return f != null and book != null and f.arrives == ARRIVES_HERALD and f.herald != &"" and not present(book, f) \
		and book.formal_extractions >= maxi(1, f.arrive_after)


## 342 B3：这一方到营地了没有（一开始就在的、或已经按 [member FactionDef.arrives] 来了）
static func present(book: CommissionBook, f: FactionDef) -> bool:
	return f != null and (f.arrives == &"" or (book != null and book.arrived.has(String(f.id))))


## 342 B3：一次正式探索结算完 —— 约好这时来的几方到营地（377：按成功撤离局数来的，看 [member CommissionBook.formal_extractions]）（记第几局到的）。返回这回来了哪几方
static func arrive(book: CommissionBook, run_no: int, cleared: Array = []) -> Array[StringName]:
	var out: Array[StringName] = []
	if book == null:
		return out
	for f in factions():
		if not f.listed or book.arrived.has(String(f.id)):
			continue
		var herald_done := f.arrives == ARRIVES_HERALD and f.herald != &"" and (book.state_of(f.herald) == CommissionBook.READY or book.is_done(f.herald))
		if f.arrives == ARRIVES_FIRST_RUN or herald_done or _core_down(f, cleared) or (f.arrives == ARRIVES_EXTRACTIONS and book.formal_extractions >= maxi(1, f.arrive_after)):
			_settle_in(book, f, run_no)
			out.append(f.id)
	return out


static func _settle_in(book: CommissionBook, f: FactionDef, run_no: int) -> void:
	book.arrived[String(f.id)] = run_no
	if f.start_rep > book.rep_of(f.id):
		book.rep[String(f.id)] = f.start_rep     # 396：到来时的起始声望（万神院 5）


static func _core_down(f: FactionDef, cleared: Array) -> bool:
	return f.arrives == ARRIVES_CORE and f.arrive_chapter != &"" and cleared.any(func(id: Variant) -> bool: return String(id) == String(f.arrive_chapter))


## GUILD-01：旧存档早就打赢过那名首领 —— 回到营地时补来（来过的不动）。返回这回来了哪几方
static func arrive_late(book: CommissionBook, run_no: int, cleared: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for f in (factions() if book != null else [] as Array[FactionDef]):
		if f.listed and not book.arrived.has(String(f.id)) and _core_down(f, cleared):
			_settle_in(book, f, run_no)
			out.append(f.id)
	return out


## 342 B3：剧情能开的全部（设施 + 功能）
static func opens_known(id: StringName) -> bool:
	return FACILITIES.has(id) or FEATURES.has(id)


static func faction(id: StringName) -> FactionDef:
	for f in factions():
		if f.id == id:
			return f
	return null


static func defs() -> Array[CommissionDef]:
	if _defs.is_empty():
		_defs.assign(ContentPaths.load_typed(ContentPaths.COMMISSIONS, CommissionDef))
		_defs.sort_custom(func(a: CommissionDef, b: CommissionDef) -> bool: return a.order < b.order if a.order != b.order else String(a.id) < String(b.id))
	return _defs


static func def(id: StringName) -> CommissionDef:
	for d in defs():
		if d.id == id:
			return d
	if NoticeBoard.is_note(id) and active != null and active.notes.has(String(id)):     # 342 B2：告示栏的纸条
		return NoticeBoard.def_of(String(id), active.notes[String(id)])
	return null


## 这一方的委托，按 order
static func of_faction(id: StringName, pool: Array = []) -> Array[CommissionDef]:
	var out: Array[CommissionDef] = []
	for d in (pool if not pool.is_empty() else defs()):
		if (d as CommissionDef).faction == id:
			out.append(d)
	return out
#endregion


#region 声望
## 档位的默认声望：入门 1、调查 2、结案 3、模板 1
static func default_reputation(tier: StringName) -> int:
	match tier:
		CommissionDef.INQUIRY:
			return 2
		CommissionDef.FINALE:
			return 3
	return 1


static func reputation_of(d: CommissionDef) -> int:
	return d.reputation if d.reputation > 0 else default_reputation(d.tier)


## 报告 389：接这一份要多少声望（[member CommissionDef.min_rep]；没写按档位：调查、结案各到这一方那个节点的数）
static func required_rep(d: CommissionDef) -> int:
	if d.min_rep >= 0:
		return d.min_rep
	match d.tier:
		CommissionDef.INQUIRY:
			return effect_rep(faction(d.faction), EFFECT_INQUIRY, INQUIRY_REP)
		CommissionDef.FINALE:
			return effect_rep(faction(d.faction), EFFECT_FINALE, FINALE_REP)
	return 0
#endregion


#region 声望节点（报告 389）
## 这一方的节点，按声望从小到大（同一个数按表里的先后）
static func nodes_of(f: FactionDef) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if f == null:
		return out
	for i in f.nodes.size():
		out.append(f.nodes[i])
	var order := {}
	for i in out.size():
		order[out[i]] = i
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := int(a.get("rep", 0))
		var rb := int(b.get("rep", 0))
		return ra < rb if ra != rb else int(order[a]) < int(order[b]))
	return out


static func node_of(f: FactionDef, node_id: StringName) -> Dictionary:
	if f != null:
		for n in f.nodes:
			if String(n.get("id", "")) == String(node_id):
				return n
	return {}


static func is_placeholder(n: Dictionary) -> bool:
	return bool(n.get("placeholder", false))


## 这个节点到了没有（占位的永远不算到）
static func reached(book: CommissionBook, f: FactionDef, n: Dictionary) -> bool:
	if f == null or n.is_empty() or is_placeholder(n):
		return false
	return (book.rep_of(f.id) if book != null else 0) >= int(n.get("rep", 0))


## 到了的、带这个效果的节点（按声望排）
static func reached_with(book: CommissionBook, f: FactionDef, effect: StringName) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in nodes_of(f):
		if StringName(String(n.get("effect", ""))) == effect and reached(book, f, n):
			out.append(n)
	return out


## 带这个效果的节点有没有到一个
static func has_effect(book: CommissionBook, f: FactionDef, effect: StringName) -> bool:
	return not reached_with(book, f, effect).is_empty()


## 带这个效果、参数是 [param value] 的第一个节点（没有 = 空）
static func node_with(f: FactionDef, effect: StringName, value: Variant = null) -> Dictionary:
	for n in nodes_of(f):
		if StringName(String(n.get("effect", ""))) == effect and (value == null or String(n.get("value", "")) == String(value)):
			return n
	return {}


## 带这个效果的第一个节点要多少声望（没有 = [param fallback]）
static func effect_rep(f: FactionDef, effect: StringName, fallback: int = -1) -> int:
	var n := node_with(f, effect)
	return int(n.get("rep", fallback)) if not n.is_empty() else fallback


## 下一个还没到的节点（占位的也算，刻度上看得见）；都到了 = 空
static func next_node(book: CommissionBook, f: FactionDef) -> Dictionary:
	var r := book.rep_of(f.id) if book != null and f != null else 0
	for n in nodes_of(f):
		if int(n.get("rep", 0)) > r:
			return n
	return {}


## 声望页上「下一样」写哪个（FAVOR-01）：同一个声望数上有几个时，先写开放的服务，再写提升，最后才是开放委托的那两个
static func next_perk(book: CommissionBook, f: FactionDef) -> Dictionary:
	var first := next_node(book, f)
	var best := first
	for n in nodes_of(f):
		if not first.is_empty() and int(n.get("rep", 0)) == int(first.get("rep", 0)) and _perk_rank(n) < _perk_rank(best):
			best = n
	return best


static func _perk_rank(n: Dictionary) -> int:
	if StringName(String(n.get("effect", ""))) in [EFFECT_INQUIRY, EFFECT_FINALE, EFFECT_REGULAR]:
		return 2
	return 0 if String(n.get("kind", "")) == String(KIND_OPEN) else 1


## 到下一个节点还差几点（都到了 = 0）
static func rep_to_next(book: CommissionBook, f: FactionDef) -> int:
	var n := next_node(book, f)
	if n.is_empty():
		return 0
	return maxi(0, int(n.get("rep", 0)) - (book.rep_of(f.id) if book != null else 0))


## 声望从 [param before] 涨到 [param after] 这一下跨过的节点（占位的不算）
static func crossed(f: FactionDef, before: int, after: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n in nodes_of(f):
		var at := int(n.get("rep", 0))
		if not is_placeholder(n) and at > before and at <= after:
			out.append(n)
	return out


## 一个节点给什么（刻度悬停、通知用；占位和没到的隐藏节点 = 「？？？？」）。[param faith_defs] 给神的名字（id → [FaithDef]）
static func node_text(n: Dictionary, faith_defs: Dictionary = {}, book: CommissionBook = null, f: FactionDef = null) -> String:
	if n.is_empty() or is_placeholder(n) or (bool(n.get("hidden", false)) and not reached(book, f, n)):
		return UiText.t("node.unknown")
	var eff := String(n.get("effect", ""))
	var v: Variant = n.get("value", null)
	match eff:
		"commission":
			var d := def(StringName(String(v)))
			return UiText.t("node.effect_commission") % (Names.of(d) if d != null else String(v))
		"god":
			var fd := faith_defs.get(StringName(String(v)), null) as FaithDef
			return UiText.t("node.effect_god") % (Names.of(fd) if fd != null else String(v))
		"faith_xp":
			return UiText.t("node.effect_faith_xp") % roundi(float(v if v != null else 0.1) * 100.0)
		"pick_aids":     # 396：[重选次数, 跳过次数]；种类是「开放」的写「开启」，「提升」的写「+N」
			var a: Array = v if v is Array and (v as Array).size() >= 2 else [0, 0]
			var bits: PackedStringArray = []
			var opening := StringName(String(n.get("kind", ""))) == KIND_OPEN
			for i in 2:
				if int(a[i]) > 0:
					bits.append(UiText.t("node.aid_open_%d" % i) % int(a[i]) if opening else UiText.t("node.aid_more_%d" % i) % int(a[i]))
			return UiText.t("node.aid_join").join(bits)
		"alchemy_loss":
			return UiText.t("node.effect_alchemy_loss") % roundi(float(v if v != null else 0.0) * 100.0)
		"specialty":     # FACTION-01
			return UiText.t("node.effect_specialty") % Specialties.name_of(f) if f != null else UiText.t("node.effect_specialty_plain")
		"canteen_pot", "canteen_store":
			var a: Array = v if v is Array and (v as Array).size() >= 2 else [0, 0]
			return UiText.t("node.effect_" + eff) % [int(a[0]), int(a[1])]
	return UiText.t("node.effect_" + eff)


## 报告 389 第七节：这一方声望每攒多少多一份赠礼（[member FactionDef.gift_every]，0 = 没有赠礼）
static func gift_every(f: FactionDef) -> int:
	return maxi(0, f.gift_every) if f != null else 0


## 这一方攒下、还没领的赠礼份数（声望 / [method gift_every] − 领过的）
static func gifts_due(meta: MetaState, f: FactionDef) -> int:
	var every := gift_every(f)
	if meta == null or f == null or every <= 0:
		return 0
	return maxi(0, floori(float(meta.commissions.rep_of(f.id)) / float(every)) - int(meta.commissions.gifts_claimed.get(String(f.id), 0)))


## 委托簿里列出的各方加起来还有几份没领（委托簿入口的红点）
static func gifts_due_total(meta: MetaState) -> int:
	var n := 0
	for f in listed_factions():
		n += gifts_due(meta, f)
	return n


## 下一份还差几点声望
static func rep_to_next_gift(meta: MetaState, f: FactionDef) -> int:
	var every := gift_every(f)
	if meta == null or f == null or every <= 0:
		return 0
	return every - meta.commissions.rep_of(f.id) % every


## 一份赠礼可能给的那几样（[member FactionDef.gift_pool]；作者 11-24 16:49：领的时候随机给一样；点【赠礼】弹窗列出来）
static func gift_contents(f: FactionDef) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if f != null:
		for g in f.gift_pool:
			out.append(g)
	return out


## 点【领取】领一份：从 [method gift_contents] 里随机给一样 —— 金币直接加，道具进仓库（放不下进待入库）。
## 450：一样也可以是「按标签随机」（[method gift_roll]）：随机抽几种、每种几件。
## 返回 {"ok", "funds", "item": 最后一种道具 id, "items": 进了几件, "got": {道具 id: 件数}}
static func claim_gift(meta: MetaState, f: FactionDef, items: ItemDatabase = null, rng: RandomNumberGenerator = null) -> Dictionary:
	var out := {"ok": false, "funds": 0, "item": "", "items": 0, "got": {}}
	if gifts_due(meta, f) <= 0:
		return out
	var fresh := {}
	if not FactionGifts.next_is_old(meta, f):     # GIFT-01：新表，攒到时就定好了
		fresh = FactionGifts.take(meta, f, items, rng) if items != null else {}
		if fresh.is_empty():     # 现在一行都发不出：份数留着
			return out
	var rep := FactionGifts.old_rep(meta, f)
	meta.commissions.gifts_claimed[String(f.id)] = int(meta.commissions.gifts_claimed.get(String(f.id), 0)) + 1
	out["ok"] = true
	var gave: Array = []
	var pool := gift_contents(f)
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var picked: Array[Dictionary] = []
	if not fresh.is_empty():
		out["row"] = fresh["row"]
		meta.funds += int(fresh["funds"])
		out["funds"] = int(fresh["funds"])
		for id in fresh["got"]:
			for _i in int(fresh["got"][id]):
				gave.append(items.get_def(StringName(String(id))))
	elif not pool.is_empty():
		picked.append(pool[r.randi_range(0, pool.size() - 1)])
	for g in picked:
		var funds := maxi(0, int(g.get("funds", 0)))
		meta.funds += funds
		out["funds"] = int(out["funds"]) + funds
		var id := StringName(String(g.get("item", "")))
		if id != &"" and items != null and items.get_def(id) != null:
			for _i in maxi(1, int(g.get("count", 1))):
				gave.append(items.get_def(id))
			out["item"] = String(id)
		if is_tag_gift(g):
			gave.append_array(gift_roll(g, rep, items, r))
	var got: Dictionary = out["got"]
	for d in gave:
		var k := String((d as ItemDef).id)
		got[k] = int(got.get(k, 0)) + 1
		out["item"] = k
	if not gave.is_empty():
		out["items"] = int(meta.grant_lossless(gave)["stored"])
	meta.changed.emit()
	return out


#region 450：按标签随机的赠礼
## 赠礼里的一样写成 `{"tag": 道具标签, "kinds": [最少, 最多] 种, "count": [最少, 最多] 件/种,
## "weights": [各档基础权重], "tilt": [各档每 100 声望权重多几倍], "tier": "rarity" | "crop"}`：
## 领的时候从带这个标签、能随机出现的道具里（[method ItemDatabase.ids]）按档位权重抽几种（不重样，抽空了为止），每种随机几件。
## 档位权重 = weights[档] ×（1 + tilt[档] × 声望 / 100），不封顶（核心原则 2）；档位超出表 = 用最后一档。
## `tier` = "rarity"（默认）按道具稀有度分档；"crop" 按作物成熟局数分档（[method crop_tier]），和稀有度取大的
static func is_tag_gift(g: Dictionary) -> bool:
	return String(g.get("tag", "")) != ""


static func _range(g: Dictionary, key: String) -> Vector2i:
	var v: Variant = g.get(key, null)
	if v is Array and (v as Array).size() >= 2:
		var lo := maxi(1, int(v[0]))
		return Vector2i(lo, maxi(lo, int(v[1])))
	if v is int or v is float:
		return Vector2i(maxi(1, int(v)), maxi(1, int(v)))
	return Vector2i(1, 1)


## 几种（[min, max]）
static func gift_kinds(g: Dictionary) -> Vector2i:
	return _range(g, "kinds")


## 每种几件（[min, max]）
static func gift_count(g: Dictionary) -> Vector2i:
	return _range(g, "count")


## 作物分档：两局内熟 = 0，三到四局 = 1，五局以上 = 2（不是作物 = 0）
static func crop_tier(id: StringName) -> int:
	for c in Nursery.CROPS:
		var row: Dictionary = Nursery.CROPS[c]
		if StringName(row.get("product", &"")) == id:
			var runs := int(row.get("runs", 1))
			return 0 if runs <= 2 else (1 if runs <= 4 else 2)
	return 0


## 这一件在这一样里算第几档
static func gift_tier(g: Dictionary, d: ItemDef) -> int:
	if d == null:
		return 0
	var t := maxi(0, d.rarity)
	if String(g.get("tier", "rarity")) == "crop":
		t = maxi(t, crop_tier(d.id))
	return t


static func _tier_weight(g: Dictionary, tier: int, rep: int) -> float:
	var ws: Array = g.get("weights", []) if g.get("weights", null) is Array else []
	var ts: Array = g.get("tilt", []) if g.get("tilt", null) is Array else []
	var base := 1.0 if ws.is_empty() else float(ws[mini(tier, ws.size() - 1)])
	var tilt := 0.0 if ts.is_empty() else float(ts[mini(tier, ts.size() - 1)])
	return maxf(0.0, base * (1.0 + tilt * float(maxi(0, rep)) / 100.0))


## 能抽到的：{道具 id: 档位}
static func gift_candidates(g: Dictionary, items: ItemDatabase) -> Dictionary:
	var out := {}
	if items == null or not is_tag_gift(g):
		return out
	var tag := StringName(String(g["tag"]))
	var ids := items.ids()
	Ids.sort(ids)
	for id in ids:
		var d := items.get_def(id)
		if d != null and d.tags.has(tag):
			out[id] = gift_tier(g, d)
	return out


## 现在这点声望下，抽一种落在各档的概率（0..1，下标 = 档位；只列有道具的档，没道具的档是 0）
static func gift_odds(g: Dictionary, rep: int, items: ItemDatabase) -> Array[float]:
	var cands := gift_candidates(g, items)
	var top := 0
	for id in cands:
		top = maxi(top, int(cands[id]))
	var per: Array[float] = []
	per.resize(top + 1)
	per.fill(0.0)
	var total := 0.0
	for id in cands:
		var w := _tier_weight(g, int(cands[id]), rep)
		per[int(cands[id])] += w
		total += w
	if total > 0.0:
		for i in per.size():
			per[i] /= total
	return per


## 抽一份：几种不重样，每种随机几件。返回道具（一件一个 [ItemDef]）
static func gift_roll(g: Dictionary, rep: int, items: ItemDatabase, rng: RandomNumberGenerator) -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	var cands := gift_candidates(g, items)
	var left: Array = cands.keys()
	var k := gift_kinds(g)
	var c := gift_count(g)
	for _i in rng.randi_range(k.x, k.y):
		if left.is_empty():
			break
		var total := 0.0
		for id in left:
			total += _tier_weight(g, int(cands[id]), rep)
		var at := left.size() - 1
		if total > 0.0:
			var roll := rng.randf() * total
			for j in left.size():
				roll -= _tier_weight(g, int(cands[left[j]]), rep)
				if roll < 0.0:
					at = j
					break
		var id: StringName = left[at]
		left.remove_at(at)
		var d := items.get_def(id)
		for _n in rng.randi_range(c.x, c.y):
			out.append(d)
	return out
#endregion


## 342 B2：剧情委托（不是模板）
static func is_story(d: CommissionDef) -> bool:
	return d != null and d.tier != CommissionDef.TEMPLATE


## 342 B2：开 [param facility] 的那份剧情（没有 = null）
static func opener_of(facility: StringName) -> CommissionDef:
	for d in defs():
		if d.opens == facility:
			return d
	return null


#endregion


#region 接取
## 能不能接：空串 = 能；否则是原因（[constant WHY_HIDDEN] 这些）。[param pick] = 接单时要选的（配方 id），[param picks] = 现在能选的
static func why_not(book: CommissionBook, d: CommissionDef, pick: StringName = &"", picks: Array = []) -> String:
	var f := faction(d.faction) if d != null else null
	if d == null or f == null or not f.listed or not (present(book, f) or (heralding(book, f) and d.id == f.herald)):
		return WHY_HIDDEN     # 396 第九节：人没来之前只露那份接应的剧情委托
	var st := book.state_of(d.id)
	if st == CommissionBook.TAKEN or st == CommissionBook.READY:
		return WHY_TAKEN
	if book.unopened.has(String(d.id)):
		return WHY_HIDDEN     # PACE-01
	if NoticeBoard.is_note(d.id) and not book.pins.has(String(d.id)):     # 342 B2：纸条只能从栏上接
		return WHY_HIDDEN
	if book.is_done(d.id) and d.tier != CommissionDef.TEMPLATE:
		return WHY_DONE
	if d.mutex != &"" and book.mutex.has(String(d.mutex)):
		return WHY_MUTEX
	if (book.rep_of(f.id) if book != null else 0) < required_rep(d):
		return WHY_REP
	for r in d.requires:
		if not book.is_done(r):
			return WHY_REQUIRES
	if not is_story(d) and _taken_regular(book) >= SLOTS:
		return WHY_SLOTS
	if needs_pick(d) and st != CommissionBook.PAUSED and (pick == &"" or not picks.has(pick)):
		return WHY_PICK
	return ""


static func _taken_regular(book: CommissionBook) -> int:
	return book.in_hand().filter(func(id: StringName) -> bool: return not is_story(def(id))).size()


## 342 B2：够格的剧情自动接上（暂缓过的接着做；要先选配方的留给玩家点）。返回这回接上的 id
static func auto_take(book: CommissionBook) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in defs():
		if not is_story(d) or needs_pick(d) or book.state_of(d.id) == CommissionBook.TAKEN or book.state_of(d.id) == CommissionBook.READY:
			continue
		if take(book, d):
			out.append(d.id)
	return out


## 342 B2：营地当场办 —— 停在 `camp_report` 那一步：卡上的【完成】，记一次并当场结案；停在 `hand_in`：【交货】，
## 把仓库里合格的交上去（够几件交几件），交够直接结案。返回 [method credit] 的结果（交货另有 `handed` = 交了几件）
## 作者 2026-11-27：交货由玩家挑 —— [param uids] 给了就只交这几件（不合格 / 锁着的 / 超出还差件数的跳过）；
## 空 = 照 [method hand_in_picks] 的默认挑法（测试、旧调用）
static func report(meta: MetaState, d: CommissionDef, items: ItemDatabase = null, uids: Array = []) -> Dictionary:
	var s := current_stage(meta.commissions, d.id) if meta != null and d != null else -1
	if s < 0 or s >= d.stages.size() or not CAMP_GOALS.has(d.stages[s].goal):
		return {"ok": false, "step": false, "done": false}
	if d.stages[s].goal == &"hand_in":
		return _hand_in(meta, d, s, items, uids)
	return _close_in_camp(meta, d, s, items)


## ENVOY-01：两份材料里点第 [param line] 处。点错不记、可以再点；点对了这一步办成、当场结案（同 [method report]）
static func compare(meta: MetaState, d: CommissionDef, line: int, items: ItemDatabase = null) -> Dictionary:
	var s := current_stage(meta.commissions, d.id) if meta != null and d != null else -1
	if s < 0 or s >= d.stages.size() or d.stages[s].goal != &"compare" \
			or line != CaseFile.odd(d.stages[s].params, CaseFile.seed_of(meta, d.id)):
		return {"ok": false, "step": false, "done": false}
	return _close_in_camp(meta, d, s, items)


## 营地里当场办成的一步：记一次；是最后一步就当场结案
static func _close_in_camp(meta: MetaState, d: CommissionDef, stage: int, items: ItemDatabase) -> Dictionary:
	var r := credit(meta, d, stage, "camp", items)
	if bool(r.get("ready", false)):
		var rcs := meta.commissions.receipts
		if not rcs.is_empty() and String(rcs[0].get("kind", "")) == "ready" and String(rcs[0].get("id", "")) == String(d.id):
			rcs.pop_front()     # 当场就结案：「办成了，点完成」那条不留
		var c := claim(meta, d, items)
		r["done"] = c["done"]
		r["got"] = c.get("got", {})
	return r


#region GUILD-01：营地里挑一样（`choose`）
## `{"text", "texts"}` 这一类小字典的字；[param key] = "say" 时读 say / says
static func words(row: Variant, key: String = "text") -> String:
	return Names.pick((row as Dictionary).get(key + "s", {}), String((row as Dictionary).get(key, ""))) if row is Dictionary else ""


## 现在要在营地挑的是什么（`{"ask", "options"}`，没有 = 空）：停在 `choose` 那一步；办成了、要先认出来才领得到酬（[member CommissionDef.report]）；
## 或者接着「打选定的猎物」（出征前挑，没出发随时改）
static func choice_of(book: CommissionBook, d: CommissionDef) -> Dictionary:
	if book == null or d == null:
		return {}
	if is_ready(book, d.id):
		return d.report
	var s := current_stage(book, d.id)
	return d.stages[s].params if s >= 0 and s < d.stages.size() and d.stages[s].params.has("options") else {}


## 这几样里有标准答案（写了 `right`）
static func is_judged(choice: Dictionary) -> bool:
	return (choice.get("options", []) as Array).any(func(o: Dictionary) -> bool: return bool(o.get("right", false)))


static func option_of(d: CommissionDef, pick: String) -> Dictionary:
	var all: Array = d.report.get("options", []).duplicate() if d != null else []
	for st in (d.stages if d != null else [] as Array[CommissionStage]):
		all.append_array(st.params.get("options", []))
	for o: Dictionary in all:
		if String(o.get("id", "")) == pick:
			return o
	return {}


## 挑 [param pick] 对不对（没写 `right` 的哪样都对）
static func choose_check(book: CommissionBook, d: CommissionDef, pick: String) -> bool:
	var choice := choice_of(book, d)
	var judged := is_judged(choice)
	return (choice.get("options", []) as Array).any(func(o: Dictionary) -> bool: return String(o.get("id", "")) == pick and (bool(o.get("right", false)) or not judged))


## 挑了 [param pick]：有标准答案的选错了什么也不记（`wrong`），可以再选；对了就当场结案。挑猎物只记下是哪头，打赢了才算。
## 返回同 [method credit]，另有 `wrong`
static func choose(meta: MetaState, d: CommissionDef, pick: String, items: ItemDatabase = null) -> Dictionary:
	var out := {"ok": false, "step": false, "done": false, "wrong": false}
	var options: Array = choice_of(meta.commissions, d).get("options", []) if meta != null else []
	if not options.any(func(o: Dictionary) -> bool: return String(o.get("id", "")) == pick):
		return out
	if not choose_check(meta.commissions, d, pick):
		out["wrong"] = true
		return out
	(meta.commissions.entries[String(d.id)] as Dictionary)["pick"] = pick
	if is_ready(meta.commissions, d.id):
		out.merge(claim(meta, d, items), true)
		return out
	var s := current_stage(meta.commissions, d.id)
	if d.stages[s].goal != &"choose":
		out["ok"] = true
		return out
	var got := credit(meta, d, s, "choose", items)
	if bool(got.get("ready", false)):
		meta.commissions.receipts.pop_front()     # 当场就结案，「办成了，点完成」那条不留
		got.merge(claim(meta, d, items), true)
	got["wrong"] = false
	return got


## 这一步要做什么；`{pick}` = 前面挑定的那一样（还没挑就写「选定的猎物」）
static func stage_text(d: CommissionDef, stage: int, pick: String = "") -> String:
	var st := d.stages[stage]
	var text := Names.pick(st.texts, st.text)
	if not text.contains("{pick}"):
		return text
	var o := option_of(d, pick)
	return text.replace("{pick}", words(o, "name") if not o.is_empty() else UiText.t("track.any_prey"))
#endregion


## 作者 2026-11-21：点【完成】—— 办成了的委托这时才发酬金、开设施（后面的剧情跟着出来）。返回 {"ok", "done", "got"}
static func claim(meta: MetaState, d: CommissionDef, items: ItemDatabase = null) -> Dictionary:
	if meta == null or d == null or meta.commissions.state_of(d.id) != CommissionBook.READY:
		return {"ok": false, "done": false}
	if not d.report.is_empty() and String(meta.commissions.entry(d.id).get("pick", "")) == "":
		return {"ok": false, "done": false}     # GUILD-01：先认出来（[method choose]）
	return {"ok": true, "done": true, "got": _complete(meta, d, items)}


## 办成了、等点【完成】
static func is_ready(book: CommissionBook, id: StringName) -> bool:
	return book != null and book.state_of(id) == CommissionBook.READY


## 现在就能点【完成】：办成了等点的，或接着、停在营地报到那一步的（委托页卡上的【完成】键同一个判断）
static func finishable(book: CommissionBook, d: CommissionDef) -> bool:
	if book == null or d == null:
		return false
	if is_ready(book, d.id):
		return true
	var s := current_stage(book, d.id)
	return s >= 0 and s < d.stages.size() and d.stages[s].goal == &"camp_report"


## 作者 2026-12-05：能点【完成】的有几份 —— [param story] 1 = 只数剧情，0 = 只数剧情以外（告示栏），-1 = 全数
static func finishable_count(book: CommissionBook, story: int = -1) -> int:
	var n := 0
	if book == null:
		return 0
	for id in book.entries:
		var d: CommissionDef = null
		if NoticeBoard.is_note(StringName(id)):     # 告示栏的纸条不在 [method defs] 里
			d = NoticeBoard.def_of(String(id), book.notes[String(id)]) if book.notes.has(String(id)) else null
		else:
			d = def(StringName(id))
		if d == null or (story >= 0 and is_story(d) != (story == 1)):
			continue
		if finishable(book, d):
			n += 1
	return n


## 342 B2：现在停在营地能办的那一步（交货要仓库里至少有一件合格的，所以要 [param meta]）
static func can_report(book: CommissionBook, d: CommissionDef, meta: MetaState = null) -> bool:
	var s := current_stage(book, d.id) if d != null else -1
	if s < 0 or s >= d.stages.size() or not CAMP_GOALS.has(d.stages[s].goal):
		return false
	return d.stages[s].goal != &"hand_in" or not hand_in_picks(meta, d, s).is_empty()


## 342 B2：这一步能收这件吗（任务物不收）
static func hand_in_fits(stage: CommissionStage, item: ItemDef) -> bool:
	if stage == null or item == null or item.tags.has(&"commission"):
		return false
	var want := String(stage.params.get("id", ""))
	if want != "":
		return String(item.id) == want
	if String(stage.params.get("tag", "")) != "":     # GUILD-01：按标签收材料（兽材）
		return item.tags.has(&"material") and item.tags.has(StringName(String(stage.params["tag"]))) and item.rarity >= int(stage.params.get("min", 0))
	if not (stage.params.get("ids", []) as Array).is_empty():     # COMM-01：几样里哪样都行
		return (stage.params["ids"] as Array).has(String(item.id))
	return SmithRecipeDef.slot_fits({"material": String(stage.params.get("material", "")), "min": int(stage.params.get("min", 0))}, item)


## 作者 2026-11-27：交货能挑的 —— 仓库里合格、没锁的全部，价值低的在前（同价稀有度低的在前）
static func hand_in_choices(meta: MetaState, d: CommissionDef, stage: int) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if meta == null or meta.warehouse == null or d == null or stage < 0 or stage >= d.stages.size():
		return out
	var st := d.stages[stage]
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		if not it.is_locked_by_player() and hand_in_fits(st, it.def):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of_instance(a)
		var vb := ItemValue.of_instance(b)
		if va != vb:
			return va < vb
		if a.def.rarity != b.def.rarity:
			return a.def.rarity < b.def.rarity
		return a.uid < b.uid)
	return out


## 这一步还差几件
static func hand_in_need(meta: MetaState, d: CommissionDef, stage: int) -> int:
	if meta == null or d == null or stage < 0 or stage >= d.stages.size():
		return 0
	return maxi(0, maxi(1, d.stages[stage].count) - int(meta.commissions.entry(d.id).get("progress", 0)))


## 342 B2：默认挑法（交货窗的【填满】、炼金的保护）：能挑的里价值最低的几件，最多到还差的件数
static func hand_in_picks(meta: MetaState, d: CommissionDef, stage: int) -> Array[ItemInstance]:
	return hand_in_choices(meta, d, stage).slice(0, hand_in_need(meta, d, stage))


static func _hand_in(meta: MetaState, d: CommissionDef, stage: int, items: ItemDatabase, uids: Array = []) -> Dictionary:
	var out := {"ok": false, "step": false, "done": false, "handed": 0}
	var picks := hand_in_picks(meta, d, stage)
	if not uids.is_empty():
		var want := {}
		for u in uids:
			want[int(u)] = true
		picks = []
		for it in hand_in_choices(meta, d, stage):
			if want.has(it.uid) and picks.size() < hand_in_need(meta, d, stage):
				picks.append(it)
		if picks.is_empty():
			return out
	for it in picks:
		if meta.warehouse.remove(it.uid) == null:
			continue
		var r := credit(meta, d, stage, "uid:%d" % it.uid, items)
		if not bool(r["ok"]):
			continue
		out["ok"] = true
		out["handed"] = int(out["handed"]) + 1
		out["step"] = bool(out["step"]) or bool(r["step"])
		if bool(r["done"]):
			out["done"] = true
			out["got"] = r["got"]
	return out


## 342 B2：这一方的常规委托开了没有：到了结案那个节点（报告 389），且办完了这一方的许可单
static func regular_open(book: CommissionBook, f: FactionDef) -> bool:
	if f != null and has_effect(book, f, EFFECT_REGULAR):
		return true
	return f != null and has_effect(book, f, EFFECT_FINALE) and (f.permit == &"" or book.is_done(f.permit))


## 接单时要不要先选一样（配方实验）
static func needs_pick(d: CommissionDef) -> bool:
	return d != null and d.stages.any(func(s: CommissionStage) -> bool: return s.goal == &"smith_forge")


## 接下（暂缓过的接着做，进度照旧）。返回接成没有
static func take(book: CommissionBook, d: CommissionDef, pick: StringName = &"", picks: Array = []) -> bool:
	if why_not(book, d, pick, picks) != "":
		return false
	var e: Dictionary = book.entry(d.id).duplicate(true)
	if String(e.get("state", "")) != CommissionBook.PAUSED:
		e["stage"] = 0
		e["progress"] = 0
		e["keys"] = []
		e["pick"] = String(pick)
	e["state"] = CommissionBook.TAKEN
	e["times"] = int(e.get("times", 0))
	e["seq"] = _next_seq(book)
	book.entries[String(d.id)] = e
	NoticeBoard.on_taken(book, d.id)
	return true


static func _next_seq(book: CommissionBook) -> int:
	var n := 0
	for k in book.entries:
		n = maxi(n, int((book.entries[k] as Dictionary).get("seq", 0)))
	return n + 1


## 暂缓：不占位，进度保留
static func pause(book: CommissionBook, id: StringName) -> bool:
	if book.state_of(id) != CommissionBook.TAKEN or is_story(def(id)) or NoticeBoard.is_note(id):     # 342 B2：剧情常驻、纸条全带进局，都不暂缓
		return false
	book.entries[String(id)]["state"] = CommissionBook.PAUSED
	return true


## 放弃：进度清掉（完成过几次留着），可以重接
static func abandon(book: CommissionBook, id: StringName) -> bool:
	var st := book.state_of(id)
	if (st != CommissionBook.TAKEN and st != CommissionBook.PAUSED) or is_story(def(id)):     # 342 B2：剧情不放弃；办成了的不放弃
		return false
	if NoticeBoard.is_note(id):     # 342 B2：放弃的纸条不回栏上
		NoticeBoard.discard(book, id)
		return true
	var times := int(book.entry(id).get("times", 0))
	if times > 0:
		book.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": times, "pick": "", "seq": 0}
	else:
		book.entries.erase(String(id))
	return true
#endregion


#region 记账
## 这份委托现在在第几步（没在做 = -1）
static func current_stage(book: CommissionBook, id: StringName) -> int:
	return int(book.entry(id).get("stage", 0)) if book.state_of(id) == CommissionBook.TAKEN else -1


## COMM-01：「每张图一次」「每种来头一次」（[constant ONCE_KEYS]）的那一步，已经记过哪几个（现在不是这种步骤 = 空）
static func maps_done(book: CommissionBook, d: CommissionDef) -> Array[String]:
	var out: Array[String] = []
	var s := current_stage(book, d.id) if book != null and d != null else -1
	if s < 0 or s >= d.stages.size() or not ONCE_KEYS.has(String(d.stages[s].params.get("per", ""))):
		return out
	var head := KEY_FMT % [d.id, s, String(ONCE_KEYS[String(d.stages[s].params["per"])]) % ""]
	for k in book.entry(d.id).get("keys", []):
		if String(k).begins_with(head):
			out.append(String(k).trim_prefix(head))
	return out


## 记一次进度：只认正在做、正停在 [param stage] 这一步的；同一个 [param key] 只记一次。
## 这一步做够了进下一步。最后一步做完：交货直接结案（[method _complete]）；别的停在「办成了」，等玩家点【完成】（[method claim]）。
## 返回 {"ok": 记上没有, "step": 进了下一步, "ready": 办成了等点完成, "done": 结案, "got": 结案发的}
static func credit(meta: MetaState, d: CommissionDef, stage: int, key: String, items: ItemDatabase = null) -> Dictionary:
	var out := {"ok": false, "step": false, "done": false}
	if meta == null or d == null:
		return out
	var book := meta.commissions
	if current_stage(book, d.id) != stage or stage < 0 or stage >= d.stages.size():
		return out
	var e: Dictionary = book.entries[String(d.id)]
	var k := KEY_FMT % [d.id, stage, key]
	if (e["keys"] as Array).has(k):
		return out
	(e["keys"] as Array).append(k)
	e["progress"] = int(e["progress"]) + 1
	out["ok"] = true
	if int(e["progress"]) < maxi(1, d.stages[stage].count):
		return out
	e["progress"] = 0
	e["stage"] = stage + 1
	out["step"] = true
	if int(e["stage"]) < d.stages.size():
		book.add_receipt({"id": String(d.id), "kind": "step", "stage": stage, "run": meta.runs})
		return out
	if d.stages[stage].goal == &"hand_in":     # 作者 2026-11-21：交货交够直接算完成
		out["done"] = true
		out["got"] = _complete(meta, d, items)
		return out
	e["state"] = CommissionBook.READY
	e["stage"] = stage
	e["progress"] = maxi(1, d.stages[stage].count)
	out["ready"] = true
	book.add_receipt({"id": String(d.id), "kind": "ready", "stage": stage, "run": meta.runs})
	return out


## 一方加声望；389：跨过的节点进通知
static func _gain(book: CommissionBook, id: StringName, gain: int) -> void:
	var before := book.rep_of(id)
	book.rep[String(id)] = before + gain
	for n in crossed(faction(id), before, before + gain):
		book.node_news.append({"faction": String(id), "node": String(n.get("id", ""))})


## EVENT-MORE-02：现在真的在营地的几方（没登场的、约好还没来的都不算）
static func here(book: CommissionBook) -> Array[StringName]:
	var out: Array[StringName] = []
	for f in factions():
		if f.listed and present(book, f):
			out.append(f.id)
	return out


## EVENT-MORE-02：局里的事件动一方的声望，返回真的动了多少。没到营地的不动；
## 减到最近一个已经开放的节点、或者已经攒够的谢礼那一档为止：给过的不收回
static func move_rep(meta: MetaState, id: StringName, amount: int, items: ItemDatabase) -> int:
	if meta == null or not here(meta.commissions).has(id):
		return 0
	var book := meta.commissions
	var before := book.rep_of(id)
	if amount >= 0:
		_gain(book, id, amount)
		FactionGifts.sync(meta, items)
		return amount
	var f := faction(id)
	var stop := 0
	for n in nodes_of(f):
		if reached(book, f, n):
			stop = maxi(stop, int(n.get("rep", 0)))
	var every := gift_every(f)
	if every > 0:
		stop = maxi(stop, before - before % every)
	var after := mini(before, maxi(stop, before + amount))
	book.rep[String(id)] = after
	return after - before


## 结案：声望、署名、互斥、酬金，写回执。返回发了什么 {"rep", "funds", "items"}
static func _complete(meta: MetaState, d: CommissionDef, items: ItemDatabase) -> Dictionary:
	var book := meta.commissions
	var fid := String(d.faction)
	var gain := reputation_of(d)
	_gain(book, d.faction, gain)
	if d.partner != &"":     # JOINT-01：联合委托两方各得一份
		_gain(book, d.partner, gain)
	FactionGifts.sync(meta, items)     # GIFT-01：攒够的份数当场定好
	if d.tier == CommissionDef.FINALE:
		book.signed[fid] = true     # 389 起不再影响什么，只是记一笔
	if d.mutex != &"":
		book.mutex[String(d.mutex)] = String(d.id)
	if d.opens != &"":
		book.grants[String(d.opens)] = true
	var times := int(book.entry(d.id).get("times", 0)) + 1
	var pick := String(book.entry(d.id).get("pick", "")) if not d.replies.is_empty() else ""     # GUILD-01：有回话的记着选了哪样
	book.entries[String(d.id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": times, "pick": pick, "seq": 0}
	var got := {"rep": gain, "funds": maxi(0, d.funds), "items": 0, "faction": fid, "opens": String(d.opens)}
	meta.funds += maxi(0, d.funds)
	if not d.items.is_empty() and items != null:
		var gifts: Array = []
		for id in d.items:
			for _i in maxi(0, int(d.items[id])):
				var item := items.get_def(StringName(String(id)))
				if item != null:
					gifts.append(item)
		got["items"] = int(meta.grant_lossless(gifts)["stored"])
	var rc := {"id": String(d.id), "kind": "done", "stage": d.stages.size() - 1, "run": meta.runs}
	if pick != "":
		rc["pick"] = pick
	if NoticeBoard.is_note(d.id):     # 342 B2：纸条下一局结算时清掉，回执自己记名字
		rc["name"] = Names.of(d)
		(book.notes[String(d.id)] as Dictionary)["done_run"] = meta.runs
	book.add_receipt(rc)
	return got


## 一局结束：把这一局记下的进度并进局外（和 [method MetaState.absorb] 同一次结算，重复结算由 `settled_runs` 挡掉）。
## [param rows] 每条 {"id": 委托 id, "stage": 第几步, "key": 那一处, "via": "self" / "entrust"}；
## [param extracted] = 本人撤离成功，[param entrusted] = 这一局托付交出去过（托付成功）。
## 现场交付的照记；带回的看撤离 / 托付，没带回写一条「重做」回执。返回 {"credited": 记上几条, "redo": 要重做几条}
static func merge_run(meta: MetaState, rows: Array, extracted: bool, entrusted: bool, items: ItemDatabase = null) -> Dictionary:
	var out := {"credited": 0, "redo": 0}
	if meta == null:
		return out
	for raw in rows:
		if not (raw is Dictionary):
			continue
		var row := raw as Dictionary
		var d := def(StringName(String(row.get("id", ""))))
		var stage := int(row.get("stage", -1))
		if d == null or stage < 0 or stage >= d.stages.size():
			continue
		var s := d.stages[stage]
		var counts := s.where == CommissionStage.FIELD
		if s.where == CommissionStage.CARRY:
			counts = extracted or (String(row.get("via", "self")) == "entrust" and s.entrust_ok and entrusted)
		if not counts:
			if current_stage(meta.commissions, d.id) == stage:
				meta.commissions.add_receipt({"id": String(d.id), "kind": "redo", "stage": stage, "run": meta.runs})
				out["redo"] = int(out["redo"]) + 1
			continue
		if row.has("choice") and current_stage(meta.commissions, d.id) == stage:     # GUILD-01：这一步玩家选了哪条路
			(meta.commissions.entries[String(d.id)] as Dictionary)["pick"] = String(row["choice"])
		if bool(credit(meta, d, stage, String(row.get("key", "")), items)["ok"]):
			out["credited"] = int(out["credited"]) + 1
	return out
#endregion


#region 校验（导入之后整批查：前置与互斥要对着全部委托）
## 全部委托一起查：前置得是同一方、存在、不成环；结案的前置要齐（这一方的调查都列上）。返回问题清单（空 = 没问题）
static func validate_all(pool: Array, faction_pool: Array) -> Array[String]:
	var problems: Array[String] = []
	var by_id := {}
	for d in pool:
		by_id[(d as CommissionDef).id] = d
	var fids := faction_pool.map(func(f: FactionDef) -> StringName: return f.id)
	for d: CommissionDef in pool:
		if not fids.has(d.faction):
			problems.append("%s：找不到阵营 %s" % [d.id, d.faction])
		for r in d.requires:
			if not by_id.has(r):
				problems.append("%s：前置 %s 不存在" % [d.id, r])
			elif (by_id[r] as CommissionDef).faction != d.faction:
				problems.append("%s：前置 %s 不是同一方" % [d.id, r])
		if _cycles(d.id, by_id, {}):
			problems.append("%s：前置成环" % d.id)
	for f: FactionDef in faction_pool:     # 342 B2：许可单得是这一方的剧情
		if f.permit != &"" and (not by_id.has(f.permit) or (by_id[f.permit] as CommissionDef).faction != f.id or not is_story(by_id[f.permit])):
			problems.append("%s：许可单 %s 不是这一方的剧情" % [f.id, f.permit])
		if f.arrives == ARRIVES_HERALD and (not by_id.has(f.herald) or (by_id[f.herald] as CommissionDef).faction != f.id or not is_story(by_id[f.herald])):
			problems.append("%s：接应的剧情委托 %s 不是这一方的剧情" % [f.id, f.herald])     # 396 第九节
		for n in f.nodes:     # 389：「开放某份委托」的节点和那份委托要的声望得是同一个数
			if String(n.get("effect", "")) == "commission":
				var cid := StringName(String(n.get("value", "")))
				if not by_id.has(cid) or (by_id[cid] as CommissionDef).faction != f.id:
					problems.append("%s：节点 %s 开的委托 %s 不是这一方的" % [f.id, n.get("id", ""), cid])
				elif required_rep(by_id[cid]) != int(n.get("rep", 0)):
					problems.append("%s：节点 %s 在 %d，委托 %s 要 %d" % [f.id, n.get("id", ""), int(n.get("rep", 0)), cid, required_rep(by_id[cid])])
	return problems


static func _cycles(id: StringName, by_id: Dictionary, path: Dictionary) -> bool:
	if path.has(id):
		return true
	if not by_id.has(id):
		return false
	path[id] = true
	for r in (by_id[id] as CommissionDef).requires:
		if _cycles(r, by_id, path):
			return true
	path.erase(id)
	return false
#endregion
