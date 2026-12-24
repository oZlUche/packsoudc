## ELITE-01：三张图各一名精英（设计稿 docs/plans/2026-12-23-elites-and-matriarch.md「三名精英」）——
## 仿剑客学玩家最左上那把武器；司拍每 5 秒比耐力，低的一方武器停 1 秒；拉车人最多推六车矿。
## 三套行装各打 60 场，胜负排序三名都不同；只在精英点出现，同一种子的普通点不变
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const Trio := preload("res://tests/enemies/test_map03_ridge_enemies.gd")
const MIMIC := MimicWeapon.ENEMY
const BEAT := BeatClash.ENEMY
const HAULER := OreCarts.ENEMY
const SLOT := "elite_01"
const FIGHTS := 60
const HP := 200.0
## 敌人 → 比胜负的档位、所在的图、敌池
const WHERE := {MIMIC: [2, &"free_mode", &"standard_ruins"], BEAT: [3, &"clockwork_hourglass", &"clockwork"], HAULER: [3, &"sunken_mine", &"sunken_mine"]}
const KITS := {
	"匕首在上": [["knife", Vector2i(0, 0)], ["granite_maul", Vector2i(1, 1)], ["steel_broadsword", Vector2i(5, 1)]],
	"带盾": [["steel_round_shield", Vector2i(0, 0)], ["granite_maul", Vector2i(0, 2)], ["steel_broadsword", Vector2i(4, 2)]],
	"高爆发": [["warhammer", Vector2i(0, 0)], ["granite_maul", Vector2i(3, 2)], ["knife", Vector2i(7, 0)]],
}
## 和「匕首在上」同样三件，只把锤子换到最上面
const HAMMER_TOP := [["granite_maul", Vector2i(0, 0)], ["knife", Vector2i(4, 1)], ["steel_broadsword", Vector2i(5, 1)]]


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _board(t: TestCase, c: TestSupport.Content, kit: Array) -> GridInventory:
	var board := GridInventory.new(Vector2i(8, 7), 0, false)
	for row: Array in kit:
		t.check(board.place(ItemInstance.create(c.items.get_def(StringName(String(row[0])))), row[1]), "摆得下 %s" % str(row))
	return board


static func _me(board: GridInventory, hp := HP, stamina := 160.0, regen := 12.0) -> CombatantSpec:
	var base := CombatantBaseline.new()
	base.base_stats = {"max_hp": hp, "max_stamina": stamina, "regen_stamina": regen}
	return BattleCompiler.compile(board, CompileInput.of(base))


## 这名精英对着 [param board] 的那一场（仿剑客照它学）
static func _foe(c: TestSupport.Content, id: StringName, tier: int, i: int, board: GridInventory) -> CombatantSpec:
	return EnemyKit.spec_of(MimicWeapon.learn(Trio._build(c, id, tier, i)["content"], board), c.enemies, c.pool, c.items)


static func _wins(t: TestCase, c: TestSupport.Content, id: StringName, kit: Array) -> int:
	var board := _board(t, c, kit)
	var me := _me(board)
	var w := 0
	for i in FIGHTS:
		w += 1 if BattleSim.run(me, _foe(c, id, int(WHERE[id][0]), i, board), Trio._rng(["fight", i])).winner == 0 else 0
	return w


static func _events(r: BattleResult, effect: StringName) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for e in r.log:
		if e.name == BattleEvent.EFFECT_RESOLVED and e.get_name(&"effect") == effect:
			out.append(e)
	return out


static func _named(id: String, content: Dictionary) -> Dictionary:
	for raw in content["items"]:
		if String(raw["id"]) == id:
			return raw
	return {}


