extends RefCounted
## MOD-387：成就说明与实际解锁对象的双向核对。真实成就表 × 物品 / 章节 / 难度反查；自造副本测一项解锁多类、多成就同键、
## 无消费者、无授予来源、空键、缺局外、同名异 ID；「全部解锁」开关前后名单与中英文名称，复原后局外记录不变。不调 check。

const K := preload("res://core/run/mod_387/mod387_keys.gd")
const X := preload("res://core/run/mod_387/mod387_index.gd")


static func _real(meta: MetaState) -> Achievements:
	var a := Achievements.new()
	a.meta = meta
	a.defs = GameFlow.load_achievements()
	var db := ItemDatabase.new()
	db.load_dir()
	a.items = db
	a.chapters = GameFlow.load_chapters()
	a.difficulties = GameFlow.load_difficulties()
	return a


static func _ach(id: String, grants: Array) -> AchievementDef:
	var d := AchievementDef.new()
	d.id = StringName(id)
	d.display_name = id
	for g in grants:
		d.grants.append(StringName(g))
	return d


static func _chapter(id: String, key: String, name: String) -> ChapterDef:
	var c := ChapterDef.new()
	c.id = StringName(id)
	c.display_name = name
	c.requires_unlock = StringName(key)
	return c


static func _diff(id: String, key: String, name: String) -> DifficultyDef:
	var d := DifficultyDef.new()
	d.id = StringName(id)
	d.display_name = name
	d.requires_unlock = StringName(key)
	return d


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-387 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var a := Achievements.new()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(X.detail(a, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(bool(X.detail(a)["on"]), "缺键：给索引")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-387 · 真实成就表：每个键的授予者、消费者、名称条数与原 unlock_names 同，锁着的物品与 locked_item_ids 同")
	var meta := MetaState.new()
	var a := _real(meta)
	var idx := X.build(a)
	t.check((idx["rows"] as Array).size() > 0, "真实内容有解锁键（%d 个）" % (idx["rows"] as Array).size())
	var ok := true
	var bad: Array = []
	var locked_mine: Array = []
	for r in idx["rows"]:
		var row: Dictionary = r
		var n: int = (row["items"] as Array).size() + (row["chapters"] as Array).size() + (row["difficulties"] as Array).size()
		var first_ok: bool = row["first"] == ("" if (row["granters"] as Array).is_empty() else String(row["granters"][0]))
		if (row["zh"] as Array).size() != n or (row["en"] as Array).size() != n or not first_ok or row["zh"] != Array(a.unlock_names(StringName(row["key"]))):
			ok = false
			bad.append(row["key"])
		if not bool(row["granted"]):
			locked_mine.append_array(row["items"])
	t.check(ok, "每个键：名称条数 = 消费者数，原 granting = 第一枚授予者，中文名单与原 unlock_names 同（不符：%s）" % str(bad))
	locked_mine.sort()
	t.eq(locked_mine, idx["locked"], "新档：没授予的键下的物品 = 原 locked_item_ids")
	t.check(idx["locked"] != [], "新档有锁着的物品")
	t.eq([idx["issues"]["empty_key"], idx["no_meta"]], [[], false], "真实成就没有空键，局外在")
	t.eq([idx["issues"]["multi_granter"], idx["issues"]["no_consumer"], idx["issues"]["same_name"]], [[], [], []], "真实内容：没有多成就同键、无消费者、同名")
	t.eq((idx["issues"]["no_granter"] as Array).size(), 13, "13 个键不由成就给（进阶 2～12、两个序章）")
	t.eq(idx["issues"]["no_source"], [], "这 13 个都由通关章节或赢下难度的 grants_unlock 给，两种来源都没有的键为 0")
	t.check(not (X.row_of(idx, "ascension_3")["other"] as Array).is_empty(), "ascension_3 的来源：%s" % str(X.row_of(idx, "ascension_3")["other"]))
	var k0: Dictionary = (idx["rows"] as Array).filter(func(r: Dictionary) -> bool: return not (r["granters"] as Array).is_empty() and not (r["items"] as Array).is_empty()).front()
	meta.grant_unlock(StringName(k0["key"]))
	var after := X.build(a)
	var r1 := X.row_of(after, k0["key"])
	t.eq([r1["granted"], r1["unlocked"], r1["locked_items"]], [true, true, []], "授予一个键后：已获、算解锁、它的物品不再锁")
	t.check(not (after["locked"] as Array).any(func(i: String) -> bool: return (k0["items"] as Array).has(i)), "原 locked_item_ids 里也没有它的物品")


static func run_unlock_all(t: TestCase) -> void:
	t.begin("MOD-387 · 「全部解锁」开关前后：名单、中英文名称，复原后局外记录与语言都不变")
	var meta := MetaState.new()
	meta.complete_achievement(&"x_probe")
	var a := _real(meta)
	var before := X.snapshot(meta)
	var c := X.compare_unlock_all(a)
	t.check(c["meta_same"] and c["flag_restored"] and c["lang_restored"], "局外、开关、语言都复原")
	t.eq(X.snapshot(meta), before, "永久记录不变")
	t.eq(c["on"]["locked"], [], "开着：没有锁着的物品")
	t.check((c["off"]["locked"] as Array).size() > 0 and (c["opened"] as Array).size() > 0, "关着有锁；开关打开后开出的键 %d 个" % (c["opened"] as Array).size())
	var same_names := true
	for r in c["off"]["rows"]:
		var o := X.row_of(c["on"], (r as Dictionary)["key"])
		if o["zh"] != (r as Dictionary)["zh"] or o["en"] != (r as Dictionary)["en"]:
			same_names = false
	t.check(same_names, "开关不改名单：中英文名称两次相同")
	var some: Dictionary = (c["off"]["rows"] as Array).filter(func(r: Dictionary) -> bool: return not (r["zh"] as Array).is_empty()).front()
	t.check(some["zh"] != some["en"], "中英文名称不同（%s / %s）" % [str(some["zh"]), str(some["en"])])
	var empty := Achievements.new()
	empty.unlock_all = true
	t.check(empty.unlocked(&"anything") and X.compare_unlock_all(empty)["flag_restored"], "缺局外：开关开着都算解锁，开关复原")


static func run_built(t: TestCase) -> void:
	t.begin("MOD-387 · 自造副本：一项解锁多类、多成就同键、无消费者、无授予来源、空键、缺局外、同名异 ID")
	var meta := MetaState.new()
	var a := Achievements.new()
	a.meta = meta
	a.defs = [_ach("a1", ["k_multi", "k_orphan", ""]), _ach("a2", ["k_multi"]), _ach("a3", ["k_twin"])] as Array[AchievementDef]
	var real := ItemDatabase.new()
	real.load_dir()
	var db := ItemDatabase.new()
	var src: ItemDef = real.get_def(&"longsword")
	var it: ItemDef = src.duplicate()
	it.id = &"m387_blade"
	it.requires_unlock = &"k_multi"
	t.check(db.register(it), "替身物品登记进独立道具库")
	a.items = db
	a.chapters = [_chapter("c1", "k_multi", "旧城"), _chapter("c2", "k_nobody", "荒原"), _chapter("c3", "k_twin", "同名"), _chapter("c4", "k_twin", "同名")] as Array[ChapterDef]
	a.difficulties = [_diff("d1", "k_multi", "苦战")] as Array[DifficultyDef]
	var idx := X.build(a)
	var m := X.row_of(idx, "k_multi")
	t.eq([m["granters"], m["first"], m["items"], m["chapters"], m["difficulties"]], [["a1", "a2"], "a1", ["m387_blade"], ["c1"], ["d1"]], "一键开三类：物品、章节、难度；两枚成就都给，原 granting 取第一枚")
	t.eq((m["zh"] as Array).size(), 3, "中文名单三条")
	t.eq(idx["issues"]["multi_granter"], ["k_multi"], "多成就同键：单列")
	t.eq(idx["issues"]["no_consumer"], ["", "k_orphan"], "无消费者：空键与 k_orphan")
	t.eq([idx["issues"]["no_granter"], idx["issues"]["no_source"]], [["k_nobody"], ["k_nobody"]], "无授予来源：k_nobody 两种来源都没有（荒原永远开不了）")
	t.eq(idx["issues"]["empty_key"], [["a1"]], "空键：a1 的 grants 里有一条空")
	t.eq(idx["issues"]["same_name"], [["k_twin", "zh", X.row_of(idx, "k_twin")["zh"][0]], ["k_twin", "en", X.row_of(idx, "k_twin")["en"][0]]], "同名异 ID：c3、c4 名字相同，中英文都撞")
	t.eq(idx["locked"], ["m387_blade"], "新档：替身物品锁着")
	t.check(a.unlocked(&""), "空键本身算解锁（原规则：空 = 不需要解锁）")
	meta.grant_unlock(&"")
	t.eq(meta.unlocks, [] as Array[StringName], "授予空键被原实现拒绝，局外不记")
	a.meta = null
	var nm := X.build(a)
	t.eq([nm["no_meta"], X.row_of(nm, "k_multi")["granted"], X.row_of(nm, "k_multi")["unlocked"], nm["locked"]], [true, false, false, ["m387_blade"]], "缺局外：都没获、都不算解锁")
	t.eq(X.snapshot(meta), {"unlocks": [], "achievements": {}}, "自造副本：局外没被改")
