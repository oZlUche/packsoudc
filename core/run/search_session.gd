## 在一个搜索点上搜（架构文档 6.2 / 5.4.2，M4-3）：搜几次是玩家手里的旋钮。
##
## 每搜一次：先按遭遇曲线掷一次 —— 中了就是遭遇（084：这一次**什么都翻不到**，直接开打），敌人由 [member encounter_builder] 现造
## （敌人池按 `search` 类型出人，5.10：搜到了才看得见），搜索到此为止；没中再按 [SearchRules] 找到几件（稀有度随深度与危险上偏）。没中可以继续搜，搜满 [member SearchRules.max_searches] 次就不能再搜，
## 但会话**不自动结束**（084：最后一次的收获要留给玩家亮出来、拖走），随时 [method leave] 才结束。
##
## 随机数只用节点的 `content_seed`：同一个点、同样的搜法，每次搜出来的一样。
## 搜过几次记进 `node.content["searches"]`，跟着图存。
class_name SearchSession
extends RefCounted

## 搜了一次：找到了什么、有没有遭遇（遭遇 = 敌人内容，没有 = 空字典）
signal searched(found: Array[StringName], encounter: Dictionary)
## 结束：&"left" 自己走的 / &"exhausted" 搜满了才走的 / &"encounter" 遭遇了
signal ended(reason: StringName)
## 收获容器换了一个（原来的放不下，换了高一格的；东西原位搬过去、uid 不变）。界面重新绑
signal haul_changed(box: GridInventory)

var node: MapNode = null
var rules: SearchRules = null
var items: ItemDatabase = null
var rng: RandomNumberGenerator = null
## 这个点的深度 0～1（[method EnemyPlacer.depths_of]）
var depth: float = 0.0
## 遭遇时造敌人内容：`Callable() -> Dictionary`。没设 = 这一章没有敌人池，遭遇掷中也只是空手而归
var encounter_builder: Callable = Callable()

var sample_owner: WeakRef
## 出征角色要在搜完时插一手（[method RoleRun.searched]）的那一局；null = 不用
var role_owner: WeakRef
## 本次搜索给玩家看的即时反馈，展示后从会话取走。
var result_notice := ""
var searches_done: int = 0
## 这个会话里找到过的全部（拿走了也还在这里记着）
var found: Array[StringName] = []
## 收获容器（6.1 的做法）：每搜一次找到的摆进来，亮出来的可以直接从这里拿走；会话结束时剩下的就是 [method haul]
var haul_box: GridInventory = null
## P04：普通搜索 / 宝箱 / 发掘（只有普通搜索的新实物生成词条）
const KIND_SEARCH := &"search"
const KIND_CHEST := &"chest"
const KIND_DIG := &"dig"
## P04-5 返修（A3）：这个点搜索随机数走到哪了，记进节点内容（跟着图存，字符串存 64 位状态，JSON 不丢精度）。
## 中途存档读回、关屏再开时会话重建，接着这个状态往下抽，不从头再来（以前读档后第二次搜用的是第一次的随机数）
const RNG_KEY := "search_rng"
## 这一次会话记不记 [constant RNG_KEY]（只在开了构筑小样入口的新局里，[member NodeEvents.resume_search_rng]）
var keep_rng: bool = false


## 节点里记着的随机数状态接到 [param p_rng] 上；没记过（第一次进、旧档）不动。返回接上了没有
static func resume_rng(node_: MapNode, key: String, p_rng: RandomNumberGenerator) -> bool:
	if node_ == null or p_rng == null or not node_.content.has(key):
		return false
	var raw := String(node_.content[key])
	if not raw.is_valid_int():
		return false
	p_rng.state = raw.to_int()
	return true


static func keep_rng_state(node_: MapNode, key: String, p_rng: RandomNumberGenerator) -> void:
	if node_ != null and p_rng != null:
		node_.content[key] = str(p_rng.state)
