## MOD-17 马库斯实战协防 / 军功牌换位预测两个开关（[Mod17Config] [Mod17Guard] [Mod17Honor] [Mod17Run]）。
## 本版（L1-20）只有协防服务：协防用真服务、真受击、真编译、真存读核；预测服务不在 → 只在本文件用可计数替身核路由与清旧预测，
## 真预测在 L1-21 独立副本另跑探针（证据 .gd.txt）。替身结果不当作真实同局通过。
extends RefCounted

const GR := preload("res://tests/run/test_p07_marcus_guard_run.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")
const S := preload("res://core/run/p07/p07_marcus_guard_run.gd")


## 可计数的协防替身
class GuardStub extends RefCounted:
	var calls: Array = []
	var flag := false

	func start(_run: RunState, trial: bool, tutorial: bool) -> void:
		calls.append("start:%s" % trial)
		flag = trial and not tutorial

	func active(_run: RunState) -> bool:
		calls.append("active")
		return flag

	func attach(_run: RunState, _spec: CombatantSpec) -> void:
		calls.append("attach")

	func view_of(_spec: CombatantSpec) -> Dictionary:
		calls.append("view_of")
		return {"on": flag, "value": 7, "off_value": 5, "pick": {}, "off": {}}


## 可计数的预测替身：服务（begin）与现场（fresh / predict / line / last）
class HonorSession extends RefCounted:
	var calls: Array
	var last: Dictionary = {}
	var stale := false
	var origin := Vector2i(3, 2)

	func fresh() -> bool:
		calls.append("fresh")
		return not stale

	func predict(at: Vector2i, _lang: String) -> Dictionary:
		calls.append("predict")
		last = {}
		if stale or at == origin:
			return {}
		last = {"ok": true, "at": at}
		return last

	func line(_c: Dictionary) -> String:
		calls.append("line")
		return "" if last.is_empty() else "at %s" % last["at"]


class HonorStub extends RefCounted:
	var calls: Array = []

	func begin(_run: RunState, uid: int, _on: bool) -> Object:
		calls.append("begin")
		if uid != 9:
			return null
		var s := HonorSession.new()
		s.calls = calls
		return s


static func _chars() -> Dictionary:
	var c := TestSupport.load_content("free_mode", ["characters"])
	var out := {}
	for ch in c.characters:
		out[ch.id] = ch
	return out


## 真局：马库斯（或 [param who]），包里 [param shields] 面圆盾；协防按 [param cfg] 出发时定
static func _run(seed_: int, who: CharacterDef, cfg: Mod17Config, shields: int, tutorial := false) -> RunState:
	var run := G._start(seed_)
	if run == null:
		return null
	run.character = who
	Mod17Run.stamp(run, cfg)
	Mod17Guard.start(run, cfg, tutorial)
	for i in shields:
		run.board.try_add(ItemInstance.create(run.items.get_def(&"round_shield")), true)
	return run


static func _block(run: RunState) -> Array:
	var rt := CombatantRuntime.from_spec(run.compile_player(), 0)
	return [rt.stat_int(BattleStats.BLOCK), rt.block_rule.is_valid()]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-17 · 两键：本版（L1-20）协防在、预测不在；清单写服务文件、旧设置键、存档归属")
	t.eq([Mod17Keys.present(Mod17Keys.GUARD), Mod17Keys.present(Mod17Keys.HONOR)], [true, false], "L1-20：协防在、预测不在")
	t.check(Mod17Keys.service(Mod17Keys.GUARD) == S and Mod17Keys.service(Mod17Keys.HONOR) == null, "协防服务 = L1-20 脚本本身；预测取不到（不报错）")
	var inv := Mod17Keys.inventory()
	t.eq([inv.size(), inv[0]["legacy"], inv[1]["legacy"], inv[0]["default"], inv[1]["default"]], [2, "marcus_guard", "honor_preview", false, false], "两行；旧键对应；原默认都关")


