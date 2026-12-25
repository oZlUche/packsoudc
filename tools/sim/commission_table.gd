## COMM-EVEN-01：委托、告示栏纸条、捎货的大表 —— 每件大约几趟、绕几步、一共给多少。先跑 [code]commission_sim.gd[/code]：
##   godot --headless --path . --script res://tools/sim/commission_table.gd -- <输出 md> <模拟 jsonl> [更多 jsonl…]
##
## 算法：
## - 一趟遇得到什么，照模拟里撤离成功和失败的都算；要带出来的再乘撤离成功率。限定地图的委托只看那几张图
## - 一处点没走到、离走过的路不超过 [constant REACH] 步的，算专门绕一趟能到，绕的步数记进「绕路」
## - 资源点能自己选搜什么：交材料的按「每个资源点都挑最对的那一种」算
## - 报酬全折成金币：金币 + 声望（八方平均：一份回礼的卖价 ÷ 每份要的声望，各方自己的另列一张小表）+ 送的东西 − 交出去的东西的卖价
## - 每趟报酬 = 报酬 ÷ 趟数，趟数不到 1 按 1 算（回来才能交）
extends SceneTree

const REACH := 3
## 机器人走不远（没有目标就停）的图，不进平均
const SKIP := ["thunder_ridge"]
## 模拟量不出来的：[趟数, 绕几步, 怎么估的]
const BY_HAND := {
	&"inspect_extracts": [1.0, 3, "一趟只从一处走，另一处顺路查验"],
	&"deliver_letter": [1.0, 0, "走免费撤离点"],
	&"faith_runs": [1.0, 0, "一局一次，输赢都算"],
	&"faith_levels": [0.33, 0, "一局大约升三级"],
	&"visit_tracks": [0.5, 3, "标在路边，一趟两处"],
	&"near_beast": [0.5, 2, "野兽旁边，一趟两处"],
	&"watch_beast": [0.8, 4, "一头看两处"],
	&"pick_camp": [1.0, 3, "三处里挑"],
	&"hunt_proof": [1.5, 3, "选定的那一种要找"],
	&"wild_family": [1.0, 3, "标在图上"],
	&"verify": [1.0, 3, "标在图上"],
	&"testify": [1.3, 3, "标在图上，要带出来"],
	&"light_fire": [1.3, 2, "渡口有火堆，要撤离"],
	&"sell_found": [0.3, 1, "一家店能卖好几件"],
	&"nursery_harvest": [1.0, 0, "短的作物两趟一熟，后来有两三块地"],
	&"carry_parcel": [1.3, 0, "占地方，要撤离"],
	&"rest_exit": [1.3, 3, "要撤离"],
	&"donate_meal": [1.0, 2, "带一份普通餐食"],
	&"use_aid": [1.0, 0, "升一次级就有"],
	&"envoy_talk": [1.3, 0, "撤离点上，要撤离"],
}
## 机器人的走法量不准的几张委托，按出处的权重估
const BY_ID := {
	&"society_root_sample": [3.0, 0, "一趟约长出一片老根，拔一次换一块"],
	&"society_storm_sample": [11.0, 1, "一排铁杆一趟约 6%，别处翻到约 4%；十趟里六成的人碰得上"],
	&"society_storm_record": [0.0, 0, "上一张刚带出来的那根"],
	&"legion_mine_settle": [0.0, 0, "上一张刚带出来的那几块"],
	&"legion_make_port": [3.0, 1, "压舱工、餐桌、搜索点合起来一趟约三分之一枚"],
}
const CAMP_HAND := [&"camp_report", &"choose", &"compare", &"temple_visit", &"smith_forge", &"nursery_plant", &"sow_change", &"compare_quotes"]

var items: ItemDatabase
var rows: Array = []
var lines: Array[String] = []


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	items = TestSupport.load_content("free_mode").items
	for path in args.slice(1):
		var f := FileAccess.open(path, FileAccess.READ)
		while not f.eof_reached():
			var s := f.get_line()
			if s != "":
				rows.append(JSON.parse_string(s))
	_gifts()
	_story()
	_notes()
	_fixed()
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	out.store_string("\n".join(lines) + "\n")
	out.close()
	quit(0)


#region 一趟遇得到什么
func _of(chapters: Array) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return r["chapter"] in chapters if not chapters.is_empty() else not r["chapter"] in SKIP)


func _mean(at: Array, f: Callable) -> float:
	var sum := 0.0
	for r: Dictionary in at:
		sum += float(f.call(r))
	return sum / maxf(1.0, at.size())


func _out_rate(at: Array) -> float:
	return _mean(at, func(r: Dictionary) -> float: return 1.0 if r["out"] else 0.0)


