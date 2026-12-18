extends RefCounted
## MOD-234：战后战报定位到实际事件。真实对战（低耐力回复 + 盾）出原版两条事实；正常 / 跳过 / 回看（读回的结果）一样；
## 每条回查那一行；同刻多件、格挡缺来源、空日志、旧下标、切场后旧请求；证据不足不点名、不跳到别场；开关只去定位。

const K := preload("res://core/run/mod_234/mod234_keys.gd")
const M := preload("res://core/run/mod_234/mod234_links.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _spec(db: ItemDatabase, ids: Array, regen: float, hp: float = 400.0) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9600)
	for id in ids:
		var inst := ItemInstance.create(db.get_def(id))
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	var b := CombatantBaseline.with_hp(hp)
	b.base_stats["regen_stamina"] = regen
	b.base_stats["max_stamina"] = 20.0
	return BattleCompiler.compile(g, CompileInput.of(b))


static func _shield(db: ItemDatabase) -> StringName:
	var ids: Array = db.ids_where(func(d: ItemDef) -> bool: return d.combat != null and d.has_tag(&"shield") and not d.has_faith() and d.growth == null)
	ids.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
	return ids[0] if not ids.is_empty() else &""


static var _pair: Array = []


static func _real(db: ItemDatabase, p_seed: int = 2341) -> BattleResult:
	if _pair.is_empty():
		_pair = [_spec(db, [&"chana", &"chana", _shield(db)], 1.0, 600.0), _spec(db, [&"chana"], 8.0, 600.0)]
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	var r := BattleSim.run(_pair[0], _pair[1], rng)
	return r


static func _ev(n: StringName, side: int, t: int, payload: Dictionary) -> BattleEvent:
	var e := BattleEvent.new()
	e.name = n
	e.side = side
	e.time = t
	e.payload = payload
	return e


static func run_real_and_views(t: TestCase) -> void:
	t.begin("MOD-234 · 真实对战：两条事实各自回查到那一行；正常 / 跳过 / 回看一样")
	var db := _db()
	t.check(_shield(db) != &"", "有盾（%s）" % _shield(db))
	var r := _real(db)
	var fs := M.facts(r)
	var orig := PostBattleFacts.of(r)
	t.eq(fs.map(func(x: Dictionary) -> Array: return [x["kind"], x["uid"], x["value"], x["event"]]), orig.map(func(x: Dictionary) -> Array: return [x["kind"], x["uid"], x["value"], x["event"]]), "事实与原版一样（%s）" % [orig.map(func(x: Dictionary) -> String: return String(x["kind"]))])
	t.check(fs.size() >= 1, "至少一条")
	for f in fs:
		t.check(bool(f["link"]["ok"]), "%s：第 %d 行是这类证据" % [f["kind"], f["event"]])
		t.eq(M.resolve(f["link"], r), {"ok": true, "why": "", "event": int(f["event"])}, "%s：跳到第 %d 行" % [f["kind"], f["event"]])
	var back := BattleResult.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())))
	t.eq(M.facts(back).map(func(x: Dictionary) -> Array: return [x["kind"], x["event"], x["link"]["ok"]]), fs.map(func(x: Dictionary) -> Array: return [x["kind"], x["event"], x["link"]["ok"]]), "回看（读回的结果）：同样的事实与定位")
	var again := _real(db)
	t.eq(M.stamp(again), M.stamp(r), "跳过动画重跑同种子：同一场")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-234 · 同刻多件、格挡缺来源、空日志、旧下标、切场后旧请求")
	var r := BattleResult.new()
	r.log.append(_ev(BattleEvent.DAMAGE, 0, 1000, {"amount": 10000, "block": 30000, DamageResolver.BLOCK_UID: 7, "source_side": 1}))
	r.log.append(_ev(BattleEvent.DAMAGE, 0, 1000, {"amount": 10000, "block": 20000, DamageResolver.BLOCK_UID: 8, "source_side": 1}))
	r.log.append(_ev(BattleEvent.DAMAGE, 0, 2000, {"amount": 10000, "block": 50000, "source_side": 1}))
	var fs := M.facts(r)
	t.eq(fs.map(func(x: Dictionary) -> Array: return [x["uid"], x["value"], x["event"]]), [[0, 5, 2], [7, 3, 0]], "原版排序：缺来源的 5 点在前，7 号 3 点；8 号不进前两条")
	t.eq([fs[0]["link"]["ok"], fs[0]["link"]["named"], fs[1]["link"]["named"]], [true, false, true], "格挡缺来源：定位得到，但不点名")
	t.eq(M.text(fs[0], {0: "X"}), PostBattleFacts.text(fs[0], {}), "缺来源：文字只报原因")
	t.eq(M.text(fs[1], {7: "盾"}), PostBattleFacts.text(fs[1], {7: "盾"}), "有来源：点名")
	t.check(fs[1]["event"] == 0 and fs[0]["event"] == 2, "同刻两件各指自己那一行，不混")
	t.eq(M.facts(BattleResult.new()), [], "空日志：没有事实")
	var cut := BattleResult.new()
	cut.log.append(r.log[0])
	var stale := (fs[0] as Dictionary).duplicate(true)
	t.eq(M.check(cut, stale), "stale_index", "旧下标越界：stale_index")
	var bad := (fs[1] as Dictionary).duplicate(true)
	bad["at"] = 9999
	t.eq(M.check(r, bad), "mismatch", "时刻对不上：mismatch")
	var other := BattleResult.new()
	other.log.append(_ev(BattleEvent.DAMAGE, 0, 1000, {"amount": 1}))
	t.eq(M.resolve(fs[1]["link"], other)["why"], "other_battle", "切场后旧请求：other_battle，不跳")
	t.eq(M.resolve({}, r)["why"], "no_link", "没有定位：no_link")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-234 · 开关：关 / 坏值只去定位，事实一样")
	var db := _db()
	var r := _real(db)
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "no"}]:
		var fs := M.facts(r, 0, cfg)
		res.append([fs.map(func(x: Dictionary) -> Array: return [x["kind"], x["uid"], x["value"]]), fs.all(func(x: Dictionary) -> bool: return x.has("link"))])
	t.eq([res[0][1], res[1][1], res[2][1]], [true, false, false], "开有定位，关 / 坏值没有")
	t.eq([res[1][0], res[2][0]], [res[0][0], res[0][0]], "事实一样")
