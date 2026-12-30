## EVENT-EVEN-01：每则事件的每个选项值多少金币，哪些怎么看都不该选、哪些闭着眼就选、哪些不如翻一次搜索点：
##   godot --headless --path . --script res://tools/sim/event_options.gd -- [--out=res://docs/….md] [--event=event_id]
## 后果直接读事件数据、按奖励池和搜索规则抽样，浅中深三处取平均。新事件不用登记；新的后果类型在 [method _price] 加一种，
## 效果和老图上的事在 [constant SAID] 加一行，没认出来的会列在最后（「没折算」），不会悄悄当成 0。
extends SceneTree

const Support := preload("res://tests/support.gd")

## 折算表：都折成金币。怎么来的见 docs/reports/testing/2026-12-24-event-even-01.md
const RATES := {"item": 0.75, "vitality": 30.0, "action": 15.0, "weight": 1.0, "rep": 12.0, "lost_fight": 0.15, "xp": 1.0}
## 折算表是估的，结论要在这几套下都成立才算数：[体力, 行动钟]
const TRIES: Array = [[30.0, 15.0], [20.0, 10.0], [45.0, 22.0]]
const DEPTHS: Array[float] = [0.1, 0.5, 0.9]
var samples := 300
## 走到事件点时大约搜过这么多次：身上有没有某样东西按这个量
const SEARCHED := 8
var bags := 120
const LOW := 0.7
const HIGH := 1.5

## 没有数的好处和坏处，估一个：金币 + 种类（种类用来看「是不是另一种好处」）
const SAID := {
	"buff:late_book": [-15, "fight"], "buff:loose_screw": [-10, "fight"], "buff:borrowed_socks": [15, "safe"], "buff:crossed_name": [20, "safe"],
	"buff:mended_gate": [35, "bag"], "buff:mirror_nod": [25, "fight"], "buff:marked": [5, "later"], "buff:ridge_shrine_ward": [25, "safe"], "buff:ridge_shrine_spark": [25, "fight"],
	"fell:foe": [15, "fight"], "fell:plain": [20, "fight"], "fell:clock": [15, "time"], "fell:card": [20, "level"], "fell:": [0, ""],
	"old:clock": [45, "time"], "old:show_deepest": [15, "sight"], "old:down": [15, "way"], "old:chill": [-20, "fight"], "old:bridge": [20, "way"],
	"old:trim": [15, "bag"], "old:glade": [25, "way"], "old:sprout": [-10, "bag"], "old:warm": [10, "later"], "old:read": [0, "later"], "old:write": [5, "later"],
	"teleport:RANDOM": [25, "way"], "teleport:FARTHEST": [50, "way"], "node": [0, "fight"],
	"buff:easy_day": [20, "fight"], "buff:eighth_step": [25, "fight"], "buff:counted_steps": [45, "time"], "buff:high_lamp": [15, "sight"],     # NIGHT-EVENT-01
	"sky:look": [10, "sight"], "sky:stars": [30, "sight"], "sky:thin": [20, "sight"], "sky:xp": [25, "level"], "sky:clock": [15, "time"],
}
## 不量的，各一句为什么
const SKIPPED := {
	"tut": "教学，不动", "briefing": "开场白", "search": "搜索点自己的流程", "extract_default": "撤离点", "rest_default": "休息点", "hunters_den": "委托", "lantern_street": "入口", "moving_door": "入口",
	"well_mouth": "入口", "pantheon_envoy": "委托", "event_ambush": "搜索和路上的遭遇", "event_jimie": "祭坛的试炼", "event_letter": "连环的信，五段算一份", "event_umbrella": "借来的伞，几段算一份", "event_page": "日志，收集用", "event_pages": "日志，收集用",
	"event_mend": "修了跨趟都有，不是一次的买卖", "event_hands": "自己动手摆，另有一套给法", "event_night_market": "夜市，是商店", "event_night_sleeping": "打烊的店，是商店", "event_night_price": "打烊的店，是商店",
	"event_astro_hill": "角色专属，星盘的强弱用 star_plates.gd 量", "event_brutus_heavy": "角色专属，三件重武器任选", "event_marcus_roll": "角色专属，三面盾任选",
	"event_rain": "自己动手摆桶，另有一套给法", "event_later": "撤离时才知道结果", "event_side": "两边帮谁一样多", "event_refugee_weaver_slice": "试玩切片",
}
## 故意的赌运气：平均和最差都写，不按平均压
const GAMBLES: Array[StringName] = [&"event_clock_windup", &"event_ford_line", &"event_mine_lunch", &"event_ruin_armor", &"event_wood_ring", &"event_ford_mark"]

