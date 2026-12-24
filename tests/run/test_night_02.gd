extends RefCounted
## NIGHT-02 夜里多一点收获：打赢精英多一件；熄灯搜一搜多一件，换两步黑路、下一场对手开头出手快；白天、天亮以后都没有。

const S := preload("res://tests/run/flow_support.gd")
const N1 := preload("res://tests/run/test_night_01.gd")
const PREFIX := "night02"


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "loadouts", "characters", "meta_rules", "buffs", "hunter_defs", "difficulties"])


## 站到一个搜索点上，停在「搜不搜」那一屏
static func _at_search(c: TestSupport.Content, night := true) -> RunState:
	var rs := N1._start(c, 7, &"", night)
	rs.pick_spawn(rs.map.entry_ids[0])
	if night:
		N1._set_lamp(rs, c, 0)
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"search":
			rs.travel.start_at(id)
			rs.events.handle(rs.map.get_node(id))
			break
	return rs


static func run_elite(t: TestCase) -> void:
	t.begin("NIGHT-02 · 夜里打赢精英多一件，最低稀有，每图最多 2 次；重算还是同一件；白天、天亮以后没有")
	var c := _c()
	var rs := N1._start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	var day := N1._start(c, 7, &"", false)
	var elites := rs.map.node_ids().filter(func(id: int) -> bool: return rs.map.get_node(id).type in [&"elite", &"battle"] and EnemyKit.has_enemy(rs.map.get_node(id).content))
	t.check(elites.size() > Night.MORE, "点够多（%d）" % elites.size())
	var gains := 0
	for id: int in elites:
		var n := rs.map.get_node(id)
		var plain: Array = day.events.won_rolled(n, &"elite", n.content)["treasure"]
		var got: Array = rs.events.won_rolled(n, &"elite", n.content)["treasure"]
		t.eq(rs.events.won_rolled(n, &"elite", n.content)["treasure"], got, "重算一样")
		if got.size() > plain.size():
			gains += 1
			var extra := got.duplicate()
			for x: Variant in plain:
				extra.erase(x)
			t.check(extra.size() == 1 and c.items.get_def(extra[0]).rarity >= Night.MORE_RARITY, "多一件稀有以上 %s" % str(extra))
	t.eq([gains, rs.night["more"]], [Night.MORE, Night.MORE], "一共这么多次")
	rs.night["more"] = 0
	Night.break_dawn(rs)
	var after := rs.map.get_node(elites.back())
	t.eq(rs.events.won_rolled(after, &"elite", after.content)["treasure"], day.events.won_rolled(after, &"elite", after.content)["treasure"], "天亮以后和白天一样")
	rs.dispose()
	day.dispose()


static func run_snuff(t: TestCase) -> void:
	t.begin("NIGHT-02 · 熄灯搜一搜：多一件，和头一件同一档；接下来两步只看得见相邻的，第三步灯自己亮；紧挨的武器这两步没有加成")
	var c := _c()
	var rs := _at_search(c)
	t.check(Night.can_snuff(rs), "站在搜索点上能吹灭")
	var sword := ItemInstance.create(c.items.get_def(&"shortsword"), 0)
	rs.board.place(sword, Vector2i(3, 2))
	var amps := func() -> int: return rs.compile_player(true).amps.filter(func(a: DamageAmp) -> bool: return a.id == Night.LAMP).size()
	t.eq([amps.call(), Weather.sight(rs)], [1, 3], "亮着")
	t.check(Night.snuff(rs) and not Night.can_snuff(rs) and not Night.snuff(rs), "同一个点不能连着吹")
	t.eq([amps.call(), Weather.sight(rs), rs.night["snuffs"]], [0, 1, 1], "灭了")
	var node := rs.map.get_node(rs.travel.current_id)
	var s := SearchSession.new(node, rs.node_rules.search, c.items, RandomNumberGenerator.new())
	var got: Array[StringName] = [&"steel_axe", &"knife"]
	Night.grope(rs, s, got)
	t.check(got.size() == 3 and c.items.get_def(got[2]).rarity == c.items.get_def(&"steel_axe").rarity, "多一件同一档 %s" % str(got))
	Night.grope(rs, s, got)
	t.eq(got.size(), 3, "只多一次")
	var seen := []
	for i in 3:
		Night.stepped(rs)
		seen.append([Weather.sight(rs), rs.night["rush"]])
	t.eq(seen, [[1, true], [1, true], [3, false]], "两步黑，第三步亮；没打上的那场也不算了")
	rs.night["snuffs"] = Night.SNUFFS
	t.check(not Night.can_snuff(rs), "一图三次")
	rs.dispose()
	var day := _at_search(c, false)
	t.check(not Night.can_snuff(day), "白天没有")
	day.dispose()


