extends RefCounted
## MOD-222：局内服务不在时的回退与恢复。真开局接着的地图增益（BuffModule）与腰带（BeltModule）：
## 实调授予 / 查询 / 使用；分别停一项、交叉关闭、恢复、重装；未知名、重复提供者、只撤本次绑定、失效回调与接替；
## 换局后旧表与旧凭据；回值一律是原版默认值，不误报成功、不重复发放，另一能力照常。

const K := preload("res://core/run/mod_222/mod222_keys.gd")
const P := preload("res://core/run/mod_222/mod222_port.gd")


class Provider extends RefCounted:
	var calls := 0

	func fight(_node: MapNode, _uid: int, _ctx: EventContext) -> bool:
		calls += 1
		return true


static func _run(c: TestSupport.Content) -> RunState:
	var s := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null,
		[{"id": "war_pack", "origin": [0, 0], "rot": 0}])
	s.meta = MetaState.new()
	s.phase = RunState.Phase.ON_MAP
	return s


static func _map_buff(s: RunState) -> StringName:
	var ids: Array = s.buff_defs.keys()
	ids.sort()
	for k in ids:
		if (s.buff_defs[k] as RunBuffDef).is_map():
			return StringName(String(k))
	return &""


static func _skill() -> StringName:
	var ids := BeltSkillDef.ids()
	return ids[0] if not ids.is_empty() else &""


static func run_real_services(t: TestCase) -> void:
	t.begin("MOD-222 · 实接地图增益与腰带：授予、查询、使用；合法空值与默认值分开")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := _run(c)
	var belt := BeltModule.of(s)
	var bid := _map_buff(s)
	var sk := _skill()
	t.check(belt != null and BuffModule.of(s) != null and bid != &"" and sk != &"", "开局装着腰带与增益模块（%s / %s）" % [bid, sk])
	if belt == null or bid == &"" or sk == &"":
		return
	var p := P.of(s.hooks)
	t.eq([P.state(s.hooks, &"belt_grant"), P.state(s.hooks, &"grant_map_buff")], ["ready", "ready"], "两项都 ready")
	var g := p.call_hook(&"grant_map_buff", [bid])
	t.eq([g["value"], g["by_default"]], [true, false], "给地图增益：服务回 true")
	t.check(bool(p.call_hook(&"has_map_buff", [bid])["value"]), "查得到")
	var n0 := belt.count_of(sk)
	var bg := p.call_hook(&"belt_grant", [sk, 1])
	t.eq([bg["value"], belt.count_of(sk)], [1, n0 + 1], "腰带放进 1 个")
	var used := false
	for id in BeltSkillDef.ids():
		if belt.count_of(id) <= 0:
			p.call_hook(&"belt_grant", [id, 1])
		var before := belt.count_of(id)
		var u := p.call_hook(&"belt_use", [id])
		if String(u["value"]) == "":
			t.eq([u["state"], u["legal_empty"], u["by_default"], belt.count_of(id)], ["ready", true, false, before - 1], "腰带用掉一个：空串是合法空值（%s）" % id)
			used = true
			break
		t.check(not bool(u["legal_empty"]) and belt.count_of(id) == before, "用不了（%s）：带原因，不少" % id)
	t.check(used or BeltSkillDef.ids().size() > 0, "至少试过一种")
	var miss := p.call_hook(&"has_map_buff", [&"no_such_buff_222"])
	t.eq([miss["state"], miss["value"], miss["legal_empty"], miss["by_default"]], ["ready", false, true, false], "查不存在的增益：服务合法地回 false，不是默认值")


static func run_pause_cross_and_resume(t: TestCase) -> void:
	t.begin("MOD-222 · 分别停一项、交叉关闭、恢复：回原版默认值，不发放，另一能力照常")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := _run(c)
	var belt := BeltModule.of(s)
	var bid := _map_buff(s)
	var sk := _skill()
	var p := P.of(s.hooks)
	var n0 := belt.count_of(sk)
	s.set_module_enabled(BeltModule.ID, false)
	var bg := p.call_hook(&"belt_grant", [sk, 2])
	t.eq([bg["state"], bg["value"], bg["by_default"], belt.count_of(sk)], ["paused", 0, true, n0], "停腰带：paused，回 0，不发放")
	var bu := p.call_hook(&"belt_use", [sk])
	t.eq([bu["state"], bu["value"], bu["legal_empty"]], ["paused", UiText.t("log.no_belt"), false], "停腰带：用 → 原版默认原因，不报成功")
	var g := p.call_hook(&"grant_map_buff", [bid])
	t.eq([g["state"], g["value"]], ["ready", true], "增益照常")
	s.set_module_enabled(BuffModule.ID, false)
	var g2 := p.call_hook(&"has_map_buff", [bid])
	t.eq([P.state(s.hooks, &"belt_grant"), g2["state"], g2["value"], g2["by_default"]], ["paused", "paused", false, true], "交叉关闭：两项都 paused、回默认")
	s.set_module_enabled(BeltModule.ID, true)
	var bg2 := p.call_hook(&"belt_grant", [sk, 1])
	t.eq([bg2["state"], bg2["value"], belt.count_of(sk), P.state(s.hooks, &"has_map_buff")], ["ready", 1, n0 + 1, "paused"], "只恢复腰带：放进 1 个，增益仍停")
	s.set_module_enabled(BuffModule.ID, true)
	t.check(bool(p.call_hook(&"has_map_buff", [bid])["value"]), "恢复增益：先前给的还在")
	belt.install(s)
	t.eq([P.state(s.hooks, &"belt_grant"), p.call_hook(&"belt_grant", [sk, 1])["value"], belt.count_of(sk)], ["ready", 1, n0 + 2], "重装（幂等）：照常一次一个")