static func run_mimic_target(t: TestCase) -> void:
	t.begin("ELITE-01 · 仿剑客学哪把：最靠上、再最靠左的武器；盾、护甲不算；换下来的不算")
	var c := _c()
	var board := _board(t, c, [["round_shield", Vector2i(0, 0)], ["knife", Vector2i(6, 2)], ["longsword", Vector2i(3, 2)]])
	t.eq(MimicWeapon.target_of(board).def.id, &"longsword", "同一行两把：左边那把；上面的盾不算")
	MimicWeapon.target_of(board).set_benched(true)
	t.eq(MimicWeapon.target_of(board).def.id, &"knife", "左边那把不参战：轮到右边")
	t.is_null(MimicWeapon.target_of(_board(t, c, [["round_shield", Vector2i(0, 0)]])), "没有武器：没得学")
	t.is_null(MimicWeapon.target_of(null), "没有棋盘不报错")
	var bow := MimicWeapon.target_of(_board(t, c, [["longbow", Vector2i(0, 0)]]))
	t.check(bow != null and bow.def.id == &"longbow", "弓也学得了（只学冷却和基础伤害）")


static func run_mimic_copy(t: TestCase) -> void:
	t.begin("ELITE-01 · 学到的写在这一场的副本里：八成基础伤害、同样的冷却；原内容、玩家那把、道具库都没动")
	var c := _c()
	var hammer := c.items.get_def(&"granite_maul")
	var damage := float(hammer.combat.base_stats["damage"])
	var own := float(c.items.get_def(&"longsword").combat.base_stats["damage"])
	var board := _board(t, c, HAMMER_TOP)
	MimicWeapon.target_of(board).set_quality(2)
	var content: Dictionary = Trio._build(c, MIMIC, 2, 0)["content"]
	var before := content.duplicate(true)
	var fought := MimicWeapon.learn(content, board)
	t.eq(content, before, "节点上的内容没动")
	t.eq(String(_named("longsword", fought).get(MimicWeapon.KEY, "")), "granite_maul", "副本写着学到了哪把")
	var spec := EnemyKit.spec_of(fought, c.enemies, c.pool, c.items)
	var sword: CompiledItem = null
	for it in spec.items:
		if it.def_id == &"longsword":
			sword = it
	if sword == null:
		t.check(false, "它手里有长剑")
		return
	t.eq(StatMath.to_float(sword.stats.total_of(BattleStats.DAMAGE)), floorf(damage * 0.8), "伤害 = 底子的八成，品质不算")
	t.eq(StatMath.to_float(sword.stats.total_of(BattleStats.COOLDOWN)), MimicWeapon.cooldown_of(hammer), "冷却照学")
	t.eq(String(CombatantSpec.item_names(spec, c.items)[sword.source_uid]), "仿" + hammer.display_name, "名字写明是仿的")
	t.eq(float(hammer.combat.base_stats["damage"]), damage, "玩家那把没变")
	t.eq(float(c.items.get_def(&"longsword").combat.base_stats["damage"]), own, "道具库里的长剑没变")
	var bare := EnemyKit.spec_of(MimicWeapon.learn(content, GridInventory.new(Vector2i(3, 3), 0, false)), c.enemies, c.pool, c.items)
	var kept: CompiledItem = bare.items.filter(func(it: CompiledItem) -> bool: return it.def_id == &"longsword")[0]
	t.check(StatMath.to_float(kept.stats.total_of(BattleStats.DAMAGE)) >= own, "没有武器：用自己的长剑")
	t.eq(MimicWeapon.intel(bare), UiText.t("mimic.intel_own"), "提示也这么说")
	var corpse := EnemyKit.board_of(content, c.items)
	t.check(corpse.items().all(func(i: ItemInstance) -> bool: return i.def == c.items.get_def(i.def.id)), "尸体照原内容建：没有仿制的那把")
	var raider: Dictionary = Trio._build(c, &"raider", 1, 0)["content"]
	t.check(is_same(MimicWeapon.learn(raider, board), raider), "别的敌人原样")


