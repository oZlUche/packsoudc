## MOD-199：续玩后普通敌人与首领的难度倍率四项一起找回（GameFlow._adopt → scaling_restore；本局快照存在模块存档里）。
## 真实 free_mode 种子 4242 出发 → 存 → 两轮新 GameFlow.continue_run。
extends RefCounted

const A := preload("res://tests/run/test_mod_171_scaling.gd")
const S := preload("res://tests/run/flow_support.gd")
const C := preload("res://core/run/mod_171/mod171_config.gd")
const PREFIX := "mod199_"


static func _content() -> TestSupport.Content:
	var c := TestSupport.load_content("free_mode", ["events", "characters", "difficulties"])
	preload("res://tests/run/p04_formal.gd").hold_later_enemies(c.enemies)     # 固定种子：后来才进池的敌人先拿掉
	return c


static func _begin(c: TestSupport.Content, tag: String, d: DifficultyDef, sw: Dictionary = {}, ch: ChapterDef = null) -> GameFlow:
	var f := S.flow(c, PREFIX + tag)
	S.pass_tutorials(f)
	f.difficulties.append(d)
	if not sw.is_empty():
		f.scaling_switch = func(k: String) -> Variant: return sw.get(k, null)
	var chapter := ch if ch != null else c.chapter
	var chars := f.characters_for(c.chapter)
	f.begin(chapter, null, 4242, [] as Array[int], chars[0] if not chars.is_empty() else null, [], d)
	return f


static func _load(c: TestSupport.Content, tag: String, d: DifficultyDef, sw: Dictionary = {}) -> GameFlow:
	var g := S.flow(c, PREFIX + tag, 10000.0, null, true)
	g.difficulties.append(d)
	if not sw.is_empty():
		g.scaling_switch = func(k: String) -> Variant: return sw.get(k, null)
	g.continue_run()
	return g


static func _four(r: RunState) -> Array:
	return [r.events.enemy_hp_mult, r.events.enemy_stamina_mult, r.events.boss_hp_mult, r.events.boss_speed_mult]