var kind: StringName = KIND_SEARCH
## P04：最近一次 [method search] 新放进收获箱的实例（遭遇了就是空的）
var last_new: Array[ItemInstance] = []
var encounter: Dictionary = {}
var active: bool = true
## 出征角色摆出来任选其一的几件（[method RoleRun.search_drew]）；没选之前不能再搜。[member choice_from] = 牌面上的来历
var choices: Array[StringName] = []
var choice_from := ""
## 095：翻到的东西按概率换成赐福版 `func(ids) -> ids`（NodeEvents 接）
var substitute: Callable = Callable()
## 127：每次搜的逐件稀有度下限（[method floor_for]，开会话时由 NodeEvents 设）；空 = 不保底
var search_floor: Array[int] = []
## 267：掷物多乘这一点所在段的产物表（[member MapNode.produce]，开会话时由 NodeEvents 设）。283：出征倾向删了，地图自带
var produce: Dictionary = {}
## 267：材料节点只出带这些标签的材料（`NodeRules.search_kinds`）；每件有 [member other_share] 的机会从普通池抽。空 = 普通搜索点
var only_tags: Array = []
var other_share: float = 0.0
## 大地之神【大地共鸣】：材料节点每搜一次多翻几件（只从这个点那一类里抽），翻到的交给 [member bonus_cb]（`func(ids: Array[StringName])`，给经验值）
var bonus_items: int = 0
var bonus_cb: Callable = Callable()
## 404：第一次搜必出的这几件（精英宝箱的保底），排在抽到的后面，不换赐福版
var fixed_finds: Array[StringName] = []
## SEARCH-01：这一次就给这几件，不抽（架子、兽窝里玩家指的那一件）
var given: Array[StringName] = []
## 大地之神【发掘】开的那一次：借这个点的深度、危险、产物表抽，但不算这个点搜过的次数、不读节点内容里的教程设置
var detached: bool = false
## HUNTER-BAG-01：开的是猎手留下的那一只，几档（-1 = 不是）。不算这个点搜过的次数，所以也是 [member detached]
var foe_chest: int = -1
## P04（Q-P04-1 答复）：这次普通搜索额外放行的包（规则默认不出包；资源点、选了材料类的那一次不放行）。只进主抽，档内各取基础权重 1，不吃产物表；
## 档的总权重不变（[method item_weights] 档内摊开）。由 [RunState] 在构筑小样新局开会话时设
var extra_ids: Array[StringName] = []
## 作者 12-25：头一次搜另有多大机会多翻到一只包、从哪个包池抽（[member ChapterDef.search_bag_chance]）
var bag_chance := 0.0
var bag_pool: BagPool = null
## P06-2A：这次普通搜索按定义 id 显式放行的包 → 加进的档位（不看道具本身的稀有度）。和 [member extra_ids] 走同一条路：
## 普通搜索每一件的抽取（含按件数下限抽的那几件），基础权重 1，同档等权。资源点、选了材料类的那一次不放行。由 [RunState] 在开了候选来源的新局设
var extra_tier: Dictionary = {}


func _init(p_node: MapNode, p_rules: SearchRules, p_items: ItemDatabase, p_rng: RandomNumberGenerator, p_depth: float = 0.0) -> void:
	node = p_node
	rules = p_rules
	items = p_items
	rng = p_rng
	depth = p_depth
	if node != null:
		searches_done = int(node.content.get("searches", 0))
	haul_box = GridInventory.new(_haul_size(), 0, false)


## buff 给的额外次数（[RunContext.extra_searches]），开会话时由 NodeEvents 设
var extra_searches: int = 0
## WEATHER-01 下雨：这一次翻到带这些标签的，头一件多得一份（空 = 没这回事）
var echo_tags: Array[StringName] = []
## NIGHT-01：翻到的头一件换成高一档的 `func(got, 这个会话)`；没接 = 没这回事
var lift: Callable = Callable()
## STAR-LINES-02 星轨：照规则抽完就比一比换掉谁、最后再添几件，都是 `func(got, 这个会话)`（[method StarRoad.open]）；没接 = 没这回事
var star_swap: Callable = Callable()
var star_more: Callable = Callable()
## 这一次留下来要轻几步的：[[道具 id, 轻百分之几]…]，实物摆进收获箱以后由 [method StarRoad.found] 认领
var star_light: Array[Array] = []
## FACTION-01（勘探员）：规则给的次数里少几次，最少留 1 次；buff 给的照加
var fewer_searches: int = 0
## WEATHER-02 水退了：再多几次（正）或少几次（负，最少留 1 次）
var water_searches: int = 0
## DISPUTE-01（[method Sides.search]）：头一次搜到东西时多给的一件（空 = 没有）；抽到的每一件换成高一档的
var gift: StringName = &""
var raise_tier := false


