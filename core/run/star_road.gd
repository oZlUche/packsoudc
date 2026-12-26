## 走图时读的四条五枚星轨（STAR-LINES-02，docs/plans/2026-12-24-star-lines-2.md）：压舱管背得重时的走路和打仗，留白、淘金、拣货管普通搜索。
##
## - 走这一步、搜这一下的那一刻才读线，读的是当时的摆法；占星师自己的星轨仪和借来的经尺都算，同名的第二条当首元素多一枚，不另给次数
## - 每张图用过几次记在 [code]map.layout_meta[/code]，跟着这张图存；一个搜索点每条只管一次，记在节点内容里
## - 另抽的东西走自己的随机数（由这个点的种子定），没摆成时一个随机数都不多用；没胜出的候选不给玩家看
## - 真的用上了才算一次、才记名：免费步、不超重、抽不到东西都不算
class_name StarRoad
extends RefCounted

const Numbers := preload("res://core/inventory/star_numbers.gd")
const BALLAST := "ABDCA"
const ROOM := "ACDBA"
const GOLD := "BACDB"
const PICK := "BDCAB"
## layout_meta：线 → 这张图用过几次；[[uid, 轻百分之几, 还有几步]…]。节点内容：用过的线
const USED := "star_road"
const LIGHT := "star_light"
const DONE := "star_road"
## 预览连着算几步时带的账：每步加 [constant STEP]，用掉一次压舱加 1
const STEP := 1000
const LUCK := 25
## 量东西的脚本用：不看摆法，就当读到了这几条（线 → 多出来的几枚）。空 = 照常读
static var forced: Dictionary = {}


#region 读线
## 现在走图读得到哪几条：线 → 多出来的几枚。[param commit] = 真的用上了，记名、算换名冷却
static func active(run: RunState, commit: bool = false) -> Dictionary:
	if not forced.is_empty():
		return forced.duplicate(true)
	var out := {}
	if run == null or run.board == null or run.star_core == null:
		return out
	var hits := StarGods.own_hits(run, commit)
	if run.star_core.ready_for(run):
		hits.append_array(run.star_core.hits(run, commit))
	for hit: Dictionary in hits:
		var id := String(hit.get("id", ""))
		if not Numbers.ROAD.has(id):
			continue
		if out.has(id):
			out[id][id[0]] = int(out[id].get(id[0], 0)) + 1
		else:
			out[id] = (hit["extra"] as Dictionary).duplicate()
	return out


## 这张图上还能用几次
static func left(run: RunState, id: String, extra: Dictionary, what: String = "uses") -> int:
	return maxi(0, int(Numbers.more(id, extra)[what]) - int((run.map.layout_meta.get(USED, {}) as Dictionary).get(_key(id, what), 0)))


## 压舱走路、打仗各记各的
static func _key(id: String, what: String) -> String:
	return id if what == "uses" else id + ":" + what


static func _spend(run: RunState, id: String, what: String = "uses") -> void:
	var used: Dictionary = run.map.layout_meta.get(USED, {})
	used[_key(id, what)] = int(used.get(_key(id, what), 0)) + 1
	run.map.layout_meta[USED] = used
	active(run, true)
#endregion


#region 压舱
## 这一场负重算第几档（[param level] = 照重量算的那一档，布鲁图斯这些减重已经算过了）
static func fight_level(run: RunState, level: int) -> int:
	if level <= 0:
		return level
	var lines := active(run)
	if not lines.has(BALLAST) or left(run, BALLAST, lines[BALLAST], "fights") <= 0:
		return level
	return maxi(0, level - Numbers.main(BALLAST, lines[BALLAST]))


## 真开打了：低了一档，减得也真的少了，才算用掉一场
static func fought(run: RunState) -> void:
	var level := int(run.on_fight_board(run.encumbrance_level))
	var got := int(run.on_fight_board(run.battle_load_level))
	if got < level and _cost_of(run, got) != _cost_of(run, level):
		_spend(run, BALLAST, "fights")


static func _cost_of(run: RunState, level: int) -> Array:
	var row := run.encumbrance.row(level)
	return row.mods.map(func(m: StatModifier) -> Array: return [m.stat, m.amount]) if row != null else []


## 多一枚地：负重上限多百分之几
static func capacity(run: RunState) -> int:
	var lines := active(run)
	return int(Numbers.more(BALLAST, lines[BALLAST])["room"]) if lines.has(BALLAST) else 0


## 这一步照走路倍数 [param mult] 走，星轨帮多少：{mult 帮过以后的倍数, used 用不用掉一次压舱, stars 接着往下算的账}。
## [param stars] = 预览里前几步的账（见 [constant STEP]）
static func step(run: RunState, intent: MoveIntent, mult: int, stars: int) -> Dictionary:
	var on_foot := intent.kind == MoveIntent.STEP
	var out := {"mult": mult, "used": false, "stars": stars + (STEP if on_foot else 0)}
	if mult <= 1 or not on_foot or run.encumbrance == null:
		return out
	var walked := floori(stars / float(STEP))
	var cuts := {}
	for row: Array in run.map.layout_meta.get(LIGHT, []):
		if int(row[2]) > walked:
			cuts[int(row[0])] = maxi(int(row[1]), int(cuts.get(int(row[0]), 0)))
	var light := _relief(run, cuts)
	if light > 0:
		out["mult"] = run.encumbrance.travel_mult_of(run.encumbrance.level_of(maxi(0, run.step_weight(intent) - light), run.carry_capacity()))
	if int(out["mult"]) <= 1:
		return out
	var lines := active(run)
	if lines.has(BALLAST) and left(run, BALLAST, lines[BALLAST]) > stars % STEP:
		out.merge({"mult": 1, "used": true, "stars": int(out["stars"]) + 1}, true)
	return out


