## 466 契约难度（PACT-RULES）：九条选项、点数与奖励档、计分插值、旧进阶对照
extends RefCounted

const SKIP := ["id", "display_name", "display_names", "description", "descriptions", "challenge", "challenges",
	"requires_unlock", "grants_unlock", "pact", "points"]


static func _rules_of(d: DifficultyDef) -> Dictionary:
	var out := ResourceSnapshot.dump(d)
	for k in SKIP:
		out.erase(k)
	return out


## 去掉卡片改过的侵蚀第三级（第 2 层起多扣 1 点体力）
static func _without_rank3(d: DifficultyDef) -> DifficultyDef:
	var c := d.duplicate(true) as DifficultyDef
	for m in c.mechanics:
		if m is ErosionMechanic:
			var em := m as ErosionMechanic
			for i in range(em.effects.size() - 1, -1, -1):
				if em.effects[i] is ErodeSpendVitality and em.effects[i].from_depth == 2:
					em.effects.remove_at(i)
	return c


static func run_options(t: TestCase) -> void:
	t.begin("466 · 九条选项按铜板顺序，全开 36 点")
	var ids: Array[String] = []
	var total := 0
	for o in Pact.options():
		ids.append(String(o.id))
		total += o.points_at(o.max_rank())
		for rk in o.ranks:
			t.check(rk.fields != null and rk.points >= 1, "%s：每级有点数和规则" % o.id)
			t.check(Pact.rank_text(rk) != "" and not Pact.rank_text(rk).contains("{"), "%s：每级一句话、占位都填上（%s）" % [o.id, Pact.rank_text(rk)])
			t.check(not Pact.rank_text(rk, "en").contains("{"), "%s：英文占位也填上" % o.id)
	t.eq(ids, ["vigor", "gear", "advanced", "erosion", "rest", "no_paid_exit", "intel", "hunter", "boss"], "体魄、精良装备、强种混入、侵蚀、休整稀少、付费撤离关闭、敌情不明、猎手、首领")
	t.eq(total, 36, "全开 36 点")
	t.eq(Pact.describe("vigor", 5), "所有敌人生命、耐力 +50%", "体魄写累计加成")
	t.eq(Pact.describe("vigor", 0), "", "0 级没有说明")
	t.eq(Pact.describe("boss", 1), "首领生命 +25%、速度 +20%", "别的选项写那一级的话")


static func run_clean_points_tier(t: TestCase) -> void:
	t.begin("466 · 选择的整理、点数、奖励档、计分")
	t.eq(Pact.clean({&"vigor": 3, "gear": 0, "nope": 2, "boss": 9, "intel": 1.0}), {"vigor": 3, "boss": 3, "intel": 1}, "键统一 String、丢未知、0 级去掉、级数夹到最高")
	t.eq(Pact.clean(null), {}, "不是字典给空")
	t.eq(Pact.points({"intel": 2, "boss": 2}), 6, "敌情 2+1、首领 1+2")
	var tiers: Array[int] = []
	for p in [0, 1, 2, 13, 14, 32, 34, 35, 36]:
		tiers.append(Pact.tier(p))
	t.eq(tiers, [0, 0, 1, 5, 6, 12, 12, 13, 13] as Array[int], "门槛台阶，32 点后每 3 点一档")
	t.eq([Pact.threshold(6), Pact.threshold(12), Pact.threshold(13)], [14, 32, 35], "门槛点数")
	var want := {0: 1.0, 14: 1.5, 15: 1.525, 32: 1.9, 36: 2.02}
	for p in want:
		t.check(absf(Pact.score_mult(p) - want[p]) < 0.0001, "计分插值：%d 点 = %s（实际 %s）" % [p, want[p], Pact.score_mult(p)])
	t.eq(Pact.compose({}).id, &"normal", "全 0 = 普通")
	t.eq(Pact.compose({"vigor": 0}).id, &"normal", "0 级等于没选")
	var d := Pact.compose({"vigor": 2, "intel": 2})
	t.eq([d.id, d.points, d.level, d.pact, d.enemy_hp_percent, d.intel_range], [&"pact", 5, 2, {"vigor": 2, "intel": 2}, 20, 1], "拼出来：id、点数、档、选择、累计、取更严")
	t.eq(d.held_floor_percent, 30, "掉落按奖励档（第 2 档 30%）")