static func run_mimic_prebattle(t: TestCase) -> void:
	t.begin("ELITE-01 · 战前提示写的和开战学到的是同一把；换位立刻变，空手用长剑；打完节点内容没有留下痕迹")
	var c := Base._content()
	S.cleanup(SLOT)
	var f := _flow(c, &"free_mode")
	var r := _begin(f, &"free_mode", 7)
	if r == null:
		t.check(false, "开得了局")
		return
	r.player_baseline = CombatantBaseline.with_hp(100000)
	for item in r.board.items():
		if item.def.has_tag(&"weapon"):
			r.board.remove(item.uid)
	S.activate(r, &"war_pack")
	var node := _any(r, &"elite")
	node.content = Trio._build(c, MIMIC, 2, 0)["content"]
	r.travel.start_at(node.id)
	r.events.pending_battle = {"node": node.id, "type": "elite", "content": node.content, "kind": "node"}
	t.eq(StatsStrip.elite_intel(r.events.pending_battle_spec()), UiText.t("mimic.intel_own"), "空手：用自己的长剑")
	var knife := S.activate(r, &"knife")
	var hint := StatsStrip.elite_intel(r.events.pending_battle_spec())
	t.check(hint.contains("匕首") and hint.contains("伤害 3"), "带上匕首立刻变：%s" % hint)
	t.check(StatsStrip.specials_of(r.events.pending_battle_spec()).has(hint), "特殊能力签里也有")
	t.check(r.events.pending_battle_board().items().any(func(i: ItemInstance) -> bool: return i.def.display_name == "仿匕首"), "敌人棋盘上画的是仿匕首")
	var maul := S.activate(r, &"longsword")
	if maul == null or knife == null:
		t.check(false, "背包摆得下两把")
		return
	var top := MimicWeapon.target_of(r.board)
	var other := maul if top == knife else knife
	top.set_benched(true)
	t.eq(MimicWeapon.target_of(r.board), other, "上面那把换下来：轮到另一把")
	var last := StatsStrip.elite_intel(r.events.pending_battle_spec())
	t.check(last.contains(other.def.display_name), "提示跟着变：%s" % last)
	r.events.start_pending_battle()
	t.eq(String(_named("longsword", r.events.last_battle["content"]).get(MimicWeapon.KEY, "")), String(other.def.id), "打的时候学到的就是提示里那把")
	t.check(not _named("longsword", node.content).has(MimicWeapon.KEY), "节点上的内容没有留下痕迹")
	S.cleanup(SLOT)


static func run_beat(t: TestCase) -> void:
	t.begin("ELITE-01 · 司拍：每 5 秒一拍，耐力比例低的一方所有武器停 1 秒，护具不算；一样高谁也不停；战报写明")
	var c := _c()
	var board := _board(t, c, [["longsword", Vector2i(0, 0)], ["knife", Vector2i(3, 0)], ["round_shield", Vector2i(5, 0)]])
	var idle := Trio._player(c, [], 9000.0)
	var tired := _me(board, 9000.0, 60.0, 1.0)
	var plain := BattleSim.run(tired, idle, Trio._rng(1), 8.0)
	idle.beat = true
	var r := BattleSim.run(tired, idle, Trio._rng(1), 11.0)
	var beats := _events(r, BeatClash.EFFECT)
	t.eq(beats.map(func(e: BattleEvent) -> float: return StatMath.to_float(e.time)), [5.0, 10.0], "拍子的时刻")
	var sword := MimicWeapon.target_of(board).uid
	var weapons := board.items().filter(func(i: ItemInstance) -> bool: return i.def.has_tag(&"weapon")).map(func(i: ItemInstance) -> int: return i.uid)
	var stopped: Array = beats[0].payload["stopped"].duplicate()
	stopped.sort()
	weapons.sort()
	t.eq([beats[0].get_int(&"loser"), stopped], [0, weapons], "耗空的一方，两把武器都停，盾不算")
	t.check(beats[0].get_int(&"theirs") < beats[0].get_int(&"mine"), "它那边满耐力")
	t.check(not _tries(r, sword).any(func(x: float) -> bool: return x >= 5.0 and x < 6.0), "停住的那一秒一下没出")
	var a := _tries(plain, sword).filter(func(x: float) -> bool: return x >= 5.0)
	var b := _tries(r, sword).filter(func(x: float) -> bool: return x >= 5.0)
	t.check(not a.is_empty() and not b.is_empty() and is_equal_approx(b[0], a[0] + 1.0), "下一次整整晚 1 秒（%s → %s）" % [str(a), str(b)])
	var rested := Trio._player(c, [], 9000.0)
	var tie := BattleSim.run(rested, idle, Trio._rng(1), 6.0)
	t.eq([_events(tie, BeatClash.EFFECT)[0].get_int(&"loser"), _events(tie, BeatClash.EFFECT)[0].payload["stopped"]], [-1, []], "都是满的：谁也不停")
	var text := _text(r) + _text(tie)
	t.check(text.any(func(x: String) -> bool: return x.contains("拍子落下，我耐力只剩") and x.contains("武器全停 1 秒")), "战报写明谁停了")
	t.check(text.any(func(x: String) -> bool: return x.contains("谁也没停")), "平手也写")