var c: Support.Content = null
var search: SearchRules = null
var pools: Dictionary = {}
var events: Dictionary = {}
var homes: Dictionary = {}
var fight := 0.0
var unknown := {}
var rates := {}
var _held: Array = []
var _drawn := {}
## 按奖励定价付钱的选项，这一份奖励有几件（价钱是几件合起来的）
var _priced := 1
## 正在往下数的接续事件
var _open: Array[StringName] = []


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	var out := ""
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		elif a.begins_with("--event="):
			only = a.trim_prefix("--event=")
	setup()
	var rows := survey(only)
	var text := table(rows)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	else:
		print(text)
	quit()


func setup() -> void:
	c = Support.load_content("free_mode", PackedStringArray(["events"]))
	search = (load(ContentPaths.asset_file("node_rules", "standard")) as NodeRules).search
	pools = RewardPool.load_all()
	events = c.events
	for ch: ChapterDef in GameFlow.load_chapters():
		for id: Variant in (ch.chapter_events.get("event", {}) as Dictionary):
			homes[String(id)] = homes.get(String(id), []) + [Names.of(ch)]
	for map: Variant in OldMapEvents.BY_MAP:
		homes[String(OldMapEvents.BY_MAP[map])] = [Names.of(load(ContentPaths.asset_file("chapters", String(map))))]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in bags:
		var bag: Array[StringName] = []
		for k in SEARCHED:
			bag.append_array(SearchSession.draw_items(search, c.items, 0.4, 1, rng))
		_held.append(bag)