## 一共能搜几次：规则的上限 + buff 给的；节点内容里的 `search_max` 覆盖规则（083 序章的教程点）
func max_total() -> int:
	var base := rules.max_searches if rules != null else 0
	if node != null and not detached and node.content.has("search_max"):
		base = int(node.content["search_max"])
	if fewer_searches > 0:
		base = maxi(mini(base, 1), base - fewer_searches)
	var total := base + maxi(0, extra_searches)
	return total + water_searches if water_searches >= 0 else maxi(mini(total, 1), total + water_searches)


## 至少得搜几次才能走（节点内容 `search_min`，083）；0 = 随时可以走
func min_searches() -> int:
	return int(node.content.get("search_min", 0)) if node != null and not detached else 0


func can_leave() -> bool:
	return searches_done >= min_searches()


## 第 k 次搜的遭遇概率：节点内容 `search_curve` 覆盖规则的曲线（超出的按最后一项）
func encounter_chance_at(k: int) -> float:
	if node != null and not detached and node.content.has("search_curve"):
		var curve: Array = node.content["search_curve"]
		if curve.is_empty():
			return 0.0
		return clampf(float(curve[mini(k, curve.size() - 1)]), 0.0, 1.0)
	return rules.encounter_chance(k) if rules != null else 0.0


func can_search() -> bool:
	return active and choices.is_empty() and rules != null and searches_done < max_total()


## 搜一次。返回 {"found": [...], "encounter": {}}；不能搜时返回空字典
func search() -> Dictionary:
	if not can_search():
		return {}
	result_notice = ""
	var k := searches_done
	var met := {}
	if rng.randf() < encounter_chance_at(k) and encounter_builder.is_valid():
		var built = encounter_builder.call()
		if built is Dictionary and not (built as Dictionary).is_empty():
			met = built
	var got: Array[StringName] = []
	var normal_drew := false
	last_new.clear()
	if met.is_empty():
		var drawn := _draw_ids(k)
		got = drawn["got"]
		normal_drew = bool(drawn["drew"])
		var crng: RandomNumberGenerator = drawn["crng"]
		if normal_drew and lift.is_valid():
			lift.call(got, self)
		if normal_drew and star_swap.is_valid() and not bool(drawn.get("chosen", false)):
			star_swap.call(got, self)
		if normal_drew:
			_echo(got)
			if gift != &"":     # DISPUTE-01 药圃：一处多给一回
				got.append(gift)
				gift = &""
				node.content[Sides.GIVEN] = true
			if star_more.is_valid():
				star_more.call(got, self)
		if not detached:
			keep_tip(got)
			var hidden := Relics.take_from(node)     # RELIC-01：藏在这里的碎块，头一次搜就翻出来
			if hidden != &"" and items.get_def(hidden) != null:
				got.append(hidden)
			got.append_array(GateCallers.take_kit(node, items))     # GATE-01
		found.append_array(got)
		var before := {}
		for inst in haul_box.items():
			before[(inst as ItemInstance).uid] = true
		var packed := LootPacker.add(haul_box, got, items, _haul_size().y)
		if packed["board"] != haul_box:
			haul_box = packed["board"]
			haul_changed.emit(haul_box)
		for inst in haul_box.items():
			if not before.has((inst as ItemInstance).uid):
				last_new.append(inst)
		if crng != null:
			CrystalRoll.roll_charges_of(haul_box.items().filter(func(i: ItemInstance) -> bool: return not before.has(i.uid)), crng)
		# 478：普通随机掉落的搜索点搜完一次，出征角色可以再添几件、或者摆出几件任选其一（[member choices]）
		var owner: RunState = sample_owner.get_ref() as RunState if sample_owner != null else null
		if owner != null and owner.map != null and normal_drew and not detached and node != null and NodeEvents.effective_type(node) == &"search" and only_tags.is_empty():
			var more := RoleRun.of(owner).search_drew(owner, self, got)
			if not more.is_empty():
				found.append_array(more)
				got.append_array(more)
				var before_more := {}
				for inst in haul_box.items():
					before_more[(inst as ItemInstance).uid] = true
				var packed_more := LootPacker.add(haul_box, more, items, _haul_size().y)
				if packed_more["board"] != haul_box:
					haul_box = packed_more["board"]
					haul_changed.emit(haul_box)
				for inst in haul_box.items():
					if not before_more.has((inst as ItemInstance).uid):
						last_new.append(inst)
	searches_done += 1
	if node != null and not detached:
		node.content["searches"] = searches_done
		if keep_rng:
			keep_rng_state(node, RNG_KEY, rng)
	encounter = met
	var result := {"found": got, "encounter": met}
	if met.is_empty() and role_owner != null:
		var whose := role_owner.get_ref() as RunState
		if whose != null:
			RoleRun.of(whose).searched(whose, self, result)     # 478
	searched.emit(got, met)
	if not met.is_empty():
		_end(&"encounter")
	# 搜满了不在这里结束：屏还要把最后一次的收获亮出来给玩家拖，玩家按「离开」才算走（084）
	return result