## 前几步的账里往后还有用的那部分：轻着的几件都恢复了，再多走几步也一样
static func fold(map: MapGraph, stars: int) -> int:
	var most := 0
	for row: Array in map.layout_meta.get(LIGHT, []):
		most = maxi(most, int(row[2]))
	return mini(floori(stars / float(STEP)), most) * STEP + stars % STEP


## [param cuts] = uid → 轻百分之几。运输架这些已经减过的不再减一遍，只补差的那一截
static func _relief(run: RunState, cuts: Dictionary) -> int:
	if cuts.is_empty():
		return 0
	var had := HaulRelief.cuts(run.board)
	var frame: Dictionary = run.haul_frame()["cuts"]
	var sum := 0
	for uid: int in cuts:
		var it := run.board.get_item(uid)
		if it != null:
			sum += maxi(0, floori(ItemWeight.of_in(it, run.board) * int(cuts[uid]) / 100.0) - int((had.get(uid, {}) as Dictionary).get("cut", 0)) - int(frame.get(uid, 0)))
	return sum


## 真走了一步：用掉的记上，轻着的那几件少一步
static func stepped(run: RunState, intent: MoveIntent, used: bool) -> void:
	if used:
		_spend(run, BALLAST)
	if intent.kind != MoveIntent.STEP or not run.map.layout_meta.has(LIGHT):
		return
	var rows: Array = []
	for row: Array in run.map.layout_meta[LIGHT]:
		if int(row[2]) > 1:
			rows.append([int(row[0]), int(row[1]), int(row[2]) - 1])
	if rows.is_empty():
		run.map.layout_meta.erase(LIGHT)
	else:
		run.map.layout_meta[LIGHT] = rows
#endregion


#region 搜索
## 普通搜索点：资源点、宝箱、写死了东西的点都不算
static func plain(node: MapNode) -> bool:
	return node != null and NodeEvents.effective_type(node) == &"search" and not ResourceNodes.is_resource(node) and not ChestPlacer.is_elite(node) \
		and not node.content.has("search_finds")


## 这条线在这个点上还能用：次数没完，这个点没用过，留白还要背得够轻
static func _ready(run: RunState, id: String, extra: Dictionary, node: MapNode) -> bool:
	if left(run, id, extra) <= 0 or (node.content.get(DONE, []) as Array).has(id):
		return false
	return id != ROOM or run.carry_capacity() > 0 and run.carry_weight() * 100 <= run.carry_capacity() * (100 - Numbers.main(ROOM, extra))


## 留白多出来的风：在这个点搜索少花几点
static func sooner(run: RunState, node: MapNode) -> int:
	if not plain(node):
		return 0
	var lines := active(run)
	return int(Numbers.more(ROOM, lines[ROOM])["sooner"]) if lines.has(ROOM) and _ready(run, ROOM, lines[ROOM], node) else 0


## 开了一个搜索会话：接上两个时机
static func open(run: RunState, session: SearchSession) -> void:
	if session.kind != SearchSession.KIND_SEARCH or session.detached or not plain(session.node):
		return
	session.star_swap = func(got: Array[StringName], from: SearchSession) -> void: _swap(run, from, got)
	session.star_more = func(got: Array[StringName], from: SearchSession) -> void: _add(run, from, got)