static func run_config(t: TestCase) -> void:
	t.begin("MOD-17 · 配置：未配置沿用旧设置（原默认关）；写了取键；坏值只停本项（沿用旧值、记 invalid）；不在 = absent；未知键原样留")
	var have := {Mod17Keys.HONOR: true}
	var c := Mod17Config.from({}, {}, have)
	t.eq([c.on(Mod17Keys.GUARD), c.on(Mod17Keys.HONOR), c.reasons[Mod17Keys.GUARD]], [false, false, "disabled"], "什么都没写：两项原默认关")
	c = Mod17Config.from({}, {"marcus_guard": true, "honor_preview": true}, have)
	t.eq([c.on(Mod17Keys.GUARD), c.on(Mod17Keys.HONOR), c.sources[Mod17Keys.GUARD]], [true, true, "legacy"], "旧设置开：沿用，来源 legacy")
	c = Mod17Config.from({"combat.marcus_guard": false, "items.honor_preview": "yes", "x": 1}, {"marcus_guard": true, "honor_preview": true}, have)
	t.eq([c.on(Mod17Keys.GUARD), c.reasons[Mod17Keys.GUARD]], [false, "disabled"], "写 false 压过旧设置")
	t.eq([c.on(Mod17Keys.HONOR), c.sources[Mod17Keys.HONOR], c.reasons[Mod17Keys.HONOR]], [true, "invalid", "invalid"], "坏值：沿用旧值开、记 invalid，只这一项")
	t.eq(c.unknown, {"x": 1}, "未知键原样留")
	c = Mod17Config.pick(true, true)
	t.eq([c.on(Mod17Keys.GUARD), c.on(Mod17Keys.HONOR), c.reasons[Mod17Keys.HONOR]], [true, false, "absent"], "真实 L1-20：预测不在 → 只这一项 absent，协防照开")
	c = Mod17Config.pick(true, true, {Mod17Keys.GUARD: false, Mod17Keys.HONOR: true})
	t.eq([c.on(Mod17Keys.GUARD), c.reasons[Mod17Keys.GUARD], c.on(Mod17Keys.HONOR)], [false, "absent", true], "缺协防服务：只协防 absent，预测照开")
	var back := Mod17Config.from_dict(JSON.parse_string(JSON.stringify(Mod17Config.pick(true, false).to_dict())))
	t.eq([back.on(Mod17Keys.GUARD), back.configured[Mod17Keys.HONOR]], [true, false], "JSON 来回原样")
	t.eq(Mod17Config.from({}).query(&"nope")["reason"], "unknown", "不认得的键：unknown")


static func run_guard_scope(t: TestCase) -> void:
	t.begin("MOD-17 A1 · 资格：开着只有马库斯本人、非教程章；关着、布鲁图斯、教程都是原规则 5；改信前后不变；出发后改配置这一趟不变")
	var ch := _chars()
	var on := Mod17Config.pick(true, false)
	var off := Mod17Config.pick(false, false)
	var rows := [["马库斯 开", ch[&"marcus"], on, false, [7, true], true], ["马库斯 关", ch[&"marcus"], off, false, [5, false], false],
		["马库斯 开 教程章", ch[&"marcus"], on, true, [5, false], false], ["布鲁图斯 开", ch[&"brutus"], on, false, [5, false], false]]
	for r in rows:
		var one := _run(91, r[1], r[2], 2, r[3])
		if one == null:
			t.check(false, "开局")
			return
		t.eq([_block(one), Mod17Guard.active(one)], [r[4], r[5]], "%s：格挡 %d、%s" % [r[0], r[4][0], "有协防" if r[5] else "原规则"])
	var run := _run(92, ch[&"marcus"], on, 2)
	run.selected_faith = &"brute"
	t.eq(_block(run), [7, true], "改信（选了蛮神）后：仍 7（只看角色）")
	run.selected_faith = &""
	Mod17Run.stamp(run, off)
	t.eq([_block(run), Mod17Guard.active(run)], [[7, true], true], "出发后配置改成关：这一趟仍 7（出发时定）")
	var enemy := GR._def([GR._shield(2, 5.0), GR._shield(3, 5.0)], false)
	t.check(not Mod17Guard.attach(RunState.new(), enemy) and not enemy.block_rule.is_valid(), "敌人 / 没出发的局：不挂")