static func run_dim_together(t: TestCase) -> void:
	t.begin("NIGHT-02 · 灯同时被扑暗又被吹灭：步数取长的，不相加；起雾时照样能吹")
	var c := _c()
	var rs := _at_search(c)
	rs.night["dim"] = 3
	Night.snuff(rs)
	var sights := []
	for i in 4:
		Night.stepped(rs)
		sights.append(Weather.sight(rs))
	t.eq(sights, [1, 1, 3, 4], "灭两步、暗三步，一共三步")
	rs.weather = Weather.FOG
	rs.map.get_node(rs.travel.current_id).content.erase(Night.SNUFFED)
	t.check(Night.can_snuff(rs), "起雾照样能用")
	rs.dispose()


static func run_rush(t: TestCase) -> void:
	t.begin("NIGHT-02 · 黑着走的第一场，对手开头 2 秒出手快一倍；战前写着；打完就没了")
	var c := _c()
	var rs := _at_search(c)
	var foe := {}
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"battle" and EnemyKit.has_enemy(rs.map.get_node(id).content):
			foe = rs.map.get_node(id).content
			break
	t.eq(rs.hooks.enemy_content(foe), foe, "灯亮着照旧")
	Night.snuff(rs)
	var dark := rs.hooks.enemy_content(foe)
	t.check(not foe.has(EnemyKit.TRAITS_KEY), "节点上的内容没动")
	var spec := EnemyKit.spec_of(dark, rs.enemies, rs.pool, rs.items, true)
	t.check(spec.passives.any(func(p: PassiveNote) -> bool: return p.id == Night.RUSH), "战前写着")
	var me := CombatantSpec.new()
	me.max_hp = StatMath.from_float(9000.0)
	var last := []
	for kind: Dictionary in [foe, dark]:
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var r := BattleSim.run(me, EnemyKit.spec_of(kind, rs.enemies, rs.pool, rs.items, true), rng, 12.0)
		last.append(r.log.filter(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 1).map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)))
	t.check(last[1][1] < last[0][1], "第二下来得早：%s 比 %s" % [last[1][1], last[0][1]])
	Night.fought(rs, BattleResult.new())
	t.eq(rs.hooks.enemy_content(foe), foe, "打完一场就没了")
	rs.dispose()


static func run_real_search(t: TestCase) -> void:
	t.begin("NIGHT-02 · 真的搜一遍：同一个点吹灭了多一件，别的一样；读档接着算")
	var c := _c()
	var found := []
	for out: bool in [false, true]:
		var rs := _at_search(c)
		if out:
			Night.snuff(rs)
		var s := rs.events._search_session(rs.map.get_node(rs.travel.current_id))
		rs._night_search(s)
		found.append(s.search().get("found", []))
		rs.dispose()
	t.eq(found[1].size(), found[0].size() + 1, "多一件")
	t.eq(found[1].slice(0, found[0].size()), found[0], "别的一样")
	var kept := _at_search(c)
	Night.snuff(kept)
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(kept.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.eq([back.night, back.map.get_node(kept.travel.current_id).content.has(Night.SNUFFED)], [kept.night, true], "存得住")
	kept.dispose()
	back.dispose()
	S.cleanup(PREFIX)