#region 量
## 每则事件 {id, title, maps, rows: [{label, need, often, net: [三套], worst, gains, pays, icons, role, gamble, verdict}]}
func survey(only: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = events.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	for id: Variant in ids:
		var def: EventDef = events[id]
		if (only != "" and String(id) != only) or def.options.size() < 2 or skipped(String(id)) != "":
			continue
		var row := {"id": String(id), "title": def.title, "maps": homes.get(String(id), []), "rows": []}
		for o in def.options:
			row["rows"].append(_option(StringName(id), o))
		_judge(row)
		out.append(row)
	return out


static func skipped(id: String) -> String:
	for head: String in SKIPPED:
		if id.begins_with(head):
			return SKIPPED[head]
	return ""


func _option(id: StringName, o: EventOption) -> Dictionary:
	var row := {"label": _short(o.label), "need": [], "often": 1.0, "net": [], "worst": 0.0, "gains": {}, "pays": {}, "role": false, "gamble": false, "chain": o.outcomes.any(func(x: EventOutcome) -> bool: return x is MarkNextEvent), "icons": EventCostIcons.kinds_of(o), "verdict": ""}
	for q in o.requires:
		var often := _often(q)
		row["often"] *= often
		row["role"] = row["role"] or q is CharacterIs
		if often < 0.9:
			row["need"].append("体力没满" if q is VitalityNotFull else q.describe())
	for t: Array in TRIES:
		rates = RATES.duplicate()
		rates["vitality"] = t[0]
		rates["action"] = t[1]
		fight = _fight()
		var side := {"gains": {}, "pays": {}}
		var got := _sum(o, side)
		row["net"].append(got[0])
		if row["net"].size() == 1:     # 得、付、最差都按第一套写
			row["worst"] = got[1]
			row.merge(side, true)
	row["gamble"] = GAMBLES.has(id) and o.outcomes.any(func(x: EventOutcome) -> bool: return x is NextEventRandom)
	return row


## 选项的头一截；里面写的道具换成名字
func _short(label: String) -> String:
	var out := label.get_slice("（", 0)
	for id: StringName in c.items.ids():
		out = out.replace("{item:%s}" % id, Names.of(c.items.get_def(id)))
	return out.replace("{reward_name}", "那一件").replace("{reward_names}", "那几件").replace("{lose_name}", "一件").replace(" ×{lose_item_count}", "").replace(" ×{has_item_count}", "").replace("{change_money_amount|abs} ", "")


## 一个选项的 [平均, 最差]
func _sum(o: EventOption, row: Dictionary) -> Array:
	var mean := 0.0
	var worst := 0.0
	_priced = 1
	for x in o.outcomes:
		if x is GivePoolItem:
			_priced = (x as GivePoolItem).count
	for x in o.outcomes:
		var v := _price(x, row)
		mean += v[0]
		worst += v[1]
	return [mean, worst]


func _add(row: Dictionary, kind: String, v: float) -> void:
	if kind != "" and not is_zero_approx(v):
		var side: Dictionary = row["gains" if v > 0.0 else "pays"]
		side[kind] = float(side.get(kind, 0.0)) + v


func _one(row: Dictionary, kind: String, v: float) -> Array:
	_add(row, kind, v)
	return [v, v]


func _price(x: EventOutcome, row: Dictionary) -> Array:
	if x is Say or x is SetFlag or x is RevisitLater or x is Proceed or x is RemoveMapBuff:
		return [0.0, 0.0]
	if x is ChangeMoney:
		var m := x as ChangeMoney
		return _one(row, "coin", -_pool(&"medicine", _priced, true) * m.reward_price_mult if m.reward_key != &"" else float(m.amount))
	if x is WinMoney:
		_add(row, "coin", (x as WinMoney).amount * (x as WinMoney).chance)
		return [(x as WinMoney).amount * (x as WinMoney).chance, 0.0]
	if x is SpendVitality:
		return _one(row, "vitality", -rates["vitality"] * (x as SpendVitality).amount)
	if x is RestoreVitality:
		return _one(row, "vitality", rates["vitality"] * (x as RestoreVitality).amount)
	if x is PassTime:
		return _one(row, "time", -rates["action"] * (x as PassTime).actions)
	if x is GiveItem:
		return _one(row, "item", _worth(c.items.get_def((x as GiveItem).item)) * (x as GiveItem).count)
	if x is GivePickItem:
		return _one(row, "item", _tagged((x as GivePickItem).tags, (x as GivePickItem).rarity))
	if x is GivePoolItem:
		return _one(row, "item", _pool((x as GivePoolItem).pool, (x as GivePoolItem).count))
	if x is GiveRandomItem:
		return _one(row, "item", _random(x as GiveRandomItem))
	if x is LoseItem:
		return _one(row, "item", -_lost(x as LoseItem))
	if x is GainXp:
		return _one(row, "level", (x as GainXp).amount * rates["xp"])
	if x is ChangeReputation:
		return _one(row, "rep", (x as ChangeReputation).amount * rates["rep"])
	if x is GrantMapBuff:
		return _said(row, "buff:%s" % (x as GrantMapBuff).buff)
	if x is SkyTurn:
		return _said(row, "sky:%s" % (x as SkyTurn).what)
	if x is FellPick:
		return _said(row, "fell:%s" % (x as FellPick).pick)
	if x is OldMapTurn:
		return _said(row, "old:%s" % (x as OldMapTurn).what)
	if x is Teleport:
		var way := _said(row, "teleport:%s" % Teleport.Target.keys()[(x as Teleport).target])
		var cost := _one(row, "time", -rates["action"] * (x as Teleport).action_cost)
		return [way[0] + cost[0], way[1] + cost[1]]
	if x is ChangeNodeType:
		return _said(row, "node")
	if x is StartBattle:
		var v: float = fight + (_floor_item((x as StartBattle).prize_rarity) * (1.0 - rates["lost_fight"]) if (x as StartBattle).prize_rarity >= 0 else 0.0)
		_add(row, "fight", v)
		return [v, -rates["vitality"]]
	if x is NextEvent:
		return _best(events.get((x as NextEvent).event), row)
	if x is MarkNextEvent:
		return _best(events.get((x as MarkNextEvent).event), row)
	if x is NextEventRandom:
		var all := 0.0
		var mean := 0.0
		var worst := INF
		for id: Variant in (x as NextEventRandom).events:
			var share := float((x as NextEventRandom).events[id])
			var v: Array = _best(events.get(StringName(id)), row)
			all += share
			mean += share * v[0]
			worst = minf(worst, v[1])
		return [mean / all, worst]
	unknown[(x.get_script() as Script).get_global_name()] = true
	return [0.0, 0.0]


func _said(row: Dictionary, key: String) -> Array:
	if not SAID.has(key):
		unknown[key] = true
		return [0.0, 0.0]
	return _one(row, SAID[key][1], float(SAID[key][0]))


## 接着的那一则：按里面最好的选
func _best(def: EventDef, row: Dictionary) -> Array:
	if def == null or _open.has(def.id):     # 「再想想」绕回来的，不再往下数
		return [0.0, 0.0]
	_open.append(def.id)
	var top: Array = [-INF, -INF]
	var kept := {}
	for o in def.options:
		if o.requires.any(func(q: EventCondition) -> bool: return _often(q) < 0.9):
			continue
		var side := {"gains": {}, "pays": {}}
		var v := _sum(o, side)
		if v[0] > top[0]:
			top = v
			kept = side
	_open.pop_back()
	if kept.is_empty():
		return [0.0, 0.0]
	for s: String in ["gains", "pays"]:
		for k: String in kept[s]:
			_add(row, k, kept[s][k])
	return top
#endregion


#region 价
## 一件道具到手值多少：定价打折，减去背着的重量
func _worth(def: ItemDef) -> float:
	return maxf(0.0, ItemValue.of(def) * RATES["item"] - ItemWeight.of(def) * RATES["weight"]) if def != null else 0.0


func _pool(id: StringName, n: int, listed: bool = false) -> float:
	var sum := 0.0
	for d in DEPTHS:
		var odds: Dictionary = (pools[id] as RewardPool).probabilities(c.items, &"free_mode", d, 0)
		for item: Variant in odds:
			var def: ItemDef = c.items.get_def(StringName(item))
			sum += float(odds[item]) * (float(ItemValue.of(def)) if listed else _worth(def))
	return sum / DEPTHS.size() * n


func _random(x: GiveRandomItem) -> float:
	var key := "%d %d %d" % [x.rarity_cap, x.rarity_floor, x.count]
	if not _drawn.has(key):
		var sum := 0.0
		for d in DEPTHS:
			var ctx := EventContext.new()
			ctx.rules = NodeRules.new()
			ctx.rules.search = search
			ctx.items = c.items
			ctx.depth = d
			ctx.rng = RandomNumberGenerator.new()
			ctx.rng.seed = 11
			for i in samples:
				x.apply(ctx)
			for id in ctx.items_given:
				sum += _worth(c.items.get_def(id))
		_drawn[key] = sum / float(DEPTHS.size() * samples)
	return _drawn[key]


func _floor_item(rarity: int) -> float:
	var x := GiveRandomItem.new()
	x.rarity_floor = rarity
	return _random(x)


func _tagged(tags: Array, rarity: int) -> float:
	var all: Array[float] = []
	for id: StringName in c.items.ids():
		var d: ItemDef = c.items.get_def(id)
		if d.rarity == rarity and not d.is_bag and EventContext.has_tags(d, tags):
			all.append(_worth(d))
	return all.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(1.0, all.size())


## 交出去的那件：指定的按它自己；按标签、最不值钱的按身上常见的那件；最值钱的按身上最好的一件
func _lost(x: LoseItem) -> float:
	if x.item != &"":
		return _worth(c.items.get_def(x.item)) * x.count
	if x.to_ground:
		return RATES["item"] * 4.0     # 还能捡回来，只是要重摆
	var sum := 0.0
	var n := 0
	for bag: Array in _held:
		var worth: Array = bag.map(func(id: StringName) -> ItemDef: return c.items.get_def(id)).filter(func(d: ItemDef) -> bool: return EventContext.has_tags(d, x.tags)).map(_worth)
		if not worth.is_empty():
			sum += worth.max() if x.pick == LoseItem.Pick.MOST_VALUABLE else worth.min()
			n += 1
	return sum / maxf(1.0, n)


## 当场打一场：赢的钱和战利品（搜索里一件的价）减去输了扣的体力
func _fight() -> float:
	var coins := 0.0
	var eco: EconomyRules = load(ContentPaths.asset_file("economy_rules", "standard"))
	for d in DEPTHS:
		coins += eco.battle_reward(1, d, 0) / float(DEPTHS.size())
	return (coins + _floor_item(-1)) * (1.0 - rates["lost_fight"]) - rates["vitality"] * rates["lost_fight"]


## 普通搜一次：抽到的东西减去一格行动钟
func search_worth(depth: float = -1.0) -> float:
	var key := "search %.1f" % depth
	if _drawn.has(key):
		return _drawn[key]
	var sum := 0.0
	var at: Array[float] = [depth]
	if depth < 0.0:
		at = DEPTHS
	for d in at:
		var rng := RandomNumberGenerator.new()
		rng.seed = 3
		for i in samples:
			for id in SearchSession.draw_items(search, c.items, d, 1, rng):
				sum += _worth(c.items.get_def(id))
	_drawn[key] = sum / float(at.size() * samples) - RATES["action"]
	return _drawn[key]


## 前提大约多常满足：身上有没有 = 搜过 [constant SEARCHED] 次以后有没有
func _often(q: EventCondition) -> float:
	if q is HasItem:
		var h := q as HasItem
		var hit := 0
		for bag: Array in _held:
			var n := bag.filter(func(id: StringName) -> bool:
				return (h.any_of.has(id) if not h.any_of.is_empty() else (h.item == &"" or id == h.item)) and EventContext.has_tags(c.items.get_def(id), h.tags)).size()
			hit += int(n >= maxi(1, h.count))
		return float(hit) / _held.size()
	if q is CharacterIs:
		return 1.0 / maxf(1.0, GameFlow.load_characters().size())
	if q is VitalityNotFull:
		return 0.6
	if q is CanAfford:
		return 0.8
	if q is StepsWithin:
		return 0.7
	return 0.95
#endregion


#region 判
## 哪几种情形记在 `verdict`：低 = 怎么看都不该选；高 = 闭眼就选；少 = 整则不如半次搜索。三套折算都成立才记
func _judge(ev: Dictionary) -> void:
	var rows: Array = ev["rows"]
	var open: Array = rows.filter(func(r: Dictionary) -> bool: return not r["role"] and not _leaves(r))
	for r: Dictionary in open:
		if r["gamble"]:
			continue
		var rivals: Array = open.filter(func(o: Dictionary) -> bool: return o != r and not o["gamble"] and o["often"] >= 0.75)
		var low: bool = rivals.any(func(o: Dictionary) -> bool: return _new_kinds(r, o).is_empty() and _all(func(i: int) -> bool: return r["net"][i] < o["net"][i] * LOW))
		var wasted: bool = rows.any(func(o: Dictionary) -> bool: return o["net"][0] >= 0.0) and _all(func(i: int) -> bool: return r["net"][i] <= 0.0) and not r["gains"].has("later")
		if low or wasted:
			r["verdict"] = "低"
		elif not rivals.is_empty() and r["often"] >= 0.9 and rivals.all(func(o: Dictionary) -> bool:
				return _new_kinds(o, r).is_empty() and _all(func(i: int) -> bool: return r["net"][i] > maxf(1.0, o["net"][i]) * HIGH)):
			r["verdict"] = "高"
	var half := search_worth() * 0.5
	ev["poor"] = _all(func(i: int) -> bool: return open.all(func(r: Dictionary) -> bool: return r["net"][i] < half))
	for r: Dictionary in rows:     # 图标和实际扣的对一遍（只认已有图标的那几种）
		for k: String in ["vitality", "time"]:
			if not r["chain"] and r["pays"].has(k) != r["icons"].has(k):
				r["verdict"] += "图标缺" if r["pays"].has(k) else "图标多"
	ev["top"] = open.map(func(r: Dictionary) -> float: return r["net"][0]).max() if not open.is_empty() else 0.0


static func _all(ok: Callable) -> bool:
	return range(TRIES.size()).all(ok)


## 走开、不动它：什么也不得，什么也不付
static func _leaves(r: Dictionary) -> bool:
	return r["gains"].is_empty() and r["pays"].is_empty()


## [param a] 有、[param b] 没有的好处；加上 b 要付、a 不用付的那几种 —— 都是选 a 的理由
static func _new_kinds(a: Dictionary, b: Dictionary) -> Array:
	return a["gains"].keys().filter(func(k: String) -> bool: return not b["gains"].has(k) and not (k in ["coin", "item"] and (b["gains"].has("coin") or b["gains"].has("item")))) \
		+ b["pays"].keys().filter(func(k: String) -> bool: return not a["pays"].has(k))
#endregion


#region 写
func table(rows: Array[Dictionary]) -> String:
	var out := PackedStringArray()
	out.append("普通搜一次（三处平均）%.0f 金；浅 %.0f、中 %.0f、深 %.0f。当场打一场 %.0f 金。" % [search_worth(), search_worth(0.1), search_worth(0.5), search_worth(0.9), _fight_at_base()])
	out.append("")
	out.append("| 事件 | 图 | 选项 | 前提（多常满足） | 得 | 付 | 平均 | 最差 | 判 |")
	out.append("|---|---|---|---|---|---|---:|---:|---|")
	for ev in rows:
		var first := true
		for r: Dictionary in ev["rows"]:
			var need := "、".join(r["need"])
			out.append("| %s | %s | %s | %s | %s | %s | %.0f | %.0f | %s |" % [
				("%s `%s`%s" % [ev["title"], ev["id"], "（少）" if ev["poor"] else ""]) if first else "", "、".join(ev["maps"]) if first and not ev["maps"].is_empty() else ("通用" if first else ""),
				r["label"], "%s %d%%" % [need, roundi(r["often"] * 100.0)] if need != "" else "", _kinds(r["gains"]), _kinds(r["pays"]), r["net"][0], r["worst"],
				("角色" if r["role"] else ("赌运气" if r["gamble"] else "")) + r["verdict"]])
			first = false
	if not unknown.is_empty():
		out.append("")
		out.append("没折算：%s" % "、".join(unknown.keys()))
	return "\n".join(out) + "\n"


func _fight_at_base() -> float:
	rates = RATES
	return _fight()


const WORDS := {"coin": "钱", "item": "东西", "vitality": "体力", "time": "倒计时", "rep": "声望", "fight": "战斗", "safe": "保命", "level": "升级", "way": "走位", "sight": "看图", "bag": "背包", "later": "以后"}


static func _kinds(of: Dictionary) -> String:
	return "、".join(of.keys().map(func(k: String) -> String: return "%s %.0f" % [WORDS[k], absf(of[k])]))
#endregion