## DISPUTE-01：每一件换成高一档的同类（资源点还是那一种）。那一档抽不到就不换；随机数另起一条，不挪主随机数
func _raise(got: Array[StringName]) -> void:
	var roll := RandomNumberGenerator.new()
	roll.seed = hash([rng.state, searches_done, "side_raise"])
	var pool := SearchSession.candidates(rules, items)
	for i in got.size():
		var d := items.get_def(got[i])
		if d == null or d.is_bag or rules.rarity_weight(d.rarity + 1, depth, node.danger if node != null else 0) <= 0.0:
			continue
		var same_kind := not only_tags.is_empty() and SearchSession.in_kind(d, only_tags)
		var ids: Array[StringName] = pool.filter(func(id: StringName) -> bool:
			var up := items.get_def(id)
			return up.rarity == d.rarity + 1 and (not same_kind or SearchSession.in_kind(up, only_tags)))
		var weights: Array[float] = []
		for id in ids:
			weights.append(SearchSession.weight_mult(items.get_def(id), produce) * items.favor_of(id))
		var k := MapRng.pick_index(weights, roll)
		if k >= 0:
			got[i] = ids[k]


## WEATHER-01 下雨：[param got] 里头一件对得上标签的再添一份。不掷随机数
func _echo(got: Array[StringName]) -> void:
	for id in got:
		var d := items.get_def(id)
		if d != null and not d.is_unique() and echo_tags.any(func(t: StringName) -> bool: return d.tags.has(t)):
			got.append(id)
			return


## 第 [param k] 次搜（没遇敌）翻到哪几件：{got, drew（是不是照规则抽的）, crng（魔晶石那一条随机数，剧本给的 = null）}。
## 只往下走会话自己的随机数，不碰节点和收获箱；真搜（[method search]）与打听（[method peek]）同一套
func _draw_ids(k: int) -> Dictionary:
	if not given.is_empty():
		return {"got": given.duplicate(), "drew": false, "crng": rng}
	var got := _scripted_finds(k)
	if not got.is_empty():
		return {"got": got, "drew": false, "crng": null}
	if not detached and kind == KIND_SEARCH:     # TECH-TREE-02：定搜挑好的那一份，不走主随机数
		got = LookTwo.take(node, items)
		if not got.is_empty():
			var look_rng := RandomNumberGenerator.new()
			look_rng.seed = hash([node.content_seed, "look_crystal"])
			return {"got": got, "drew": true, "crng": look_rng, "chosen": true}
	# P04：选了材料类的这一次（资源点）不放行，回落到普通候选时也不出（Codex 复验 1）
	var allow: Array[StringName] = extra_ids if only_tags.is_empty() else ([] as Array[StringName])
	var tier := extra_tier if only_tags.is_empty() else {}     # P06-2A：同上，资源点不放行
	got = draw_items(rules, items, depth, node.danger if node != null else 0, rng, -1, search_floor, produce, only_tags, other_share, allow, tier, sample_owner.get_ref() if sample_owner != null else null)
	if raise_tier:
		_raise(got)
	var drew := not got.is_empty()
	if bonus_items > 0 and not only_tags.is_empty():
		var extra := _bonus_draw(bonus_items)
		got.append_array(extra)
		if bonus_cb.is_valid() and not extra.is_empty():
			bonus_cb.call(extra)
	if substitute.is_valid():
		got = substitute.call(got)
	if k == 0:
		got.append_array(fixed_finds)
	if drew and not detached and node != null and kind == KIND_SEARCH and only_tags.is_empty():
		got.append_array(CharmDrops.in_search(node.content_seed, k, items))     # CHARM-01
		got.append_array(SeedDrops.in_search(node.content_seed, k, items))
		if k == 0:
			got.append_array(bag_find())
	# 246 补充二：抽来的魔晶石换品、抽次数 —— 随机数另起一条（由主随机数派生、不消耗它），剧本给的不动
	var crng := RandomNumberGenerator.new()
	crng.seed = hash([rng.state, searches_done, "crystal"])
	return {"got": CrystalRoll.reroll_ids(got, items, crng), "drew": drew, "crng": crng}


