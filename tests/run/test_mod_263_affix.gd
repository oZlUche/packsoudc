extends RefCounted
## MOD-263：永久词条读回与旧值保留。真实实例（原版 roll 出来的词条）对照：改表后保留旧值、未知版本、空 ID、非法值、缺列表、JSON 数字；
## 两轮读回核 UID、其余状态、有效词条值与随机流不变；结构损坏另列（原版会告警拿掉）；开关只去明细，不改原版处理。

const K := preload("res://core/run/mod_263/mod263_keys.gd")
const M := preload("res://core/run/mod_263/mod263_affix.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 找一件原版能抽出固定词条的武器与那份词条
static func _real(db: ItemDatabase) -> ItemInstance:
	var ids := db.ids()
	ids.sort()
	for id in ids:
		var def := db.get_def(StringName(String(id)))
		if def == null or ItemAffixes.stat_of(def) != &"damage":
			continue
		for s in range(1, 40):
			var got := ItemAffixes.roll(def, s, "search", db)
			if (got.get("rolls", []) as Array).any(func(r: Dictionary) -> bool: return r["id"] == String(ItemAffixes.FLAT) or StringName(String(r["id"])) == ItemAffixes.FLAT):
				var inst := ItemInstance.create(def)
				inst.uid = 41
				inst.state[ItemAffixes.KEY] = got
				inst.set_basis(9)
				return inst
	return null


static func _with(saved: Dictionary, affixes: Variant) -> Dictionary:
	var d := saved.duplicate(true)
	if affixes == null:
		(d["state"] as Dictionary).erase(ItemAffixes.KEY)
	else:
		d["state"][ItemAffixes.KEY] = affixes
	return d


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-263 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: "no"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-263 · 真实实例：正常读回、JSON 数字、改表后保留旧值")
	var db := _db()
	var inst := _real(db)
	t.check(inst != null, "找到一件能抽出固定词条的武器（%s）" % [String(inst.def.id) if inst != null else "无"])
	if inst == null:
		return
	var saved := JSON.parse_string(JSON.stringify(inst.to_dict())) as Dictionary
	t.check(saved["state"][ItemAffixes.KEY]["v"] is float, "JSON 读回：数字成了小数")
	var m := M.read(saved, db)
	t.check(m["structure"] == "ok" and not m["warns"] and (m["problems"] as Array).is_empty(), "结构好、合现行规则")
	var flat: Array = (m["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == "flat")
	t.check(flat.size() == 1 and flat[0]["compile"] == "active" and not flat[0]["old_value_kept"], "固定词条：参与编译，值合现行规则")
	var orig := ItemAffixes.rules()
	var changed := orig.duplicate(true)
	var vals: Dictionary = changed["candidates"]["flat"]["values"]
	vals["damage"] = int(vals["damage"]) + 3
	ItemAffixes.set_rules_for_test(changed)
	var m2 := M.read(saved, db)
	var f2: Array = (m2["rows"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == "flat")
	var back := M.restore(saved, db)
	ItemAffixes.set_rules_for_test(orig)
	t.check(m2["structure"] == "ok" and f2[0]["old_value_kept"] and f2[0]["rule_value"] == int(f2[0]["value"]) + 3 and f2[0]["compile"] == "active", "改表后：旧值照留、照参与编译，只标与现行规则不符（%s）" % [f2[0]])
	t.check((m2["problems"] as Array).size() == 1, "原版 problems 报一条不符（%s）" % [m2["problems"]])
	var stored: Array = (back["affixes"]["rolls"] as Array).filter(func(r: Dictionary) -> bool: return r["id"] == "flat")
	t.check(int(stored[0]["value"]) == int(f2[0]["value"]) and stored[0]["value"] is int, "原版读回：旧值保留并取整")


static func run_broken(t: TestCase) -> void:
	t.begin("MOD-263 · 结构损坏另列：未知版本、空 ID、非法值、缺列表、不是表")
	var db := _db()
	var inst := _real(db)
	var saved := inst.to_dict()
	var good: Dictionary = saved["state"][ItemAffixes.KEY]
	var cases := [
		["未知版本", {"v": 9, "rolls": []}],
		["空 ID", {"v": 1, "rolls": [{"id": "", "value": 3}]}],
		["非法值", {"v": 1, "rolls": [{"id": "flat", "value": "3"}]}],
		["缺列表", {"v": 1}],
		["不是表", [1, 2]],
	]
	for c in cases:
		var d := _with(saved, c[1])
		var m := M.read(d, db)
		var back := M.restore(d, db)
		t.check(m["structure"] == "broken" and m["warns"] and m["reason"] == ItemAffixes.malformed(c[1]), "%s：结构损坏（%s），原版会告警" % [c[0], m.get("reason", "")])
		t.check(back["uid"] == 41 and not (back["state"] as Dictionary).has(ItemAffixes.KEY) and int(back["state"]["basis"]) == 9, "%s：原版拿掉整份词条，物品、UID 与本金照留" % c[0])
	var nz := _with(saved, {"v": 1, "rolls": [{"id": "flat", "value": 0}, {"id": "mystery", "value": 2}]})
	var mz := M.read(nz, db)
	t.check(mz["structure"] == "ok" and (mz["rows"] as Array).map(func(r: Dictionary) -> String: return r["compile"]) == ["non_positive", "unknown_id"], "结构好但不参与编译：值为 0、id 不认识，分别说明")
	var none := M.read(_with(saved, null), db)
	t.check(none["structure"] == "absent" and (none["rows"] as Array).is_empty(), "没有词条：absent")
	t.check(good.has("rolls"), "原件词条没被改动")


static func run_roundtrip(t: TestCase) -> void:
	t.begin("MOD-263 · 两轮读回：UID、其余状态、有效词条值、随机流与局内号都不变")
	var db := _db()
	var inst := _real(db)
	var saved := inst.to_dict()
	var dump := JSON.stringify(saved)
	var g0 := ItemInstance._next_uid
	seed(2631)
	var want := randi()
	seed(2631)
	var one := M.restore(JSON.parse_string(JSON.stringify(saved)), db)
	var two_src := {"uid": one["uid"], "def": saved["def"], "rot": saved["rot"], "origin": saved["origin"], "seq": saved["seq"], "state": one["state"]}
	var two := M.restore(JSON.parse_string(JSON.stringify(two_src)), db)
	t.check(randi() == want, "读回不碰全局随机流")
	t.check(ItemInstance._next_uid == g0, "副本预演不抬局内号")
	t.check(one["uid"] == 41 and two["uid"] == 41, "UID 两轮都是 41")
	t.check(one["affixes"] == inst.state[ItemAffixes.KEY] and two["affixes"] == one["affixes"], "有效词条两轮一样，等于原件")
	t.check(int(two["state"]["basis"]) == 9 and (two["state"] as Dictionary).keys().size() == inst.state.keys().size(), "其余状态照留")
	t.check(JSON.stringify(saved) == dump, "预演不动原存档")
	t.check(M.read(saved, db, {K.KEY: false}) == {"on": false, "why": "set"} and M.read(saved, db, {K.KEY: 1}) == {"on": false, "why": "bad_value"}, "关 / 坏值：只给开关结果")
	var real := ItemInstance.from_dict(JSON.parse_string(dump), db)
	t.check(real.state[ItemAffixes.KEY] == one["affixes"], "原版自己读回与预演一样（单关不改原版处理）")