## 这一趟走得到几处这种点。机器人不去休息点和商店，要去的人离得不远就去，一趟最多算两处；搜索点里算上资源点
static func _spots(r: Dictionary, type: String) -> int:
	var row: Dictionary = r["map"].get(type, {})
	var more := int((r["map"] as Dictionary).get("resource", {}).get("been", 0)) if type == "search" else 0
	if row.is_empty():
		return more
	var close := int(row["near"]) >= 0 and int(row["near"]) <= REACH
	if type in ["rest", "shop"]:
		return maxi(int(row["been"]), mini(int(row["all"]), 2) if close else 0)
	return maxi(int(row["been"]) + more, 1 if close else 0)


static func _detour(r: Dictionary, type: String) -> int:
	var row: Dictionary = r["map"].get(type, {})
	return int(row["near"]) if not row.is_empty() and int(row["been"]) == 0 and int(row["near"]) > 0 and int(row["near"]) <= REACH else 0


## 看见的里合格的几件
func _hits(r: Dictionary, ok: Callable) -> Dictionary:
	return _in(r["seen"], ok)


var _yield := {}


## 挑最对的那一种搜一个资源点，平均翻出几件合格的
func _best_yield(ok: Callable, key: String) -> float:
	if _yield.has(key):
		return _yield[key]
	var n := {}
	var got := {}
	for r: Dictionary in rows:
		for kind: String in r["by"]:
			if kind == "":
				continue
			n[kind] = float(n.get(kind, 0.0)) + float(r["by"][kind]["n"])
			got[kind] = float(got.get(kind, 0.0)) + _sum(_in(r["by"][kind]["items"], ok))
	var best := 0.0
	for kind: String in n:
		if n[kind] >= 20.0:
			best = maxf(best, got[kind] / n[kind])
	_yield[key] = best
	return best


## 这一趟大约到手几件：别处翻到的，加上每个资源点都挑最对的那一种
func _aimed(r: Dictionary, ok: Callable, key: String) -> float:
	var other: Dictionary = r["by"].get("", {"items": {}})
	return _sum(_in(other["items"], ok)) + _spots(r, "resource") * _best_yield(ok, key)


func _in(got: Dictionary, ok: Callable) -> Dictionary:
	var out := {}
	for id: String in got:
		var d := items.get_def(StringName(id))
		if d != null and ok.call(d):
			out[id] = int(got[id])
	return out


static func _sum(d: Dictionary) -> int:
	return d.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


## 一步：{trips, detour, meet（一趟碰得上的机会）, cost（交出去的卖价）, how}
func _step(goal: StringName, p: Dictionary, count: int, chapters: Array) -> Dictionary:
	var at := _of(chapters)
	var out := {"trips": 0.0, "detour": 0.0, "meet": 1.0, "cost": 0.0, "how": ""}
	if goal in CAMP_HAND:
		out["how"] = "营地里办"
		return out
	if BY_HAND.has(goal):
		var h: Array = BY_HAND[goal]
		out.merge({"trips": h[0] * count, "detour": float(h[1]), "how": "估：" + h[2]}, true)
		return out
	var per := Callable()
	var one_run := bool(p.get("one_run", false))
	var carry := false
	match goal:
		&"visit_nodes":
			var type := String(p.get("type", ""))
			if p.has("per") or p.has("top"):
				out.merge({"trips": 1.5, "detour": 3.0, "how": "估：那张图上专门走"}, true)
				return out
			if p.has("search_kind"):
				type = "resource"
				out.merge({"trips": 1.0, "detour": 2.0, "how": "估：资源点能自己选搜什么"}, true)
				return out
			per = func(r: Dictionary) -> int: return _spots(r, type) if type != "" else int(r["steps"])
			out["detour"] = _mean(at, func(r: Dictionary) -> float: return _detour(r, type)) if type != "" else 0.0
		&"altar_offer", &"altar_visit":
			per = func(r: Dictionary) -> int: return _spots(r, "rest")     # 神坛在休息点
			out["detour"] = _mean(at, func(r: Dictionary) -> float: return _detour(r, "rest"))
			carry = goal == &"altar_visit"
		&"leave_item":
			per = func(r: Dictionary) -> int: return _spots(r, "rest")
			out["detour"] = _mean(at, func(r: Dictionary) -> float: return _detour(r, "rest"))
			out["cost"] = _sell(items.get_def(StringName(String(p.get("id", "")))))
		&"visit_kinds":
			per = func(r: Dictionary) -> int: return (r["nodes"] as Dictionary).size()
			carry = true
		&"defeat_enemies":
			var kind := String(p.get("kind", "normal"))
			if kind == "core":
				out.merge({"trips": count / 0.5, "detour": 4.0, "how": "估：两趟打下一个首领"}, true)
				return out
			per = func(r: Dictionary) -> int: return int((r["foes"] as Dictionary).get("beast" if kind == "beast" else "battle", 0))
		&"hand_in", &"carry_kinds":
			var st := CommissionStage.new()
			st.goal = goal
			st.params = p
			var ok := func(d: ItemDef) -> bool: return Commissions.hand_in_fits(st, d) if goal == &"hand_in" else CommissionModule.carry_match(p, d)
			var kinds := goal == &"carry_kinds" and String(p.get("per", "")) != "item"
			per = func(r: Dictionary) -> int: return _hits(r, ok).size() if kinds else _sum(_hits(r, ok))
			carry = true
			if not kinds:
				per = func(r: Dictionary) -> float: return _aimed(r, ok, JSON.stringify(p))
			if goal == &"hand_in":
				out["cost"] = count * _cheap(at, ok)
		_:
			out["how"] = "没有算法"
			return out
	var rate := _out_rate(at) if carry else 1.0
	out["meet"] = _mean(at, func(r: Dictionary) -> float: return 1.0 if per.call(r) > 0 else 0.0)
	if one_run:
		var p1 := _mean(at, func(r: Dictionary) -> float: return 1.0 if per.call(r) >= count else 0.0) * rate
		out["trips"] = 1.0 / p1 if p1 > 0.0 else INF
		out["meet"] = p1
	else:
		var m := _mean(at, per) * rate
		out["trips"] = count / m if m > 0.0 else INF
	out["how"] = "模拟"
	return out