## 这个点多翻到的那只包（空 = 没有）：包池权重 × 稀有度权重。随机数跟着点走，不动会话自己的
func bag_find() -> Array[StringName]:
	var out: Array[StringName] = []
	if bag_pool == null or bag_chance <= 0.0:
		return out
	var roll := RandomNumberGenerator.new()
	roll.seed = hash("%d:search_bag" % node.content_seed)
	if roll.randf() >= bag_chance:
		return out
	var cands := bag_pool.candidates(items)
	var weights: Array[float] = []
	for e in cands:
		weights.append(e.weight * rules.rarity_weight(items.get_def(e.bag).rarity, depth, node.danger))
	var at := MapRng.pick_index(weights, roll)
	if at >= 0:
		for _i in PackRules.copies(items.get_def(cands[at].bag)):     # BAG-PACK-01：裂隙双袋一次两只
			out.append(cands[at].bag)
	return out


## STAR-LINES-02：照这个点的规则另抽 [param n] 件，随机数用 [param roll]，不动会话自己的。独一的跳过；抽不满就少给
func draw_more(n: int, roll: RandomNumberGenerator) -> Array[StringName]:
	var out: Array[StringName] = []
	for _i in n * 4:
		if out.size() >= n:
			break
		var one := draw_items(rules, items, depth, node.danger if node != null else 0, roll, -1, [], produce, only_tags, other_share, extra_ids, extra_tier, sample_owner.get_ref() if sample_owner != null else null)
		if not one.is_empty() and not _is_unique(one[0]):
			out.append(one[0])
	return CrystalRoll.reroll_ids(out, items, roll)


#region COLLECTOR-04 收买情报
## 打听到的那一件记在节点内容里：{"id": 道具, "at": 第几件, "found": 搜到了没有}
const TIP_KEY := "search_tip"


## 照现在的随机数往下算：头一次没遇敌的搜索会翻到什么。遇敌的那几次跳过（打赢了接着搜）。搜满都是遇敌 = 空。
## 会走掉这个会话的随机数，只给节点副本上的临时会话用（[method NodeEvents.peek_search]）
func peek() -> Array[StringName]:
	while can_search():
		if rng.randf() < encounter_chance_at(searches_done) and encounter_builder.is_valid():
			var met = encounter_builder.call()
			if met is Dictionary and not (met as Dictionary).is_empty():
				searches_done += 1
				continue
		var got: Array[StringName] = []
		got.assign(_draw_ids(searches_done)["got"])
		return got
	return [] as Array[StringName]


## TECH-TREE-02 定搜：照这个点的规则抽一份，不出独一的。只给节点副本上的临时会话用
func draw_look() -> Array[StringName]:
	var got: Array[StringName] = []
	for _i in 20:
		got.assign(_draw_ids(searches_done)["got"])
		if not got.any(_is_unique):
			return got
	got.assign(got.filter(func(id: StringName) -> bool: return not _is_unique(id)))
	return got


func _is_unique(id: StringName) -> bool:
	return items.get_def(id).is_unique()


## 打听过的那一件必须真的在：抽到的里没有（中途加了牌、换了随机数的走法），就放回它原来的那一位。只管头一次翻到东西的搜索
func keep_tip(got: Array[StringName]) -> void:
	var tip: Variant = node.content.get(TIP_KEY, null) if node != null else null
	if not tip is Dictionary or bool((tip as Dictionary).get("found", false)):
		return
	var id := StringName(String((tip as Dictionary).get("id", "")))
	if items == null or items.get_def(id) == null:
		return
	if not got.has(id):
		var at := int((tip as Dictionary).get("at", 0))
		if at >= 0 and at < got.size():
			got[at] = id
		else:
			got.append(id)
	(tip as Dictionary)["found"] = true
#endregion


## 大地共鸣：从这个点那一类里多抽 [param n] 件
func _bonus_draw(n: int) -> Array[StringName]:
	var out: Array[StringName] = []
	for _i in 4:
		if out.size() >= n:
			break
		for id in draw_items(rules, items, depth, node.danger if node != null else 0, rng, -1, [], produce, only_tags, 0.0):
			if out.size() < n:
				out.append(id)
	return out