static func run_guard_same_group(t: TestCase) -> void:
	t.begin("MOD-17 A1 · 同一盾组比预览与实战：主盾全额 + 副盾之和 40%、与独立来源取高、平手归独立；撤副盾、加回、无盾、重复编译只记一个有效来源")
	var ch := _chars()
	var run := _run(93, ch[&"marcus"], Mod17Config.pick(true, false), 0)
	if run == null:
		t.check(false, "开局")
		return
	for c in [[[GR._shield(2, 5.0), GR._shield(3, 5.0)], 0.0, 7, 2], [[GR._shield(2, 10.0), GR._shield(3, 5.0)], 11.0, 12, 2],
			[[GR._shield(2, 10.0), GR._shield(3, 5.0)], 14.0, 14, 0], [[GR._shield(2, 5.0), GR._shield(3, 5.0)], 7.0, 7, 0], [[GR._shield(2, 5.0)], 0.0, 5, 2]]:
		var spec := GR._def(c[0], false, c[1])
		Mod17Guard.attach(run, spec)
		var v := Mod17Guard.view(spec)
		var hit := GR._hit(30.0, spec)
		t.eq([v["value"], int(v["pick"].get("uid", -1)), hit["block"], hit["uid"], hit["hits"]], [c[2], c[3], c[2], c[3], 1],
			"%d 面盾、独立 %s：预览 %d = 实战 %d，有效来源 %d，一次受击一条" % [c[0].size(), c[1], v["value"], hit["block"], c[3]])
	var none := GR._def([], false)
	Mod17Guard.attach(run, none)
	t.eq([Mod17Guard.view(none)["value"], GR._hit(30.0, none)["block"]], [0, 0], "无盾：0")
	var base_uids := ItemInstance._next_uid
	var a := ItemInstance.create(run.items.get_def(&"round_shield"))
	var b := ItemInstance.create(run.items.get_def(&"round_shield"))
	run.board.try_add(a, true)
	run.board.try_add(b, true)
	var first := _block(run)
	var second := _block(run)
	t.eq([first, second], [[7, true], [7, true]], "两面圆盾：编译两次都是 7")
	run.board.remove(b.uid)
	t.eq(_block(run), [5, true], "撤去副盾：5（主盾接着）")
	run.board.try_add(b, true)
	var p := CombatantRuntime.from_spec(run.compile_player(), 0).block_pick()
	t.eq([_block(run)[0], String(p.get("win_from", "")), int(p.get("uid", -1)) == int(p.get("main", -2))], [7, "group", true], "加回：7，生效编号只记主盾一个")
	t.eq(ItemInstance._next_uid, base_uids + 2, "反复编译不多建实例")


static func run_guard_same_seed(t: TestCase) -> void:
	t.begin("MOD-17 A1 · 同种子开 / 关：只差格挡；随机流、实例号、军功、地图、存档其他键都一样；关着不清盾")
	var ch := _chars()
	var res := {}
	for row in [["on", Mod17Config.pick(true, false)], ["off", Mod17Config.pick(false, false)]]:
		var run := _run(94, ch[&"marcus"], row[1], 2)
		var b := _block(run)
		var d := run.to_dict()
		var flag := bool(d.get("marcus_guard", false))
		d.erase("marcus_guard")
		res[row[0]] = {"block": b[0], "rng": JSON.stringify(run.rng.to_dict()), "uid": ItemInstance._next_uid - 0, "shields": run.board.items().filter(
			func(i: Variant) -> bool: return (i as ItemInstance).def.id == &"round_shield").size(), "flag": flag,
			"save": JSON.stringify(d).length(), "map": JSON.stringify(run.map.to_dict())}
	t.eq([res.on.block, res.off.block], [7, 5], "格挡：开 7、关 5（回到原格挡）")
	t.eq([res.on.shields, res.off.shields], [2, 2], "关着不清盾")
	t.eq([res.on.rng, res.on.map], [res.off.rng, res.off.map], "随机流、地图一样")
	t.eq([res.on.flag, res.off.flag], [true, false], "存档只差 marcus_guard 一键（关着不写）")