## 出手或付不起耐力（冷却照走）的时刻
static func _tries(r: BattleResult, uid: int) -> Array:
	var out: Array = []
	for e in r.log:
		if e.side == 0 and e.get_int(&"uid") == uid and e.name in [BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED]:
			out.append(StatMath.to_float(e.time))
	return out


static func _text(r: BattleResult) -> Array:
	return BattleNarrator.lines(BattleResult.from_dict(r.to_dict()), ["我", "对手"], []).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))


static func run_beat_both(t: TestCase) -> void:
	t.begin("ELITE-01 · 司拍自己也会被停住：慢打的停的是它，快打的停的是自己")
	var c := _c()
	var tally := {}
	for kit: String in ["带盾", "匕首在上"]:
		var board := _board(t, c, KITS[kit])
		var r := BattleSim.run(_me(board, 9000.0), _foe(c, BEAT, 3, 0, board), Trio._rng(3), 26.0)
		tally[kit] = _events(r, BeatClash.EFFECT).map(func(e: BattleEvent) -> int: return e.get_int(&"loser"))
	t.check((tally["带盾"] as Array).has(1), "带盾慢打：%s" % str(tally["带盾"]))
	t.check((tally["匕首在上"] as Array).has(0), "三把一起快打：%s" % str(tally["匕首在上"]))


static func run_carts(t: TestCase) -> void:
	t.begin("ELITE-01 · 拉车人：第 4 秒起每 4 秒一车，14 起每车多 8，六车为止；走物理结算，出处叫矿车")
	var c := _c()
	var foe := Trio._player(c, [], 9000.0)
	foe.ore_cart = StatMath.from_float(OreCarts.FIRST)
	var r := BattleSim.run(Trio._player(c, [], 9000.0), foe, Trio._rng(1), 40.0)
	t.eq(_events(r, OreCarts.EFFECT).map(func(e: BattleEvent) -> int: return e.get_int(&"cart")), [1, 2, 3, 4, 5, 6], "最多六车")
	var hits: Array = []
	var origin := ""
	for e in r.log:
		if e.name == BattleEvent.DAMAGE and e.side == 0 and String(e.payload.get("origin", "")) == OreCarts.ORIGIN:
			hits.append([StatMath.to_float(e.time), StatMath.to_float(e.get_int(&"amount")), e.get_name(&"type")])
			origin = DamageMeter.label(DamageMeter.EFFECT, OreCarts.ORIGIN)
	t.eq(hits, [[4.0, 14.0, &"physical"], [8.0, 22.0, &"physical"], [12.0, 30.0, &"physical"], [16.0, 38.0, &"physical"], [20.0, 46.0, &"physical"], [24.0, 54.0, &"physical"]], "时刻和伤害")
	t.eq(origin, "矿车", "伤害统计里的名字")
	t.check(_text(r).any(func(x: String) -> bool: return x.contains("第 6 车矿") and x.contains("最后一车")), "战报写明最后一车")
	var board := _board(t, c, KITS["带盾"])
	var spec := _foe(c, HAULER, 3, 0, board)
	var line := OreCarts.intel(spec)
	t.check(line.contains("第一车 14") and line.contains("多 8") and line.contains("最多 6 车"), "敌情：%s" % line)
	t.eq(OreCarts.intel(_foe(c, BEAT, 3, 0, board)), "", "别的敌人没有")