static func run_legacy_parity(t: TestCase) -> void:
	t.begin("466 · 旧进阶 0～12 换成选择后规则逐项相等（进阶九起只差侵蚀第三级）")
	var pts: Array[int] = []
	for n in 13:
		var sel := Pact.legacy(n)
		pts.append(Pact.points(sel))
		var old := ContentPaths.load_asset("difficulties", "normal" if n == 0 else "ascension_%d" % n) as DifficultyDef
		var got := Pact.compose(sel)
		t.check(old != null, "旧难度 %d 在" % n)
		if old == null:
			continue
		t.eq(Pact.legacy_of(sel), n, "%d：认得回旧档" % n)
		var mine := _without_rank3(got) if n >= 9 else got
		t.eq(_rules_of(mine), _rules_of(old), "进阶 %d：规则字段逐项相等" % n)
		if n >= 9:
			t.check(_rules_of(got) != _rules_of(old), "进阶 %d：侵蚀第三级确实多了一条" % n)
	t.eq(pts, [0, 2, 4, 7, 9, 12, 14, 16, 20, 23, 26, 29, 32] as Array[int], "旧档点数")
	t.eq(Pact.legacy(99), Pact.legacy(12), "超出夹到十二")


static func run_each_rank_alone(t: TestCase) -> void:
	t.begin("466 · 每条选项的每一级单开都改了规则")
	var normal := _rules_of(DifficultyDef.new())
	for o in Pact.options():
		var prev := normal
		for r in range(1, o.max_rank() + 1):
			var d := Pact.compose({String(o.id): r})
			var now := _rules_of(d)
			for k in ["level", "search_floors", "held_floor_percent", "elite_rarity"]:
				now.erase(k)
			t.check(now != prev, "%s 第 %d 级有效果" % [o.id, r])
			prev = now


static func _v10(unlocks: Array, last: int, ach: Dictionary = {}) -> Dictionary:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/meta_v10.json"))
	var ids: Array = (d.get("unlocks", []) as Array).filter(func(s: Variant) -> bool: return not String(s).begins_with("ascension_"))
	ids.append_array(unlocks)
	d["unlocks"] = ids
	var flags: Dictionary = d.get("flags", {})
	flags.erase("last_difficulty")
	if last >= 0:
		flags["last_difficulty"] = last
	d["flags"] = flags
	d["achievements"] = ach
	return d


static func run_save_migration(t: TestCase) -> void:
	t.begin("466 · 旧存档 v10 → v11：没开过进阶、开到五、开到十二；再读不重复迁移")
	var db := ItemDatabase.new()
	db.load_dir()
	# 没开过进阶
	var none := MetaSave.from_text(JSON.stringify(_v10([], -1)), db)
	t.not_null(none, "没开过进阶的档读得回来")
	if none != null:
		t.check(not none.has_unlock(Pact.UNLOCK), "没开过进阶：铜板不开")
		t.eq([none.pact_best, none.last_pact], [0, {}], "没有最高点数、没有上次选择")
	# 拿过「满载而归」但还没在进阶一撤离过
	var hauled := MetaSave.from_text(JSON.stringify(_v10([], 0, {"big_haul": 1})), db)
	t.check(hauled != null and hauled.has_unlock(Pact.UNLOCK) and hauled.pact_best == 0, "满载而归：铜板开、最高 0 点")
	# 开到进阶五，上回选的进阶五
	var a5: Array = []
	for n in range(1, 6):
		a5.append("ascension_%d" % n)
	var five := MetaSave.from_text(JSON.stringify(_v10(a5, 5)), db)
	t.not_null(five, "开到进阶五的档读得回来")
	if five != null:
		t.check(five.has_unlock(Pact.UNLOCK), "铜板开")
		t.eq(five.pact_best, 9, "第五档是在进阶四撤离后开的：最高 9 点")
		t.eq(five.last_pact, Pact.legacy(5), "上回选择 = 进阶五那一套")
		t.eq(Pact.points(five.last_pact), 12, "12 点")
		t.check(not five.flags.has("last_difficulty"), "旧旗标去掉")
		t.check(five.has_unlock(&"ascension_5"), "旧解锁 id 留着不删")
		# 再存再读：不重复迁移，字段不变
		var again := MetaSave.from_text(MetaSave.to_text(five), db)
		t.check(again != null and again.pact_best == 9 and again.last_pact == five.last_pact, "再读一次不变")
	# 开到进阶十二
	var a12: Array = []
	for n in range(1, 13):
		a12.append("ascension_%d" % n)
	var twelve := MetaSave.from_text(JSON.stringify(_v10(a12, 12)), db)
	t.not_null(twelve, "开到进阶十二的档读得回来")
	if twelve != null:
		t.eq([twelve.pact_best, Pact.points(twelve.last_pact)], [29, 32], "最高 29 点（进阶十一撤离）、上回 32 点")
	# 升过一次的字典再过一遍迁移链：版本已到顶，什么都不做
	var up := MetaMigrations.upgrade(_v10(a5, 5))
	t.eq(MetaMigrations.upgrade(up), up, "v11 不再迁移")


static func run_locked(t: TestCase) -> void:
	t.begin("466 · 契约难度要铜板开着")
	t.eq(Pact.compose({"vigor": 1}).requires_unlock, Pact.UNLOCK, "拼出来的难度要 pact_open")
	t.eq(Pact.compose({}).requires_unlock, &"", "全 0 = 普通，一直可选")