static func run_guard_save(t: TestCase) -> void:
	t.begin("MOD-17 A1 · 存读两轮：协防标记读回仍在、格挡仍 7；配置快照随宿主带上；旧档没有标记 = 原规则；旧档没有快照 = missing 不补写")
	var ch := _chars()
	var run := _run(95, ch[&"marcus"], Mod17Config.pick(true, false), 2)
	if run == null:
		t.check(false, "开局")
		return
	var cur := run
	for i in 2:
		var d: Dictionary = JSON.parse_string(JSON.stringify(cur.to_dict()))
		d["mod17"] = Mod17Run.save_of(cur)
		var back := RunState.from_dict(d, cur.chapter, cur.items, cur.enemies, cur.sets)
		if back == null:
			t.check(false, "第 %d 轮读回" % (i + 1))
			return
		back.character = cur.character
		Mod17Run.load_into(back, d.get("mod17"))
		t.eq([Mod17Guard.active(back), _block(back)[0], Mod17Run.config_of(back).on(Mod17Keys.GUARD)], [true, 7, true], "第 %d 轮：仍有协防、格挡 7、快照仍开" % (i + 1))
		cur = back
	var old: Dictionary = JSON.parse_string(JSON.stringify(run.to_dict()))
	old.erase("marcus_guard")
	var o := RunState.from_dict(old, run.chapter, run.items, run.enemies, run.sets)
	o.character = run.character
	t.eq([Mod17Guard.active(o), _block(o)[0]], [false, 5], "旧档没有标记：原规则 5")
	var c0 := Mod17Run.config_of(o)
	t.eq([c0.on(Mod17Keys.GUARD), c0.sources[Mod17Keys.GUARD], o.module_inputs.has(Mod17Run.INPUT)], [false, "missing", false], "旧档没有快照：关、missing、不补写")


static func run_combos_stub(t: TestCase) -> void:
	t.begin("MOD-17 · 四种组合与缺服务（计数替身，只证明路由）：关着的那一项不做估算、不挂；缺哪项只那一项 absent")
	var run := G._start(96)
	if run == null:
		t.check(false, "开局")
		return
	var have := {Mod17Keys.GUARD: true, Mod17Keys.HONOR: true}
	for combo in [[true, true], [true, false], [false, true], [false, false]]:
		var cfg := Mod17Config.pick(combo[0], combo[1], have)
		var gs := GuardStub.new()
		var hs := HonorStub.new()
		Mod17Guard.start(run, cfg, false, gs)
		var spec := CombatantSpec.new()
		Mod17Guard.attach(run, spec, gs)
		var d := Mod17Honor.begin(run, 9, cfg, hs)
		var pr := Mod17Honor.predict(d, run, Vector2i(3, 1), true, cfg)
		var tag := "协防%s 预测%s" % ["开" if combo[0] else "关", "开" if combo[1] else "关"]
		t.eq(gs.calls.has("attach"), combo[0], "%s：挂不挂协防" % tag)
		t.eq(gs.calls[0], "start:%s" % combo[0], "%s：出发交给服务的就是本表值" % tag)
		if combo[1]:
			t.eq([hs.calls, pr.get("at")], [["begin", "predict"], Vector2i(3, 1)], "%s：建现场、预测一次" % tag)
		else:
			t.eq([hs.calls, d, pr], [[], null, {}], "%s：预测替身一次都没被调用" % tag)
	var miss := Mod17Config.pick(true, true, {Mod17Keys.GUARD: false, Mod17Keys.HONOR: true})
	var hs2 := HonorStub.new()
	t.eq([miss.reasons[Mod17Keys.GUARD], Mod17Honor.begin(run, 9, miss, hs2) != null], ["absent", true], "缺协防：协防 absent，预测照常")
	var miss2 := Mod17Config.pick(true, true, {Mod17Keys.GUARD: true, Mod17Keys.HONOR: false})
	var hs3 := HonorStub.new()
	t.eq([miss2.reasons[Mod17Keys.HONOR], Mod17Honor.begin(run, 9, miss2, hs3), hs3.calls], ["absent", null, []], "缺预测：预测 absent、不建现场，协防照常")
	t.eq(Mod17Guard.view(CombatantSpec.new(), null)["why"], "", "真实 L1-20 协防在：view 照常")