static func run_replay(t: TestCase) -> void:
	t.begin("ELITE-01 · 三名：同一种子重打、战斗包存盘再重跑，结果逐项一致")
	var c := _c()
	var board := _board(t, c, KITS["带盾"])
	for id: StringName in WHERE:
		var me := _me(board)
		var foe := _foe(c, id, 3, 0, board)
		var pack := BattleDiagPack.capture(me, foe, Trio._rng("replay"), 60.0, null)
		var r := BattleSim.run(me, foe, Trio._rng("replay"), 60.0)
		pack.expected = BattleDiagPack.summary(r)
		t.eq(BattleDiagPack.compare(pack.expected, BattleDiagPack.summary(pack.rerun())), {}, "%s：战斗包重跑一致" % id)
		t.eq(BattleSim.run(me, foe, Trio._rng("replay"), 60.0).to_dict(), r.to_dict(), "%s：同一种子每条事件一样" % id)


static func run_loadout(t: TestCase) -> void:
	t.begin("ELITE-01 · 四个档位的配装：招牌一件不少，都摆得下，没有多余的武器")
	var c := _c()
	var want := {MIMIC: ["knife", "longsword"], BEAT: ["beat_hammer"], HAULER: ["short_pick"]}
	for id: StringName in WHERE:
		var bad: Array = []
		for tier in 4:
			for i in 15:
				var built := Trio._build(c, id, tier, i)
				var arms := Trio._ids(built["content"]).filter(func(x: String) -> bool: return c.items.get_def(StringName(x)).has_tag(&"weapon"))
				arms.sort()
				if arms != want[id] or not EnemyKit.unplaced_items(built["content"], c.items).is_empty():
					bad.append([tier, i, arms])
		t.eq(bad, [], "%s" % id)


static func run_wins(t: TestCase) -> void:
	t.begin("ELITE-01 · 三套行装各打 60 场：每名至少两套有得赢，三名的高低顺序各不相同")
	var c := _c()
	var orders := {}
	for id: StringName in WHERE:
		var got := {}
		for kit: String in KITS:
			got[kit] = _wins(t, c, id, KITS[kit])
		t.check(got.values().filter(func(w: int) -> bool: return w > 0).size() >= 2, "%s：%s" % [id, str(got)])
		var order := got.keys()
		order.sort_custom(func(a: String, b: String) -> bool: return int(got[a]) > int(got[b]))
		orders[str(order)] = str(got)
	t.eq(orders.size(), 3, "三种顺序：%s" % str(orders))
	var bait := _wins(t, c, MIMIC, KITS["匕首在上"])
	var hammer := _wins(t, c, MIMIC, HAMMER_TOP)
	@warning_ignore("integer_division")
	var gap := FIGHTS * 3 / 10
	t.check(bait >= hammer + gap, "同样三件：匕首在最上赢 %d，锤子在最上赢 %d" % [bait, hammer])


static func _flow(c: TestSupport.Content, chapter: StringName, slot := SLOT) -> GameFlow:
	var f := S.flow(c, slot)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	f.meta.grant_unlock(StringName("main:" + String(chapter)))
	return f


