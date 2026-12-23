## MOD-342（QA-Entrust-Coverage#dispatch-supply342）：材料供给统计借用调用方的物品库时，
## 统计期间锁定集合换成 hide（原语义），正常返回、零样本、开局失败后都还原成调用前的锁定集合；
## 同库同种子再开新局，搜索资格与全新库预置同样锁定一致。同一局里已经搜空的节点另列。
extends RefCounted

const PRIOR: Array[StringName] = [&"silver_ore", &"iron_ore", &"raw_salt"]
const HIDES := {
	"空": [],
	"部分重叠": [&"iron_ore", &"dense_basalt"],
	"不相交": [&"dense_basalt", &"copper_ore"],
}
const SEEDS := [1, 2]


static func _dbs() -> Array:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	return [items, enemies]


static func _chapter() -> ChapterDef:
	return ContentPaths.load_asset("chapters", "free_mode") as ChapterDef


static func _locks(items: ItemDatabase) -> Array:
	var out: Array = []
	for id in items._locked.keys():
		out.append(String(id))
	out.sort()
	return out


static func _names(ids: Array) -> Array:
	var out: Array = []
	for id in ids:
		out.append(String(id))
	out.sort()
	return out


static func _haul(ch: ChapterDef, seed_: int, items: ItemDatabase, enemies: EnemyDatabase) -> Array[StringName]:
	var s := RunState.start(ch, seed_, items, enemies)
	var got := MaterialSupplySurvey.haul_of(s)
	s.dispose()
	return got


## 六组：三种 hide × 正常 / 开局失败。锁定集合：统计前 = PRIOR，抽样中 = hide（看产出），返回后 = PRIOR
static func run_six_groups(t: TestCase) -> void:
	t.begin("MOD-342 · 空 / 部分重叠 / 不相交 hide × 正常 / 开局失败：返回后锁定集合还原成调用前")
	var db := _dbs()
	var items: ItemDatabase = db[0]
	var enemies: EnemyDatabase = db[1]
	var good := _chapter()
	var broken := ChapterDef.new()     # 没有 map_source：RunState.start 开不出
	for name in HIDES:
		var hide: Array = HIDES[name]
		for failing in [false, true]:
			var tag := "%s · %s" % [name, "开局失败" if failing else "正常"]
			items.set_locked(PRIOR)
			t.eq(_locks(items), _names(PRIOR), "%s：统计前是调用方的锁定" % tag)
			var r := MaterialSupplySurvey.survey(broken if failing else good, items, enemies, SEEDS, [], {"hide": hide})
			if failing:
				t.eq([int(r["maps"]), int(r["failed"])], [0, SEEDS.size()], "%s：每个种子都开不出" % tag)
			else:
				t.eq([int(r["maps"]), int(r["failed"])], [SEEDS.size(), 0], "%s：每个种子都开出来" % tag)
				for id in hide:
					t.eq(int(r["items"].get(String(id), 0)), 0, "%s：抽样中 hide 里的 %s 搜不到" % [tag, id])
				for id in PRIOR:
					if not hide.has(id):
						t.check(int(r["items"].get(String(id), 0)) > 0, "%s：抽样中锁定换成 hide，原锁定的 %s 照常搜得到" % [tag, id])
			t.eq(_locks(items), _names(PRIOR), "%s：返回后锁定集合 = 调用前" % tag)
			for id in hide:
				t.eq(items.is_locked(id), PRIOR.has(id), "%s：%s 的锁定跟调用前一样" % [tag, id])
	items.set_locked([])


static func run_zero_sample(t: TestCase) -> void:
	t.begin("MOD-342 · 零样本（种子为空）：不开局，也还原调用前的锁定")
	var db := _dbs()
	var items: ItemDatabase = db[0]
	for name in HIDES:
		items.set_locked(PRIOR)
		var r := MaterialSupplySurvey.survey(_chapter(), items, db[1], [], [], {"hide": HIDES[name]})
		t.eq([int(r["maps"]), int(r["failed"]), int(r["found"])], [0, 0, 0], "%s hide：零样本没有图、没有产出" % name)
		t.eq(_locks(items), _names(PRIOR), "%s hide：零样本返回后锁定 = 调用前" % name)
	items.set_locked([])
	var r2 := MaterialSupplySurvey.survey(_chapter(), items, db[1], [], [], {"hide": HIDES["部分重叠"]})
	t.eq(_locks(items), [], "调用前没锁：返回后仍然没锁（不留 hide）")
	t.eq(int(r2["maps"]), 0, "零样本")


## 统计后同库同种子开新局：资格与全新库预置同样锁定一致，原锁定件搜不出；同一局已搜空的节点另列
static func run_same_db_next_runs(t: TestCase) -> void:
	t.begin("MOD-342 · 统计后同库同种子新局：搜索资格与全新库预置同锁定一致；已搜空的节点另列")
	var ch := _chapter()
	var reused := _dbs()
	var items: ItemDatabase = reused[0]
	var enemies: EnemyDatabase = reused[1]
	var fresh := _dbs()
	var control: ItemDatabase = fresh[0]
	control.set_locked(PRIOR)
	var open_db := _dbs()
	for name in HIDES:
		for failing in [false, true]:
			var tag := "%s · %s" % [name, "开局失败" if failing else "正常"]
			items.set_locked(PRIOR)
			MaterialSupplySurvey.survey(ChapterDef.new() if failing else ch, items, enemies, SEEDS, [], {"hide": HIDES[name]})
			for seed_ in SEEDS:
				var got := _haul(ch, int(seed_), items, enemies)
				var want := _haul(ch, int(seed_), control, fresh[1])
				t.eq(_names(got), _names(want), "%s · 种子 %d：同库新局产出 = 全新库预置同锁定" % [tag, seed_])
				for id in PRIOR:
					t.check(not got.has(id), "%s · 种子 %d：原锁定的 %s 不再被搜出" % [tag, seed_, id])
	# 对照：完全不锁的全新库，原锁定件这两个种子确实搜得出（上面的「搜不出」不是碰巧）
	var all_open: Array[StringName] = []
	for seed_ in SEEDS:
		all_open.append_array(_haul(ch, int(seed_), open_db[0], open_db[1]))
	for id in PRIOR:
		t.check(all_open.has(id), "对照：不锁时 %s 搜得出" % id)
	# 另列：同一局里第二遍扫，节点已经搜空，不论锁定都拿不到东西 —— 不能拿来比资格
	var s := RunState.start(ch, 1, items, enemies)
	var first := MaterialSupplySurvey.haul_of(s)
	var second := MaterialSupplySurvey.haul_of(s)
	s.dispose()
	t.check(not first.is_empty(), "同局第一遍有产出")
	t.eq(second.size(), 0, "同局第二遍：节点已搜空，产出 0（与锁定无关，单列）")
	items.set_locked([])
	control.set_locked([])