static func run_honor_clear_stub(t: TestCase) -> void:
	t.begin("MOD-17 A2 · 清旧预测（计数替身）：拖着关掉 → 清掉并作废，再开也不复活、须重拿；换局、非法落点、回原位、现场变了都清；不碰放置")
	var run := G._start(97)
	var other := G._start(98)
	var have := {Mod17Keys.HONOR: true}
	var on := Mod17Config.pick(false, true, have)
	var off := Mod17Config.pick(false, false, have)
	var hs := HonorStub.new()
	t.eq(Mod17Honor.begin(run, 5, on, hs), null, "不是军功牌（服务说不建）：null")
	var d := Mod17Honor.begin(run, 9, on, hs)
	t.check(not Mod17Honor.predict(d, run, Vector2i(3, 1), true, on).is_empty() and Mod17Honor.line(d, on) == "at (3, 1)", "合法落点：有预测、有一行")
	t.eq([Mod17Honor.predict(d, run, Vector2i(2, 0), false, on), d.last()], [{}, {}], "非法落点：清掉")
	t.check(not d.dead, "非法落点不作废现场")
	Mod17Honor.predict(d, run, Vector2i(3, 1), true, on)
	t.eq([Mod17Honor.predict(d, run, Vector2i(3, 2), true, on), d.last()], [{}, {}], "回原位：清掉")
	Mod17Honor.predict(d, run, Vector2i(3, 1), true, on)
	(d.inner as HonorSession).stale = true
	t.eq([Mod17Honor.predict(d, run, Vector2i(3, 1), true, on), Mod17Honor.fresh(d, run, on)], [{}, false], "棋盘 / 点数 / 角色变了（服务 fresh 否）：清掉")
	(d.inner as HonorSession).stale = false
	Mod17Honor.predict(d, run, Vector2i(3, 1), true, on)
	t.eq([Mod17Honor.predict(d, other, Vector2i(3, 1), true, on), d.last(), d.dead], [{}, {}, true], "换局：清掉并作废")
	var d2 := Mod17Honor.begin(run, 9, on, hs)
	Mod17Honor.predict(d2, run, Vector2i(3, 1), true, on)
	t.eq([Mod17Honor.predict(d2, run, Vector2i(3, 1), true, off), (d2.inner as HonorSession).last, Mod17Honor.line(d2, off)], [{}, {}, ""], "拖着关掉：清掉、没有一行")
	var n := hs.calls.size()
	t.eq([Mod17Honor.predict(d2, run, Vector2i(3, 1), true, on), Mod17Honor.fresh(d2, run, on), hs.calls.size()], [{}, false, n], "再开：旧现场不复活，也不再估算")
	var d3 := Mod17Honor.begin(run, 9, on, hs)
	t.check(not Mod17Honor.predict(d3, run, Vector2i(3, 1), true, on).is_empty(), "松手重拿：新现场有预测")
	Mod17Honor.finish(d3)
	t.eq([d3.last(), d3.dead], [{}, true], "松手 / 取消：清掉")
	t.eq(Mod17Honor.predict(null, run, Vector2i(3, 1), true, on), {}, "没有现场：空")


static func run_host_points(t: TestCase) -> void:
	t.begin("MOD-17 · 交一线的接线点列着，两版各自的入口都在")
	var bases := {}
	for p in Mod17Run.HOST_POINTS:
		bases[p["base"]] = true
	t.eq(bases.keys().size(), 3, "L1-20、L1-21、两版共用")
	t.check(Mod17Run.HOST_POINTS.size() >= 9, "%d 个接线点" % Mod17Run.HOST_POINTS.size())