static func _roll(s: SearchSession, id: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([s.node.content_seed, s.searches_done, "star_road", id])
	return rng


static func _done(run: RunState, node: MapNode, id: String) -> void:
	var done: Array = node.content.get(DONE, [])
	done.append(id)
	node.content[DONE] = done
	_spend(run, id)


## 淘金、拣货：头一件（多出来的风再往后比几件）和同池另抽的比，留一件
static func _swap(run: RunState, s: SearchSession, got: Array[StringName]) -> void:
	s.star_light.clear()
	if not s.only_tags.is_empty():
		return
	var lines := active(run)
	for id: String in [GOLD, PICK]:
		if not lines.has(id) or not _ready(run, id, lines[id], s.node):
			continue
		var more := Numbers.more(id, lines[id])
		var roll := _roll(s, id)
		var first := &""
		var slots := 0
		for i in got.size():
			if slots >= int(more["slots"]):
				break
			if not _fair(run, s, got[i]):
				continue
			var others := s.draw_more(Numbers.main(id, lines[id]), roll)
			if others.is_empty():
				continue
			slots += 1
			for other in others:
				if better(run, id, other, got[i]) and _keeps_floor(s, got, i, other):
					got[i] = other
			if first == &"":
				first = got[i]
		if slots == 0:
			continue
		_done(run, s.node, id)
		if int(more["light"]) > 0 and (id == GOLD or HaulRelief.is_cargo(ItemInstance.create_preview(run.items.get_def(first), 0, 1))):
			s.star_light.append([first, int(more["light"])])
		_say(run, UiText.t("star.kept") % [StarLines.name_of(id), Names.of(run.items.get_def(first))])


## 这一件能拿去比：独一的、打听好了的那件不动
static func _fair(run: RunState, s: SearchSession, id: StringName) -> bool:
	var asked: Variant = s.node.content.get(SearchSession.TIP_KEY, null)
	if asked is Dictionary and not bool((asked as Dictionary).get("found", false)) and StringName(String((asked as Dictionary).get("id", ""))) == id:
		return false
	var d := run.items.get_def(id)
	return d != null and not d.is_unique()


## [param a] 是不是比 [param b] 更该留：淘金看稀有度，拣货看一份重量卖多少钱。一样时留原来的
static func better(run: RunState, id: String, a: StringName, b: StringName) -> bool:
	var da := run.items.get_def(a)
	var db := run.items.get_def(b)
	if id == GOLD:
		return da.rarity > db.rarity
	return ShopSession.sell_price_for(da, null, run.economy) * maxi(1, ItemWeight.of(db)) > ShopSession.sell_price_for(db, null, run.economy) * maxi(1, ItemWeight.of(da))


## 这个点保底的几件换掉以后还得够
static func _keeps_floor(s: SearchSession, got: Array[StringName], at: int, other: StringName) -> bool:
	if s.items.get_def(other).rarity >= s.items.get_def(got[at]).rarity:
		return true
	var after := got.duplicate()
	after[at] = other
	var have := after.map(func(id: StringName) -> int: return s.items.get_def(id).rarity)
	var need := s.search_floor.duplicate()
	have.sort()
	need.sort()
	for i in need.size():
		if have.size() <= i or int(have[have.size() - 1 - i]) < need[need.size() - 1 - i]:
			return false
	return true


## 留白：背得够轻时多翻一件
static func _add(run: RunState, s: SearchSession, got: Array[StringName]) -> void:
	if not s.only_tags.is_empty():
		return
	var lines := active(run)
	if not lines.has(ROOM) or not _ready(run, ROOM, lines[ROOM], s.node):
		return
	var roll := _roll(s, ROOM)
	var n := 1
	for i in int(Numbers.more(ROOM, lines[ROOM])["lucky"]):
		n += int(roll.randi_range(1, 100) <= LUCK)
	var out := s.draw_more(n, roll)
	if out.is_empty():
		return
	got.append_array(out)
	_done(run, s.node, ROOM)
	_say(run, UiText.t("star.extra") % [StarLines.name_of(ROOM), UiText.t("log.list_sep").join(out.map(func(id: StringName) -> String: return Names.of(run.items.get_def(id))))])


## 翻出来的东西有了实物：留下的那件记上轻几步
static func found(run: RunState, s: SearchSession) -> void:
	for row: Array in s.star_light:
		for it: ItemInstance in s.last_new:
			if it.def.id == row[0]:
				var rows: Array = run.map.layout_meta.get(LIGHT, [])
				rows.append([it.uid, int(row[1]), Numbers.LIGHT_STEPS])
				run.map.layout_meta[LIGHT] = rows
				break
	s.star_light.clear()


static func _say(run: RunState, text: String) -> void:
	var altar := AltarModule.of(run)
	if altar != null:
		altar.noted.emit(text)
#endregion


#region 给玩家看的
## 哪条星轨都写得出
static func describe(id: String, extra: Dictionary = {}) -> String:
	if not Numbers.ROAD.has(id):
		return StarLines.describe(id, extra)
	var n := Numbers.main(id, extra)
	var more := Numbers.more(id, extra)
	var out := ""
	match id:
		BALLAST:
			out = UiText.t("star.do_ABDCA") % [more["fights"], n, more["uses"]]
		ROOM:
			out = UiText.t("star.do_ACDBA") % [more["uses"], n]
		_:
			out = UiText.t("star.do_" + id) % [more["uses"], more["slots"], n]
	for key: String in ["room", "lucky", "sooner", "light"]:
		if int(more.get(key, 0)) > 0:
			out += UiText.t("star.more_road_" + key) % ([more[key], LUCK] if key == "lucky" else [more[key], Numbers.LIGHT_STEPS] if key == "light" else [more[key]])
	return out


## 背包里开关的说明：照现在多出来的几枚算，再写这张图还剩几次；不是走图的线 = 平常那句
static func tip(run: RunState, id: String) -> String:
	if not Numbers.ROAD.has(id):
		return StarLines.describe(id)
	var lines := active(run)
	var extra: Dictionary = lines.get(id, {})
	if id == BALLAST:
		return describe(id, extra) + UiText.t("star.ballast_left") % [left(run, id, extra, "fights"), left(run, id, extra)]
	return describe(id, extra) + UiText.t("star.road_left") % left(run, id, extra)
#endregion