static func _near(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not is_equal_approx(float(a[i]), float(b[i])):
			return false
	return true


## 核心与普通战：图上倍率、开打输入倍率、编译生命
static func _read(r: RunState) -> Dictionary:
	var core := A._first(r, &"core")
	var fight := A._first(r, &"battle")
	var real_core := A._real_input(r, core)
	var real_fight := A._real_input(r, fight)
	return {"map_core": float(core.content.get(EnemyKit.HP_MULT, 1.0)), "core_hp": float(real_core.get(EnemyKit.HP_MULT, 1.0)),
		"core_speed": float(real_core.get(EnemyKit.SPEED_MULT, 1.0)), "core_spec": int(Mod171Scaling.stats_of(r, real_core).get("spec_max_hp", 0)),
		"fight_spec": int(Mod171Scaling.stats_of(r, real_fight).get("spec_max_hp", 0))}


static func run_two_resumes(t: TestCase) -> void:
	t.begin("MOD-199 · 新局与两轮真实续玩：普通 1.5 / 1.3，首领 1.4 / 1.25，核心 2.1，编译 5040000，普通战 2156250")
	var c := _content()
	var d := A._diff()
	var f := _begin(c, "two", d)
	t.not_null(f.run, "出发")
	if f.run == null:
		return
	t.check(_near(_four(f.run), [1.5, 1.3, 1.4, 1.25]), "新局四项输入 %s" % [_four(f.run)])
	t.check(f.run.modules_saved.has(GameFlow.SCALING_KEY), "新局冻下本局快照")
	var r0 := _read(f.run)
	t.check(is_equal_approx(r0["map_core"], 2.1), "新局图上核心 2.1")
	t.check(f.save(), "存局内档")
	for i in 2:
		var g := _load(c, "two", d)
		t.not_null(g.run, "第 %d 轮续玩" % (i + 1))
		if g.run == null:
			return
		t.check(_near(_four(g.run), [1.5, 1.3, 1.4, 1.25]), "第 %d 轮续玩四项 %s" % [i + 1, _four(g.run)])
		var r := _read(g.run)
		t.check(is_equal_approx(r["map_core"], 2.1), "第 %d 轮图上核心 2.1" % (i + 1))
		t.check(is_equal_approx(r["core_hp"], 2.1), "第 %d 轮核心开打输入 2.1（%.2f）" % [i + 1, r["core_hp"]])
		t.check(is_equal_approx(r["core_speed"], 1.25), "第 %d 轮核心开打速度 1.25" % (i + 1))
		t.eq([r["core_spec"], r["fight_spec"]], [5040000, 2156250], "第 %d 轮编译：核心 5040000，普通战 2156250" % (i + 1))
		t.eq([r["core_spec"], r["fight_spec"]], [r0["core_spec"], r0["fight_spec"]], "第 %d 轮编译与新局一致" % (i + 1))
		t.check(g.save(), "第 %d 轮再存" % (i + 1))
	S.cleanup(PREFIX + "two")


static func run_no_stack(t: TestCase) -> void:
	t.begin("MOD-199 · 二次恢复不叠乘：同一局连调三次，图上与输入不变")
	var c := _content()
	var d := A._diff()
	var f := _begin(c, "stack", d)
	if f.run == null:
		t.fail("出发")
		return
	var before := _read(f.run)
	for i in 3:
		var r := f.scaling_restore(f.run)
		t.check(bool(r.get("ok", false)), "第 %d 次恢复 ok" % (i + 1))
	t.check(_near(_four(f.run), [1.5, 1.3, 1.4, 1.25]), "四项不叠")
	var after := _read(f.run)
	t.eq([after["map_core"], after["core_spec"], after["fight_spec"]], [before["map_core"], before["core_spec"], before["fight_spec"]], "图上与编译不叠")
	S.cleanup(PREFIX + "stack")


static func run_boss_off(t: TestCase) -> void:
	t.begin("MOD-199 · 关首领额外生命：保留普通 1.5，核心只吃普通；续玩沿用本局快照（设置后改也不变）")
	var c := _content()
	var d := A._diff()
	var f := _begin(c, "off", d, {C.BOSS_HP: false})
	if f.run == null:
		t.fail("出发")
		return
	t.check(_near(_four(f.run), [1.5, 1.3, 1.0, 1.25]), "新局：首领生命 1，其他照难度 %s" % [_four(f.run)])
	var r0 := _read(f.run)
	t.check(is_equal_approx(r0["map_core"], 1.5), "图上核心 1.5（%.2f）" % r0["map_core"])
	t.check(is_equal_approx(r0["core_hp"], 1.5), "核心开打 1.5")
	t.eq(r0["fight_spec"], 2156250, "普通战不受影响")
	t.check(f.save(), "存")
	for i in 2:
		var g := _load(c, "off", d, {C.BOSS_HP: true})
		if g.run == null:
			t.fail("续玩")
			return
		t.check(_near(_four(g.run), [1.5, 1.3, 1.0, 1.25]), "第 %d 轮续玩沿用快照 %s" % [i + 1, _four(g.run)])
		var r := _read(g.run)
		t.check(is_equal_approx(r["map_core"], 1.5) and is_equal_approx(r["core_hp"], 1.5), "第 %d 轮核心图上与开打 1.5" % (i + 1))
		t.check(g.save(), "第 %d 轮再存" % (i + 1))
	S.cleanup(PREFIX + "off")


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-199 · 旧档没有快照：续玩按当时设置补一份，四项照样找回")
	var c := _content()
	var d := A._diff()
	var f := _begin(c, "old", d)
	if f.run == null:
		t.fail("出发")
		return
	f.run.modules_saved.erase(GameFlow.SCALING_KEY)
	t.check(f.save(), "存（去掉快照）")
	var g := _load(c, "old", d)
	if g.run == null:
		t.fail("续玩")
		return
	t.check(_near(_four(g.run), [1.5, 1.3, 1.4, 1.25]), "旧档续玩四项 %s" % [_four(g.run)])
	t.check(g.run.modules_saved.has(GameFlow.SCALING_KEY), "补上快照")
	t.check(is_equal_approx(_read(g.run)["core_hp"], 2.1), "核心开打 2.1")
	S.cleanup(PREFIX + "old")


static func run_profile(t: TestCase) -> void:
	t.begin("MOD-199 · 章节例外：带档案的章四项都是 1，续玩后也是")
	var c := _content()
	var d := A._diff()
	var f := _begin(c, "profile", d)
	if f.run == null:
		t.fail("出发")
		return
	var ch := f.run.chapter.duplicate() as ChapterDef
	ch.profile = &"mod199_profile"
	f.run.chapter = ch
	f.run.modules_saved.erase(GameFlow.SCALING_KEY)
	f.scaling_restore(f.run)
	t.check(_near(_four(f.run), [1.0, 1.0, 1.0, 1.0]), "带档案的章：四项 1 %s" % [_four(f.run)])
	t.eq([f.run.events.enemy_hp_mult, f.run.events.enemy_stamina_mult], [f.run.enemy_hp_mult(), f.run.enemy_stamina_mult()], "与原两项一致")
	t.eq([f.run.events.boss_hp_mult, f.run.events.boss_speed_mult], [f.run.boss_hp_mult(), f.run.boss_speed_mult()], "与原首领两项一致")
	S.cleanup(PREFIX + "profile")


static func run_single_and_combo(t: TestCase) -> void:
	t.begin("MOD-199 · 单关与组合关：各项只停自己那一项，续玩一致")
	var c := _content()
	var d := A._diff()
	var cases := [
		[{C.HP: false}, [1.0, 1.3, 1.4, 1.25], 1.4],
		[{C.STAMINA: false}, [1.5, 1.0, 1.4, 1.25], 2.1],
		[{C.BOSS_SPEED: false}, [1.5, 1.3, 1.4, 1.0], 2.1],
		[{C.HP: false, C.BOSS_HP: false}, [1.0, 1.3, 1.0, 1.25], 1.0],
		[{C.BOSS_HP: "x", C.STAMINA: false}, [1.5, 1.0, 1.0, 1.25], 1.5],
	]
	var i := 0
	for row in cases:
		i += 1
		var tag := "combo%d" % i
		var f := _begin(c, tag, d, row[0])
		if f.run == null:
			t.fail("出发 %s" % [row[0]])
			continue
		t.check(_near(_four(f.run), row[1]), "%s 新局 %s" % [row[0], _four(f.run)])
		t.check(is_equal_approx(_read(f.run)["core_hp"], float(row[2])), "%s 核心开打 %.2f" % [row[0], row[2]])
		f.save()
		var g := _load(c, tag, d)
		t.check(g.run != null and _near(_four(g.run), row[1]), "%s 续玩一致" % [row[0]])
		if g.run != null:
			t.check(is_equal_approx(_read(g.run)["core_hp"], float(row[2])), "%s 续玩核心开打" % [row[0]])
		S.cleanup(PREFIX + tag)