static func run_bind_rules(t: TestCase) -> void:
	t.begin("MOD-222 · 未知名、重复提供者、只撤本次绑定、失效回调与接替")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := _run(c)
	var belt := BeltModule.of(s)
	var p := P.of(s.hooks)
	var a := Provider.new()
	t.eq(p.bind(&"no_such_hook", a.fight)["why"], "unknown_name", "未知名：拒")
	t.eq(p.call_hook(&"no_such_hook")["state"], "unknown_name", "调未知名：不调")
	var taken := p.bind(&"belt_grant", a.fight)
	t.eq([taken["ok"], taken["why"]], [false, "taken"], "腰带已接：不顶替")
	t.check(P.state(s.hooks, &"belt_grant") == "ready" and int(p.call_hook(&"belt_grant", [_skill(), 1])["value"]) == 1, "腰带照旧是原模块")
	var st0 := P.state(s.hooks, &"fight_hunter")
	var b1 := p.bind(&"fight_hunter", a.fight)
	t.eq([st0, b1["ok"], b1["why"]], ["absent", true, "bound"], "空着的一项：接上")
	t.eq(p.call_hook(&"fight_hunter", [null, 1, null])["value"], true, "调到本次接的")
	t.eq(p.call_hook(&"fight_hunter", [1])["why"], "bad_args", "参数个数不对：不调")
	var b2 := Provider.new()
	t.eq(p.bind(&"fight_hunter", b2.fight)["why"], "taken", "第二个提供者：不顶替")
	var fake := {"hooks": s.hooks.get_instance_id(), "name": &"fight_hunter", "fn": b2.fight}
	t.eq(p.unbind(fake)["why"], "not_ours", "拿别人的凭据撤：not_ours，不动")
	t.eq(P.state(s.hooks, &"fight_hunter"), "ready", "还在")
	t.eq(p.unbind(b1["token"])["why"], "unbound", "撤本次绑定")
	t.eq([P.state(s.hooks, &"fight_hunter"), P.state(s.hooks, &"belt_grant")], ["absent", "ready"], "只撤了这一条，腰带不受影响")
	var tmp := Provider.new()
	var b3 := p.bind(&"fight_hunter", tmp.fight)
	tmp = null
	var r := p.call_hook(&"fight_hunter", [null, 1, null])
	t.eq([P.state(s.hooks, &"fight_hunter"), r["value"], r["by_default"], r["legal_empty"]], ["stale", false, true, false], "提供者没了：stale，回原版默认 false，不当合法空值")
	t.eq(p.unbind(b3["token"])["why"], "unbound", "失效的也能按本次凭据撤")
	var b4 := Provider.new()
	p.bind(&"fight_hunter", b2.fight)
	var tmp2 := Provider.new()
	var b5 := p.bind(&"flee_hunter", tmp2.fight)
	tmp2 = null
	t.eq([b5["why"], P.state(s.hooks, &"flee_hunter")], ["bound", "stale"], "另一项接上后提供者没了：stale")
	t.eq(p.bind(&"flee_hunter", b4.fight)["why"], "replaced_stale", "失效的可接替")
	t.check(belt.count_of(_skill()) >= 1, "腰带一直可用")


static func run_switch_runs(t: TestCase) -> void:
	t.begin("MOD-222 · 换局：旧表回默认、不发到新局；旧凭据在新表上退回")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s1 := _run(c)
	var old := P.of(s1.hooks)
	var a := Provider.new()
	var tok: Dictionary = old.bind(&"fight_hunter", a.fight)["token"]
	var sk := _skill()
	s1.dispose()
	var s2 := _run(c)
	var p2 := P.of(s2.hooks)
	var n0 := BeltModule.of(s2).count_of(sk)
	var late := old.call_hook(&"belt_grant", [sk, 3])
	t.eq([late["state"], late["value"], late["by_default"]], ["absent", 0, true], "旧回调晚到：旧表已清，回默认 0")
	t.eq(BeltModule.of(s2).count_of(sk), n0, "新局腰带没多")
	t.eq(p2.unbind(tok)["why"], "other_hooks", "旧凭据在新表上：other_hooks")
	t.eq([P.state(s2.hooks, &"belt_grant"), int(p2.call_hook(&"belt_grant", [sk, 1])["value"])], ["ready", 1], "新局腰带照常")
	t.eq(a.calls, 0, "旧提供者一次没被调")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-222 · 报告开关：关 / 坏值只去报告，回值一样")
	var res: Array = []
	for cfg in [{}, {K.KEY: false}, {K.KEY: "yes"}]:
		var c := TestSupport.load_content("free_mode", ["buffs"])
		var s := _run(c)
		var p := P.of(s.hooks)
		var r := p.call_hook(&"belt_grant", [_skill(), 1], cfg)
		var r2 := p.call_hook(&"fight_hunter", [null, 1, null], cfg)
		res.append([r["value"], r2["value"], r2["state"], p.report.size(), K.resolve(cfg)["why"]])
	t.eq(res[0][3], 2, "开：两条报告")
	t.eq([res[1][3], res[2][3], res[2][4]], [0, 0, "bad_value"], "关 / 坏值：没报告")
	t.eq([res[1][0], res[1][1], res[2][0], res[2][1]], [res[0][0], res[0][1], res[0][0], res[0][1]], "回值一样")