func _sell(d: ItemDef) -> float:
	return float(MetaState.sell_price_of(ItemInstance.create(d))) if d != null else 0.0


## 交货时玩家先交便宜的：看见的里便宜那一半的平均卖价
func _cheap(at: Array, ok: Callable) -> float:
	var all: Array[float] = []
	for r: Dictionary in at:
		var h := _hits(r, ok)
		for id: String in h:
			for i in int(h[id]):
				all.append(_sell(items.get_def(StringName(id))))
	all.sort()
	var half := all.slice(0, ceili(all.size() / 2.0))
	return half.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(1.0, half.size())
#endregion


#region 声望折金币
var _rep_gold := {}


func _rep(fid: StringName) -> float:
	if _rep_gold.has(fid):
		return _rep_gold[fid]
	var f := Commissions.faction(fid)
	var sum := 0.0
	var total := 0.0
	for g: Dictionary in f.gift_rows:
		var w := float(g["weights"][1])
		var v := float(g.get("funds", 0))
		for id: String in g.get("items", {}):
			v += _sell(items.get_def(StringName(id))) * int(g["items"][id])
		var from: Array = g.get("from", [])
		for id: String in from:
			v += _sell(items.get_def(StringName(id))) * int(g.get("each", 1)) * int(g.get("pick", 1)) / float(from.size())
		sum += v * w
		total += w
	_rep_gold[fid] = sum / total / Commissions.gift_every(f) if total > 0.0 else 0.0
	return _rep_gold[fid]


func _rep_mean() -> float:
	var all := Commissions.factions()
	return all.map(func(f: FactionDef) -> float: return _rep(f.id)).reduce(func(a: float, b: float) -> float: return a + b, 0.0) / all.size()


func _gifts() -> void:
	lines.append_array(["## 一点声望值多少", "", "| 阵营 | 一点声望折成金币 |", "|---|---|"])
	for f in Commissions.factions():
		lines.append("| %s | %s |" % [Names.of(f), _n(_rep(f.id))])
	lines.append_array(["| 平均 | %s |" % _n(_rep_mean()), ""])
#endregion


#region 三张表
static func _n(v: float) -> String:
	return "—" if is_inf(v) else ("%.1f" % v)


func _story() -> void:
	lines.append_array(["## 委托", "", "| 委托 | 阵营 | 要声望 | 趟数 | 绕几步 | 一趟碰得上 | 金币 | 声望 | 送的 | 交出去 | 合计 | 每趟 | 怎么算的 |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|"])
	for d in Commissions.defs():
		var st := d.stages[0]
		var got := _step(st.goal, st.params, st.count, d.chapters.map(func(c: StringName) -> String: return String(c)))
		if BY_ID.has(d.id):
			var h: Array = BY_ID[d.id]
			var one: float = float(st.count) if d.id == &"legion_make_port" else 1.0
			got.merge({"trips": h[0] * one, "detour": float(h[1]), "meet": 0.1 if d.id == &"society_storm_sample" else 1.0, "how": "估：" + h[2]}, true)
		var gift := 0.0
		for id: Variant in d.items:
			gift += _sell(items.get_def(StringName(String(id)))) * int(d.items[id])
		var rep := Commissions.reputation_of(d)
		_row(d.display_name, d.faction, str(Commissions.required_rep(d)), got, d.funds, rep, gift)


