extends RefCounted
## MOD-361：流派配装生成时的落位和舍弃。五类流派、缺合适装备、空间不足、条形包与兵刃变体；
## 逐件列取舍与实际朝向，对照同种子原 one 的棋盘、漏件原因，原库未改。只用配置副本（角色复制后改棋盘）。

const K := preload("res://core/run/mod_361/mod361_keys.gd")
const L := preload("res://core/run/mod_361/mod361_layout.gd")
const B := preload("res://core/run/calibration/archetype_builder.gd")


static func _items() -> ItemDatabase:
	var items := ItemDatabase.new()
	items.load_dir()
	return items


static func _pool() -> EnemyPool:
	return ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool


static func _marcus() -> CharacterDef:
	return ContentPaths.load_asset("characters", String(B.CHARACTER)) as CharacterDef


static func _same(t: TestCase, r: Dictionary, tag: String) -> void:
	t.eq(r["same"], {"picks": true, "bags": true, "left": true, "layout": true}, "%s：取件、包、漏件、逐件落位与原 one 同种子一致" % tag)


static func _routes(r: Dictionary) -> Array:
	return (r["mine"]["rows"] as Array).map(func(x: Dictionary) -> String: return String(x["route"]).get_slice(":", 0))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-361 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(L.trace(&"burst", 0, 0, _pool(), _items(), _marcus(), false, Callable(), {}, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_five(t: TestCase) -> void:
	t.begin("MOD-361 · 五类流派 × 四段：逐件路线、落点朝向与原生成一致，原库未改，都编得过")
	var items := _items()
	var pool := _pool()
	var ch := _marcus()
	var all_same := true
	var all_ok := true
	var routes := {}
	for a in B.ARCHETYPES:
		for k in 4:
			var r := L.trace(a, k, 0, pool, items, ch, k >= 2)
			if r["same"].values().has(false):
				all_same = false
			if not (r["compiled"] and r["library_same"] and r["all_placed_on_board"]):
				all_ok = false
			for x in _routes(r):
				routes[x] = int(routes.get(x, 0)) + 1
			var w := (r["mine"]["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["weapon"])
			if w.is_empty():
				all_ok = false
	t.check(all_same, "20 份：取件、包、漏件、逐件落位都与原 one 一致")
	t.check(all_ok, "20 份：都带武器、都编得过、棋盘上的件 = 取件减漏件、原库与原池没改")
	t.check(routes.has("try_add") and routes.has("spare_bag"), "路线里有直接放和先补备用包（%s）" % str(routes))
	var r0 := L.trace(&"burst", 0, 0, pool, items, ch, false)
	var first: Dictionary = r0["mine"]["rows"][0]
	t.check(first["weapon"], "排序：武器先摆（第一件 %s）" % first["id"])
	var rows: Array = r0["mine"]["rows"]
	var sorted_ok := true
	for i in range(1, rows.size()):
		if rows[i]["weapon"] == rows[i - 1]["weapon"] and int(rows[i]["cells"]) > int(rows[i - 1]["cells"]):
			sorted_ok = false
	t.check(sorted_ok, "同是武器或同不是武器时大的先摆")
	var placed: Dictionary = (rows[0]["placed"] as Array)[0]
	t.check(r0["layout"].has("%s@%d,%d/r%d" % [placed["id"], placed["at"][0], placed["at"][1], placed["rot"]]), "逐件记的落点与朝向就在原棋盘里：%s" % str(placed))
	var again := L.trace(&"burst", 0, 0, pool, items, ch, false)
	t.eq(again["layout"], r0["layout"], "同种子复跑棋盘相同")


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-361 · 缺合适装备：流派标签池里没有，取件里流派件 0，保底武器照样补")
	var items := _items()
	var pool := _pool()
	var r := L.trace(&"nope", 1, 0, pool, items, _marcus(), false)
	_same(t, r, "无此流派")
	var pk: Dictionary = r["mine"]["pk"]
	t.eq(pk["school"], 0, "流派件 0 件")
	t.check((r["mine"]["rows"] as Array).any(func(x: Dictionary) -> bool: return x["weapon"]), "仍有武器（补进来的记在 armed：%s）" % str(pk["armed"]))
	var sh := L.trace(&"shield", 0, 0, pool, items, _marcus(), false)
	_same(t, sh, "盾")
	t.check(not (sh["mine"]["pk"]["armed"] as Array).is_empty() or (sh["mine"]["rows"] as Array).any(func(x: Dictionary) -> bool: return x["weapon"] and x["school"]), "盾一路：流派池里没武器就把一件非流派件换成武器（%s）" % str(sh["mine"]["pk"]["armed"]))


static func run_space(t: TestCase) -> void:
	t.begin("MOD-361 · 空间不足：角色副本改成 4 × 4，漏件逐件列原因，原角色没改")
	var items := _items()
	var pool := _pool()
	var ch := _marcus()
	var size_before := ch.board_size
	var small := ch.duplicate() as CharacterDef
	small.board_size = Vector2i(4, 4)
	var hit: Dictionary = {}
	for k in 4:
		for s in 3:
			var r := L.trace(&"burst", k, s, pool, items, small, k >= 2)
			if r["same"].values().has(false):
				t.check(false, "4 × 4 burst/%d/%d 与原 one 不一致：%s" % [k, s, str(r["same"])])
			if not (r["mine"]["left"] as Array).is_empty() and hit.is_empty():
				hit = r
	t.check(not hit.is_empty(), "4 × 4 时有漏件")
	_same(t, hit, "空间不足")
	var lefts := (hit["mine"]["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["route"] == "left")
	t.eq(lefts.map(func(x: Dictionary) -> String: return x["id"]), hit["orig"]["left"], "漏件与原 one 的 left 同")
	t.check(lefts.all(func(x: Dictionary) -> bool: return String(x["why"]).begins_with("board_full,") and (x["placed"] as Array).is_empty()), "每件漏件都有原因、什么也没放上（%s）" % str(lefts.map(func(x: Dictionary) -> String: return x["why"])))
	t.check(hit["all_placed_on_board"], "棋盘上的件 = 取件减漏件")
	t.eq([ch.board_size, small.board_size], [size_before, Vector2i(4, 4)], "原角色棋盘没改，只改了副本")
	t.check(hit["library_same"], "原库与原池没改")


static func run_strip(t: TestCase) -> void:
	t.begin("MOD-361 · 条形包：外框一边等于长条包长度的件，铺长条包拼底")
	var items := _items()
	var pool := _pool()
	var r := L.trace(&"rapid", 0, 2, pool, items, _marcus(), false)
	_same(t, r, "rapid/0/2")
	var rows := (r["mine"]["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["route"] == "strip")
	t.eq(rows.size(), 1, "有一件走长条包")
	var row: Dictionary = rows[0]
	var strips := (row["placed"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == String(B.STRIP_BAG))
	var me := (row["placed"] as Array).filter(func(x: Dictionary) -> bool: return x["id"] == row["id"])
	t.check(strips.size() >= 1 and me.size() == 1, "这一步放上 %d 条长条包和这件本身（%s）" % [strips.size(), str(row["placed"])])
	t.check(L._strip_ok(items.get_def(StringName(row["id"])), items), "这件外框确有一边等于长条包长度")
	var n := (r["mine"]["bags"] as Array).count(String(B.STRIP_BAG))
	t.eq(n, strips.size(), "铺的长条包都记进 bags")
	var lefts: Array = []
	for a in B.ARCHETYPES + [B.BLADE, &"nope"]:
		for k in 4:
			for sd in 4:
				var x := L.trace(a, k, sd, pool, items, _marcus(), k >= 2)
				for rr in x["mine"]["rows"]:
					if rr["route"] == "left":
						lefts.append("%s/%d/%d %s %s" % [a, k, sd, rr["id"], rr["why"]])
	t.check(not lefts.is_empty() and lefts.all(func(w: String) -> bool: return w.contains("strip_")), "正常棋盘上的漏件都写明长条包为什么没用上（%s）" % str(lefts))


static func run_variants(t: TestCase) -> void:
	t.begin("MOD-361 · 兵刃变体：军功牌钉在圈里，包先盖住圈，武器先往圈里摆")
	var items := _items()
	var pool := _pool()
	var mk := func() -> ItemInstance: return B._phalera(items)
	var r := L.trace(B.BLADE, 1, 0, pool, items, _marcus(), false, mk, {"archetype": "blade+drill+phalera", "group": B.BLADE_GROUP})
	_same(t, r, "兵刃 + 军功牌")
	t.check(r["mine"]["pinned"], "军功牌钉上了")
	t.check((r["mine"]["bag_rows"] as Array).any(func(x: Dictionary) -> bool: return x["route"] == "cover_ring"), "包按盖住圈的格数挑落点")
	var ring := (r["mine"]["rows"] as Array).filter(func(x: Dictionary) -> bool: return x["route"] == "ring")
	t.check(not ring.is_empty() and ring.all(func(x: Dictionary) -> bool: return x["weapon"]), "进圈的都是武器（%s）" % str(ring.map(func(x: Dictionary) -> String: return x["id"])))
	t.check(r["layout"].any(func(s: String) -> bool: return s.begins_with(String(B.PHALERA) + "@%d,%d" % [B.PHALERA_AT.x, B.PHALERA_AT.y])), "原棋盘里军功牌在钉位")
	var plain := L.trace(B.BLADE, 1, 0, pool, items, _marcus(), false)
	t.eq(plain["mine"]["picks"], r["mine"]["picks"], "同种子：有无军功牌取件相同，只差摆法")
	t.check(not (plain["mine"]["rows"] as Array).any(func(x: Dictionary) -> bool: return x["route"] == "ring"), "没有军功牌就没有进圈这条路")