static func _begin(f: GameFlow, chapter: StringName, run_seed: int, entry := 0) -> RunState:
	var hard: DifficultyDef = null
	for d: DifficultyDef in GameFlow.load_difficulties():
		if d.level == 0:
			f.meta.grant_unlock(d.requires_unlock)
			hard = d
	var r := f.begin(f.chapter_of(chapter), null, run_seed, [], null, [], hard)
	if r != null:
		f.pick_spawn(r.map.entry_ids[mini(entry, r.map.entry_ids.size() - 1)])
		S.settle(f)
	return r


static func _any(r: RunState, type: StringName) -> MapNode:
	for id in r.map.node_ids():
		if r.map.get_node(id).type == type:
			return r.map.get_node(id)
	return r.current_node()


static func run_map(t: TestCase) -> void:
	t.begin("ELITE-01 · 各在自己那张图的精英点，别处没有；拿掉这一行重开同一种子，普通点一个字不差；读档不换人")
	check_map(t, {MIMIC: WHERE[MIMIC].slice(1), BEAT: WHERE[BEAT].slice(1), HAULER: WHERE[HAULER].slice(1)}, SLOT)


## 敌人 → [图, 敌池]：只在精英点、普通点不变、读档不换人（ELITE-02 也用）
static func check_map(t: TestCase, where: Dictionary, slot: String) -> void:
	var c := Base._content()
	for id: StringName in where:
		var chapter: StringName = where[id][0]
		var pool := c.enemies.pool(where[id][1])
		var rows := pool.entries.duplicate()
		var seen := 0
		var wrong: Array = []
		var moved: Array = []
		var reloaded: Array = []
		for run_seed in range(1, 9):
			var got := {}
			for with_row: bool in [false, true]:
				pool.entries.assign(rows if with_row else rows.filter(func(e: EnemyPoolEntry) -> bool: return e.enemy != id))
				S.cleanup(slot)
				var f := _flow(c, chapter, slot)
				var r := _begin(f, chapter, run_seed)
				if r == null:
					wrong.append([run_seed, "开不了局"])
					continue
				got[with_row] = {}
				for n in r.map.node_ids():
					var node := r.map.get_node(n)
					got[with_row][n] = [node.type, str(node.content)]
					if String(node.content.get("enemy", "")) == String(id):
						seen += 1
						if node.type != &"elite":
							wrong.append([run_seed, n, node.type])
				if with_row:
					f.save()
					var g := S.flow(c, slot, 10000.0, null, true)
					g.chapters = f.chapters
					g.meta = f.meta
					if g.continue_game():
						for n in g.run.map.node_ids():
							if String(r.map.get_node(n).content.get("enemy", "")) != String(g.run.map.get_node(n).content.get("enemy", "")):
								reloaded.append([run_seed, n])
					else:
						reloaded.append([run_seed, "续不了"])
			if got.size() == 2:
				for n in got[true]:
					if got[true][n][0] != &"elite" and got[true][n] != got[false][n]:
						moved.append([run_seed, n])
		pool.entries.assign(rows)
		t.eq(wrong, [], "%s：只在精英点" % id)
		t.eq(moved, [], "%s：别的点不变" % id)
		t.eq(reloaded, [], "%s：读档不换人" % id)
		t.check(seen > 0, "%s 出现了 %d 次" % [id, seen])
	S.cleanup(slot)


static func run_drops(t: TestCase) -> void:
	t.begin("ELITE-01 顺带 · 岩羊一半掉岩羊角，雷殿之主必掉雷殿核；拍锤、短镐不进随机来源")
	var c := _c()
	var horns := 0
	for i in 100:
		horns += 1 if (Trio._build(c, &"crag_ram", 1, i)["content"].get("spoils", []) as Array).has("ram_horn") else 0
		if i < 10:
			t.check((Trio._build(c, &"thunder_sovereign", 3, i)["content"].get("spoils", []) as Array).has("storm_core"), "雷殿核")
	t.check(horns >= 35 and horns <= 65, "岩羊角 %d / 100" % horns)
	for id: StringName in [&"beat_hammer", &"short_pick"]:
		t.check(c.items.get_def(id).has_tag(&"no_random_source"), String(id))