func _row(name: String, fid: StringName, key: String, got: Dictionary, funds: int, rep: int, gift: float, partner: StringName = &"") -> void:
	var rep_v := rep * _rep_mean() * (2.0 if partner != &"" else 1.0)
	var all: float = funds + rep_v + gift - got["cost"]
	lines.append("| %s | %s | %s | %s | %s | %d%% | %d | %d（%s） | %s | %s | %s | %s | %s |" % [name, Names.of(Commissions.faction(fid)), key, _n(got["trips"]), _n(got["detour"]),
		roundi(got["meet"] * 100), funds, rep, _n(rep_v), _n(gift), _n(got["cost"]), _n(all), _n(all / maxf(1.0, got["trips"])), got["how"]])


func _notes() -> void:
	for band in 3:
		lines.append_array(["", "## 告示栏纸条 · %s" % UiText.t("commission.band_%d" % band), "", "| 纸条 | 阵营 | 件数 | 趟数 | 绕几步 | 一趟碰得上 | 金币 | 声望 | 送的 | 交出去 | 合计 | 每趟 | 怎么算的 |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|"])
		for f in Commissions.factions():
			for tpl: Dictionary in f.regular:
				var goal := StringName(String(tpl["goal"]))
				var span: Array = tpl.get("bands", NoticeBoard.BANDS[goal])[band]
				var count := ceili((int(span[0]) + int(span[1])) / 2.0)
				_row(String(tpl["name"]), f.id, str(count), _step(goal, tpl.get("params", {}), count, []),
					roundi(count * int(tpl["u"]) * float(NoticeBoard.BAND_MULT[band])), f.note_rep, 0.0)


func _fixed() -> void:
	lines.append_array(["", "## 另外几张", "", "| 纸条 | 阵营 | 件数 | 趟数 | 绕几步 | 一趟碰得上 | 金币 | 声望 | 送的 | 交出去 | 合计 | 每趟 | 怎么算的 |", "|---|---|---|---|---|---|---|---|---|---|---|---|---|"])
	for fid: String in SecondNotes.ROWS:
		var row: Dictionary = SecondNotes.ROWS[fid]
		_row(row["names"]["zh"], StringName(fid), "1", _step(StringName(String(row["goal"])), {}, 1, []), row["funds"], Commissions.faction(StringName(fid)).note_rep, 0.0)
	for id: String in JointNotes.ROWS:
		var row: Dictionary = JointNotes.ROWS[id]
		_row(row["names"]["zh"], StringName(String(row["factions"][0])), "1", _joint(row), row["funds"], JointNotes.REP, 0.0, StringName(String(row["factions"][1])))
	for id: StringName in Cargo.ROWS:
		_row(Names.of(items.get_def(id)), Cargo.ROWS[id]["faction"], "1", {"trips": 1.3, "detour": 0.0, "meet": 1.0, "cost": 0.0, "how": "估：占地方，要撤离；坏到底只给 %d" % Cargo.pay_of(Cargo.WORST)}, Cargo.PAYS[0], Cargo.REPS[0], 0.0)


## 联合委托一趟做齐：能从模拟里看的几样一起看，剩下的照手估的机会乘
func _joint(row: Dictionary) -> Dictionary:
	var maps: Array = (row["maps"] as Array).filter(func(m: String) -> bool: return not m in SKIP)
	var at := _of(maps)
	var hand := 1.0
	for part: Dictionary in row.get("parts", []):
		if part.has("edge") or part.has("sold") or part.has("ask") or part.has("hauled") or part.has("any"):
			hand *= 0.8
	var ok := func(r: Dictionary) -> bool:
		for part: Dictionary in row.get("parts", []):
			if part.has("visit") and _spots(r, String(part["visit"])) < int(part["count"]):
				return false
			if part.has("altar") and _spots(r, "rest") < 1:
				return false
			if part.has("hold") and not (part["hold"] as Array).any(func(id: String) -> bool: return r["seen"].has(id)):
				return false
			if part.has("carry") and _hits(r, func(d: ItemDef) -> bool: return CommissionModule.carry_match(part["carry"], d)).is_empty():
				return false
			if (part.has("ask") and int(part["ask"]) == 2 or part.has("hauled")) and int(r["map"].get("shop", {}).get("all", 0)) < 2:
				return false
			if part.has("sold") and int(r["map"].get("shop", {}).get("all", 0)) < 1:
				return false
		return not row.has("crops") or _hits(r, func(d: ItemDef) -> bool: return Nursery.CROPS.values().any(func(c: Dictionary) -> bool: return StringName(c.get("product", &"")) == d.id)).size() >= int(row["crops"])
	var p := _mean(at, func(r: Dictionary) -> float: return 1.0 if ok.call(r) else 0.0) * _out_rate(at) * hand
	return {"trips": 1.0 / p if p > 0.0 else INF, "detour": 0.0, "meet": p, "cost": 0.0, "how": "模拟" + ("，有几样按八成估" if hand < 1.0 else "")}
#endregion
