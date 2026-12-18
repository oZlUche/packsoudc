extends RefCounted
## MOD-233：伤害来源与回放逐步累计。真实对战找一份混合伤害日志（同名两件、反应 / 技能效果）：
## 全读对照原版 of_result；逐条往前、跳转回退、重复定位、跨场重置；逐来源核类型、总量与占比；零伤害、旧字段缺失不替它编来源；
## 开关只去行，回放与结算不动。

const K := preload("res://core/run/mod_233/mod233_keys.gd")
const M := preload("res://core/run/mod_233/mod233_replay.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["buffs"]).items


static func _sorted(ids: Array) -> Array:
	ids.sort_custom(func(x: Variant, y: Variant) -> bool: return String(x) < String(y))
	return ids


static func _spec(db: ItemDatabase, ids: Array) -> CombatantSpec:
	var g := GridInventory.new(Vector2i(8, 8), 9500)
	for id in ids:
		var inst := ItemInstance.create(db.get_def(id))
		var done := false
		for y in g.size.y:
			for x in g.size.x:
				if not done and g.can_place_item(inst, Vector2i(x, y), 0):
					done = g.place(inst, Vector2i(x, y), 0)
	return BattleCompiler.compile(g, CompileInput.of(CombatantBaseline.with_hp(300)))


static func _fight(a: CombatantSpec, b: CombatantSpec, p_seed: int) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = p_seed
	return BattleSim.run(a, b, rng)


## 一场混合伤害：我方道具行 ≥2（同名两件）且反应或技能效果有量
static var _cache: Array = []


static func _mixed(db: ItemDatabase) -> Array:
	if not _cache.is_empty():
		return _cache
	var elem: Array = _sorted(db.ids_where(func(d: ItemDef) -> bool: return d.combat != null and d.has_tag(&"weapon") and not d.has_faith() and d.growth == null and d.cells_rotated(0).size() <= 3))
	var tries := 0
	for i in elem.size():
		for j in range(i + 1, elem.size()):
			tries += 1
			if tries > 600:
				return []
			var a := _spec(db, [elem[i], elem[i], elem[j]])
			var b := _spec(db, [elem[j], elem[i]])
			var r := _fight(a, b, 2331)
			var m := DamageMeter.of_result(r, 0)
			if m.rows(DamageMeter.ITEM).size() >= 2 and (m.kind_total(DamageMeter.REACTION) > 0 or m.kind_total(DamageMeter.EFFECT) > 0):
				_cache = [r, a, [elem[i], elem[j]]]
				return _cache
	return []


static func _strip(d: Dictionary) -> Dictionary:
	var c := d.duplicate(true)
	c.erase("index")
	c.erase("why")
	return c


static func run_full_and_steps(t: TestCase) -> void:
	t.begin("MOD-233 · 混合日志：全读同原版；逐条、回退、重复定位一样")
	var db := _db()
	var mx := _mixed(db)
	t.check(mx.size() == 3, "找到混合伤害日志（%s）" % [mx[2] if mx.size() == 3 else []])
	if mx.size() != 3:
		return
	var r: BattleResult = mx[0]
	var orig := DamageMeter.of_result(r, 0)
	var s := M.open([r])
	var f := s.full(0, 0)
	t.eq([f["total"], f["by_type"], f["seconds"]], [orig.total, orig.by_type, orig.last_time], "全读：总量、按类型、时长同原版")
	for kind in DamageMeter.KINDS:
		t.eq((f["kinds"][String(kind)]["rows"] as Array).map(func(x: Dictionary) -> Array: return [x["key"], x["amount"]]), orig.rows(kind).map(func(x: Dictionary) -> Array: return [x["key"], x["amount"]]), "%s 行同原版" % kind)
	var items: Array = f["kinds"]["item"]["rows"]
	var uids: Array = items.map(func(x: Dictionary) -> int: return int(x["key"]))
	var same := (mx[1] as CombatantSpec).active_items().filter(func(c: CompiledItem) -> bool: return c.def_id == StringName(mx[2][0])).map(func(c: CompiledItem) -> int: return c.source_uid)
	t.check(same.size() == 2 and same.all(func(u: int) -> bool: return uids.has(u)), "同名两件各一行 %s" % [same])
	var pct := 0.0
	for kind in DamageMeter.KINDS:
		pct += float(f["kinds"][String(kind)]["percent"])
	t.check(absf(pct - 100.0) < 0.01, "三类占比加起来 100（%.3f）" % pct)
	for row in items:
		var sum := 0
		for ty in row["types"]:
			sum += int(row["types"][ty])
		t.check(sum == int(row["amount"]), "%s：按类型拆开加回总量" % row["key"])
	var n: int = r.log.size()
	var mid := int(n * 0.5)
	var a1 := s.at(0, 0, mid)
	var b0 := s.rebuilds
	var a_end := s.at(0, 0, n - 1)
	t.eq(s.rebuilds, b0, "往前走：接着喂，不重建")
	var a2 := s.at(0, 0, mid)
	t.eq(_strip(a2), _strip(a1), "跳回中间：与第一次到这里一样")
	t.check(s.rebuilds == b0 + 1, "往回跳：重建一次")
	t.eq(_strip(s.at(0, 0, mid)), _strip(a1), "重复定位：一样")
	var step := M.open([r])
	var last := {}
	for i in n:
		last = step.at(0, 0, i)
	t.eq(_strip(last), _strip(a_end), "逐条走到底 = 直接跳到底")
	t.check(int(a1["total"]) <= int(a_end["total"]), "累计只增不减")
	t.eq([s.at(0, 0, n + 50)["why"], s.at(0, 0, n + 50)["index"]], ["clamped", n - 1], "越界下标：夹到最后一条")


static func run_cross_battle_and_sides(t: TestCase) -> void:
	t.begin("MOD-233 · 跨场重置；双方分开")
	var db := _db()
	var mx := _mixed(db)
	if mx.size() != 3:
		t.check(false, "缺日志")
		return
	var r1: BattleResult = mx[0]
	var r2 := _fight(_spec(db, [mx[2][1]]), _spec(db, [mx[2][0]]), 77)
	var s := M.open([r1, r2])
	var full1 := s.full(0, 0)
	var x := s.at(1, 0, 3)
	t.check(int(x["total"]) <= DamageMeter.of_result(r2, 0).total, "换到第二场：从零起")
	t.eq(s.full(1, 0)["total"], DamageMeter.of_result(r2, 0).total, "第二场全读同原版")
	t.eq(s.full(0, 0)["total"], full1["total"], "回到第一场：同第一次")
	t.eq(s.full(0, 1)["total"], DamageMeter.of_result(r1, 1).total, "敌方一栏同原版")
	t.eq(s.at(5, 0, 0)["why"], "no_battle", "没有这一场：no_battle")


static func run_zero_and_legacy(t: TestCase) -> void:
	t.begin("MOD-233 · 零伤害、反转治疗、旧字段缺失：不替它编来源")
	var r := BattleResult.new()
	var rows := [
		{"amount": 0, "type": &"physical", "uid": 11, "source_side": 0},
		{"amount": -30000, "type": &"physical", "uid": 11, "source_side": 0},
		{"amount": 50000, "type": &"physical", "source_side": 0},
		{"amount": 20000, "type": &"physical", "uid": 12, "source_side": 0, "absorbed": 10000},
		{"amount": 40000, "type": &"physical"},
	]
	for i in rows.size():
		var e := BattleEvent.new()
		e.name = BattleEvent.DAMAGE
		e.side = 1
		e.time = (i + 1) * 10000
		e.payload = rows[i]
		r.log.append(e)
	var s := M.open([r])
	var f := s.at(0, 0, rows.size() - 1)
	var orig := DamageMeter.of_result(r, 0)
	t.eq(f["total"], orig.total, "总量同原版（%d）" % orig.total)
	t.eq(f["kinds"]["item"]["rows"].map(func(x: Dictionary) -> Array: return [x["key"], x["amount"]]), [[12, 30000]], "零伤害与反转治疗不记；护甲吸收算进去")
	t.eq(f["unknown"], 50000, "没写出处的那下记「来源不明」，不起名")
	t.eq(f["kinds"]["effect"]["rows"].map(func(x: Dictionary) -> String: return String(x["key"])), ["fx:"], "原版口径：归到 fx:")
	t.eq(M.open([BattleResult.new()]).at(0, 0, 0)["why"], "empty_log", "空日志：empty_log")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-233 · 开关：关 / 坏值只去行，总量与回放不变")
	var db := _db()
	var mx := _mixed(db)
	if mx.size() != 3:
		t.check(false, "缺日志")
		return
	var r: BattleResult = mx[0]
	var md5 := JSON.stringify(r.to_dict()).md5_text()
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: []}]:
		var f := M.open([r]).full(0, 0, cfg)
		res.append([f["total"], (f["kinds"] as Dictionary).size(), f["assist_why"]])
	t.eq([res[0][1], res[1][1], res[2][1], res[2][2]], [3, 0, 0, "bad_value"], "开有三类行，关 / 坏值没有")
	t.eq([res[1][0], res[2][0]], [res[0][0], res[0][0]], "总量一样")
	t.eq(JSON.stringify(r.to_dict()).md5_text(), md5, "回放日志没被改动")