## 搜满了没有（满了就不能再搜，但还没走）
func is_exhausted() -> bool:
	return rules != null and searches_done >= max_total()


## 随时可以离开（教程点要求搜够 `search_min` 次才能走：界面按 [method can_leave] 灰掉按钮，这里不拦）。
## 搜满了才走的记作 &"exhausted"，没搜满就走的记作 &"left"
func leave() -> void:
	if active:
		_end(&"exhausted" if is_exhausted() else &"left")


## 节点内容 `search_finds`（083）：第 k 次搜固定找到什么（id 列表的列表）；没写、或超出的返回空 = 照规则抽
func _scripted_finds(k: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if node == null or detached or items == null or not node.content.has("search_finds"):
		return out
	var finds: Array = node.content["search_finds"]
	if k >= finds.size() or not (finds[k] is Array):
		return out
	for raw in finds[k]:
		var id := StringName(String(raw))
		if items.get_def(id) != null:
			out.append(id)
	return out



## 收获：会话里搜到、还没拿走的都在这个容器里
func haul() -> GridInventory:
	return haul_box


func _haul_size() -> Vector2i:
	return rules.haul_board if rules != null else Vector2i(6, 4)


func _end(reason: StringName) -> void:
	active = false
	ended.emit(reason)


## 091（作者定）：遭遇打赢了接着搜 —— 会话重新开着、遭遇清掉；搜过的次数照旧累计（遭遇概率按曲线接着走）
func resume() -> void:
	active = true
	encounter = {}


## 127：是不是进阶搜索点 —— 节点内容 `search_tier`（"advanced" / "normal"）优先，否则高危区里的（danger ≥ 1）
static func is_advanced(node_: MapNode) -> bool:
	if node_ == null:
		return false
	if node_.content.has("search_tier"):
		return String(node_.content["search_tier"]) == "advanced"
	return node_.danger >= 1


## 127：这个点每次搜的逐件稀有度下限。优先级：节点内容 `search_floor` > 难度覆盖 > 阶梯表（常规用第 level 行、进阶用第 level + 1 行）
static func floor_for(node_: MapNode, p_rules: SearchRules, difficulty: DifficultyDef) -> Array[int]:
	var out: Array[int] = []
	if node_ != null and node_.content.has("search_floor"):
		for v in node_.content["search_floor"]:
			out.append(int(v))
		return out
	var adv := is_advanced(node_)
	var key := "advanced" if adv else "normal"
	if difficulty != null and difficulty.search_floors.has(key):
		for v in difficulty.search_floors[key]:
			out.append(int(v))
		return out
	if p_rules == null:
		return out
	return p_rules.floor_row((difficulty.level if difficulty != null else 0) + (1 if adv else 0))


## 221 F1：保底说明用的颜色词、数词，按当前语言取（[UiText] 里一串用「|」隔开）
static func floor_colors() -> PackedStringArray:
	return UiText.t("log.floor_colors").split("|")


static func count_words() -> PackedStringArray:
	return UiText.t("log.count_words").split("|")


## 127：给人看的保底说明：「一件绿及以上、两件任意」。空表返回 ""
static func floor_text(p_floor: Array[int]) -> String:
	if p_floor.is_empty():
		return ""
	var counts := {}
	for v in p_floor:
		counts[v] = int(counts.get(v, 0)) + 1
	var keys := counts.keys()
	keys.sort()
	keys.reverse()
	var colors := floor_colors()
	var words := count_words()
	var parts: Array[String] = []
	for k in keys:
		var n: int = counts[k]
		var word: String = words[n] if n < words.size() else str(n)
		parts.append(UiText.t("log.floor_any") % word if int(k) <= 0 else UiText.t("log.floor_min") % [word, colors[clampi(int(k), 0, colors.size() - 1)]])
	return UiText.t("log.list_sep").join(parts)


## 找几件：候选是不带排除标签、（默认）不是包的道具，先按稀有度权重抽档、再档内抽（474）；权重随深度与危险上偏。
## 127：[param p_floor] 是逐件稀有度下限 —— 件数至少是它的长度，第 i 个保底位只在稀有度 ≥ p_floor[i] 的候选里抽
## （那一档以上没有就逐级往下放宽；先夹到 rarity_cap），其余照旧全池抽；有保底时打乱顺序再返回
static func draw_items(
	p_rules: SearchRules, p_items: ItemDatabase, p_depth: float, danger: int, p_rng: RandomNumberGenerator,
	rarity_cap: int = -1, p_floor: Array[int] = [], p_produce: Dictionary = {},
	p_only: Array = [], p_other_share: float = 0.0, p_extra: Array[StringName] = [], p_tier: Dictionary = {}, owner: RunState = null
) -> Array[StringName]:
	var out: Array[StringName] = []
	if p_rules == null or p_items == null:
		return out
	var cands := candidates(p_rules, p_items, rarity_cap, p_extra, p_tier)
	if cands.is_empty():
		return out
	var weights := item_weights(cands, p_rules, p_items, p_depth, danger, p_produce, p_extra, p_tier)
	# 267 C：材料节点的那一类（过滤后空了就当普通点，别让节点空手）
	var kind_c: Array[StringName] = []
	if not p_only.is_empty():
		for j in cands.size():
			if in_kind(p_items.get_def(cands[j]), p_only):
				kind_c.append(cands[j])
	var kind_w := item_weights(kind_c, p_rules, p_items, p_depth, danger, p_produce)
	if owner != null:
		RoleRun.of(owner).tilt_search(owner, cands, weights, p_only.is_empty())
		RoleRun.of(owner).tilt_search(owner, kind_c, kind_w, false)
	var n := p_rng.randi_range(p_rules.items_per_search.x, p_rules.items_per_search.y)
	if not p_floor.is_empty():
		n = maxi(n, p_floor.size())
		for f in p_floor:
			var at := f if rarity_cap < 0 else mini(f, rarity_cap)
			if _from_kind(kind_c, p_other_share, p_rng):
				out.append(_draw_at_least(kind_c, kind_w, p_items, at, p_rng))
			else:
				out.append(_draw_at_least(cands, weights, p_items, at, p_rng, p_tier))
		n -= p_floor.size()
	for i in maxi(0, n):
		if _from_kind(kind_c, p_other_share, p_rng):
			out.append(_pick(kind_c, kind_w, p_rng))
		else:
			out.append(_pick(cands, weights, p_rng))
	if not p_floor.is_empty():
		out.assign(MapRng.shuffled(out, p_rng))     # 别让玩家从揭示顺序猜哪件是保底
	return out


## 每件的抽取权重（474，作者 12-12 定：先抽档、再档内抽）：那一档的权重（[method SearchRules.rarity_weight]，含深度与危险上偏）
## 按档内产物加权摊开，档内合计 = 那一档的权重。于是一次单步加权抽取就等于「先抽档、再在档内按产物加权抽件」，
## 保底抽（只看高于下限的那几档）、材料节点那一类也照样成立
## [param p_flat]：这些 id 不吃产物表，基础权重 1（P04 额外放行的包，同档等权）
## [param p_tier]：P06-2A 显式放行的包 → 算进哪一档（不吃产物表，基础权重 1）
static func item_weights(ids: Array[StringName], p_rules: SearchRules, p_items: ItemDatabase, p_depth: float, danger: int, p_produce: Dictionary, p_flat: Array[StringName] = [], p_tier: Dictionary = {}) -> Array[float]:
	var out: Array[float] = []
	var tier_sum := {}
	for id in ids:
		var d := p_items.get_def(id)
		var m := 1.0 if p_flat.has(id) or p_tier.has(id) else weight_mult(d, p_produce) * p_items.favor_of(id)
		out.append(m)
		var t := int(p_tier.get(id, d.rarity))
		tier_sum[t] = float(tier_sum.get(t, 0.0)) + m
	for j in ids.size():
		var r := int(p_tier.get(ids[j], p_items.get_def(ids[j]).rarity))
		var sum := float(tier_sum[r])
		out[j] = p_rules.rarity_weight(r, p_depth, danger) * out[j] / sum if sum > 0.0 else 0.0
	return out


## 按权重抽一件；总权重 ≤ 0 就等概率抽一件
static func _pick(cands: Array[StringName], weights: Array[float], p_rng: RandomNumberGenerator) -> StringName:
	var k := MapRng.pick_index(weights, p_rng)
	return cands[k if k >= 0 else p_rng.randi_range(0, cands.size() - 1)]


## 267：这一件从材料节点那一类里抽，还是从普通池（[param share] 的机会）。不是材料节点不掷，随机数照旧
static func _from_kind(kind_c: Array[StringName], share: float, p_rng: RandomNumberGenerator) -> bool:
	if kind_c.is_empty():
		return false
	return share <= 0.0 or p_rng.randf() >= share


## 267：材料类 —— 材料节点只出这些（武器防具带了「工艺」也不算）
const MATERIAL_CLASS: Array[StringName] = [&"material", &"component", &"crystal", &"reagent", &"bullion"]     # 436：零件不算素材了，材料点照样出


static func is_material(d: ItemDef) -> bool:
	return d.has_any_tag(MATERIAL_CLASS)


## 267 C：带 [param only] 里任一标签、又是材料类
static func in_kind(d: ItemDef, only: Array) -> bool:
	if d == null or not is_material(d):
		return false
	for t in only:
		if d.has_tag(StringName(t)):
			return true
	return false


## 267：权重多乘几 —— 产物表命中的取最大（不连乘）；没命中 = 1
static func weight_mult(d: ItemDef, p_produce: Dictionary) -> float:
	var m := _best_hit(d, p_produce)
	if d.tags.has(Canteen.TAG):
		m *= Canteen.SEARCH_WEIGHT     # 355：食材进普通搜索，权重低
	return m


static func _best_hit(d: ItemDef, table: Dictionary) -> float:
	var best := -1.0
	for t in table:
		if d.has_tag(StringName(t)):
			best = maxf(best, float(table[t]))
	return best if best >= 0.0 else 1.0


## 127：在稀有度 ≥ [param at_least] 的候选里按原权重抽一件；那一档以上一件都没有就逐级往下放宽
## [param p_tier]（P06-2A）：显式放行的包按它给的档位比下限（和 [method item_weights] 同一个档）
static func _draw_at_least(cands: Array[StringName], weights: Array[float], p_items: ItemDatabase, at_least: int, p_rng: RandomNumberGenerator, p_tier: Dictionary = {}) -> StringName:
	for floor_r in range(maxi(0, at_least), -1, -1):
		var above: Array[StringName] = []
		var above_w: Array[float] = []
		for j in cands.size():
			if int(p_tier.get(cands[j], p_items.get_def(cands[j]).rarity)) >= floor_r:
				above.append(cands[j])
				above_w.append(weights[j])
		if not above.is_empty():
			return _pick(above, above_w, p_rng)
	return cands[p_rng.randi_range(0, cands.size() - 1)]


## 能搜出来的道具，id 升序。[param p_extra] 里的包即使规则不出包也放行（P04），其余条件照旧。
## [param p_tier]（P06-2A）：按定义 id 显式放行（不进随机来源的也放），档位按它给的算
static func candidates(p_rules: SearchRules, p_items: ItemDatabase, rarity_cap: int = -1, p_extra: Array[StringName] = [], p_tier: Dictionary = {}) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in p_items.ids():
		var d := p_items.get_def(id)
		if d == null or (d.is_bag and not p_rules.include_bags and not p_extra.has(id)) or d.is_bullion():     # 244：金银只有商店出
			continue
		if rarity_cap >= 0 and d.rarity > rarity_cap:
			continue
		if not d.has_any_tag(p_rules.exclude_tags):
			out.append(id)
	for id in p_tier:
		var sid := StringName(id)
		var td := p_items.get_def(sid)
		# QA-Bag-Save：只放行非独有的包（和 P06BagAccess.search_tiers 同一条），别的定义不借这条路进普通池
		if not out.has(sid) and td != null and td.is_bag and not td.is_unique() and (rarity_cap < 0 or int(p_tier[id]) <= rarity_cap):
			out.append(sid)
	Ids.sort(out)
	return out


## 从 [member choices] 里拿走一件；角色不认账（机会已经用掉）返回 false
func take_choice(id: StringName) -> bool:
	if not active or not choices.has(id) or sample_owner == null:
		return false
	var owner := sample_owner.get_ref() as RunState
	if owner == null or not RoleRun.of(owner).search_choice_taken(owner, id):
		return false
	choices.clear()
	var extra: Array[StringName] = [id]
	var packed := LootPacker.add(haul_box, extra, items, _haul_size().y)
	found.append(id)
	if packed.board != haul_box:
		haul_box = packed.board
		haul_changed.emit(haul_box)
	return true
