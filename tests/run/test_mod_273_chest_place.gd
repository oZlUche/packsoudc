## MOD-273 普通宝箱生成与随机点揭晓的一致性（[Mod273Config] [Mod273Place] [Mod273Run]）：真实 free_mode / 发条沙漏章节的开局图，
## 原 ChestPlacer.roll / roll_one 与原 NodeEvents.reveal；批量与单点同种子同结果，缺规则、空皮肤、预设、已开、精英留箱、坏预设、再访、节点顺序变化，
## 批量跳过非宝箱、重复不重抽、读回原结果、别的点与全局随机流不动。
extends RefCounted

const KEY := ChestPlacer.KEY


static func _run(chapter: String, seed_: int) -> RunState:
	var c := TestSupport.load_content(chapter, ["buffs"])
	return RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)


static func _rules(run: RunState) -> ChestRules:
	return run.node_rules.chest if run.node_rules != null else null


## 图副本，宝箱点的内容键抹掉（等于开局布箱前）
static func _stripped(g: MapGraph) -> MapGraph:
	var copy := MapGraph.from_dict(g.to_dict())
	for id in copy.node_ids():
		if copy.get_node(id).type == &"chest":
			copy.get_node(id).content.erase(KEY)
	return copy


static func _chest_ids(g: MapGraph) -> Array[int]:
	var out: Array[int] = []
	for id in g.node_ids():
		if g.get_node(id).type == &"chest":
			out.append(id)
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-273 · 开关：缺省开，关 / 非布尔只停核对，未知键留着，存读")
	t.eq(Mod273Config.from({}).why(), "", "缺省开")
	t.eq(Mod273Config.from({"chest.place_check": false}).why(), "off", "关")
	t.eq(Mod273Config.from({"chest.place_check": 1}).why(), "invalid", "非布尔")
	t.eq(Mod273Config.from({"chest.place_check": true, "x": 2}).unknown, {"x": 2}, "未知键留着")
	var p := Mod273Place.new(Mod273Config.from({"chest.place_check": false}))
	t.eq(Mod273Run.restore(Mod273Run.save(p)).cfg.why(), "off", "存读")
	t.eq(Mod273Run.restore({}).cfg.why(), "", "旧档：开")


static func run_real_batch(t: TestCase) -> void:
	t.begin("MOD-273 · 真实章节图：开局原 roll 布下的每个宝箱 = 本服务在副本上算的；抹掉后重布逐点相同、别的点一字不动；再布一次不重抽")
	for pair in [["free_mode", 4], ["free_mode", 14], ["clockwork_hourglass", 6]]:
		var run := _run(pair[0], pair[1])
		var g := run.map
		var skin: StringName = run.chapter.chest_skin
		var ids := _chest_ids(g)
		t.check(ids.size() > 0, "%s 种子 %d：有宝箱点 %d 个" % [pair[0], pair[1], ids.size()])
		var same := 0
		for id in ids:
			var plan := Mod273Place.plan_one(g.get_node(id), _rules(run), skin)
			if plan == ChestPlacer.chest_of(g.get_node(id)):
				same += 1
		t.eq(same, ids.size(), "%s：开局布的 = 副本算的" % pair[0])
		var copy := _stripped(g)
		var p := Mod273Place.new()
		var res := p.place_all(copy, _rules(run), skin)
		t.eq([bool(res["ok"]), (res["placed"] as Array).size(), res["diff"]], [true, ids.size(), []], "%s：重布全中、无差" % pair[0])
		t.eq(JSON.stringify(copy.to_dict(), "", true), JSON.stringify(g.to_dict(), "", true), "%s：重布后整张图与开局一样" % pair[0])
		var again := p.place_all(copy, _rules(run), skin)
		t.eq([(again["placed"] as Array).size(), (again["skipped"] as Dictionary).size()], [0, ids.size()], "%s：再布不重抽、全跳过（kept）" % pair[0])
		t.eq(p.check(copy, _rules(run), skin), [] as Array[String], "%s：对账无差" % pair[0])


static func run_single_vs_batch(t: TestCase) -> void:
	t.begin("MOD-273 · 单点与批量同种子同结果：每个宝箱点在一份副本上单点揭、在另一份上批量布，档与皮肤相同")
	var run := _run("free_mode", 11)
	var skin: StringName = run.chapter.chest_skin
	var a := _stripped(run.map)
	var b := _stripped(run.map)
	Mod273Place.new().place_all(a, _rules(run), skin)
	var p := Mod273Place.new()
	var same := 0
	var ids := _chest_ids(b)
	for id in ids:
		var r := p.reveal(b.get_node(id), _rules(run), skin)
		if bool(r["ok"]) and r["chest"] == ChestPlacer.chest_of(a.get_node(id)):
			same += 1
	t.eq(same, ids.size(), "单点 %d 个 = 批量" % ids.size())


static func run_real_reveal(t: TestCase) -> void:
	t.begin("MOD-273 · 随机点首次揭成宝箱（原 NodeEvents.reveal）：揭出的宝箱 = 本服务按同一节点种子、档位、危险度、章节皮肤算的；同样的点做成宝箱点批量布也一样")
	var found := 0
	for seed_ in range(1, 30):
		var run := _run("free_mode", seed_)
		for id in run.map.node_ids():
			var node := run.map.get_node(id)
			if node.type != &"random" or String(node.content.get("resolved_type", "")) != "":
				continue
			var before := MapNode.from_dict(node.to_dict())
			if found == 0:
				t.eq(Mod273Place.state_of(before), "hidden", "没揭：hidden")
			if run.events.reveal(node) != &"chest":
				continue
			found += 1
			var plan := Mod273Place.plan_one(node, run.events.chest_rules(), run.events.chest_skin)
			t.eq(ChestPlacer.chest_of(node), plan, "种子 %d 点 %d：原揭晓布的 = 本服务算的" % [seed_, id])
			var as_chest := MapNode.from_dict(before.to_dict())
			as_chest.type = &"chest"
			var g := MapGraph.new()
			g.add_node(as_chest)
			Mod273Place.new().place_all(g, run.events.chest_rules(), run.events.chest_skin)
			t.eq(ChestPlacer.chest_of(as_chest), ChestPlacer.chest_of(node), "同一点做成宝箱点批量布：一样")
			t.eq(Mod273Place.new().reveal(node, run.events.chest_rules(), run.events.chest_skin)["why"], "kept", "再访：读回、不重抽")
			if found >= 3:
				return
	t.check(found > 0, "找到随机点揭成宝箱（%d）" % found)


static func _node(id: int, seed_: int, tier: int, danger: int, type: StringName = &"chest") -> MapNode:
	var n := MapNode.new()
	n.id = id
	n.type = type
	n.content_seed = seed_
	n.tier = tier
	n.danger = danger
	return n


static func run_rules_skin(t: TestCase) -> void:
	t.begin("MOD-273 · 缺规则 / 空皮肤：缺规则用默认 ChestRules（与原一样），空皮肤按 ruins；高危加档；档位超表长按最后一行")
	var p := Mod273Place.new()
	var n := _node(1, 4242, 1, 0)
	var r := p.reveal(n, null, &"")
	var ref := _node(1, 4242, 1, 0)
	ChestPlacer.roll_one(ref, ChestRules.new(), &"ruins")
	t.eq([bool(r["ok"]), r["chest"]], [true, ChestPlacer.chest_of(ref)], "缺规则 = 默认规则；空皮肤 = ruins")
	t.eq(String(r["chest"]["skin"]), "ruins", "皮肤 ruins")
	var hot := _node(2, 4242, 1, 2)
	p.reveal(hot, null, &"x")
	t.eq(int(ChestPlacer.chest_of(hot)["rarity"]), mini(5, int(r["chest"]["rarity"]) + 1), "同种子高危：加一档")
	var deep := _node(3, 77, 9, 0)
	var last := _node(3, 77, 2, 0)
	t.eq(Mod273Place.plan_one(deep, null, &"a"), Mod273Place.plan_one(last, null, &"a"), "档位 9 = 最后一行（档位 2）")


static func run_kept_states(t: TestCase) -> void:
	t.begin("MOD-273 · 预设 / 已开 / 精英留箱：原样保留不重抽；坏预设（不是字典）本服务不布、报 bad_preset —— 原 roll_one 会盖掉（观察，交检验线）")
	var p := Mod273Place.new()
	var preset := _node(1, 5, 0, 0)
	preset.content[KEY] = {"rarity": 4, "skin": "gold"}
	var opened := _node(2, 6, 0, 0)
	opened.content[KEY] = {"rarity": 1, "skin": "ruins", "opened": true}
	var elite := _node(3, 7, 0, 0, &"elite")
	ChestPlacer.place_elite(elite, 3, &"ruins", &"knife")
	var bad := _node(4, 8, 0, 0)
	bad.content[KEY] = "rare"
	var g := MapGraph.new()
	for n in [preset, opened, elite, bad]:
		g.add_node(n)
	var res := p.place_all(g, null, &"ruins")
	t.eq([res["placed"], res["skipped"]], [[], {1: "kept", 2: "opened", 4: "bad_preset"}], "批量：都跳过（精英点不是宝箱类型，不在范围）")
	t.eq([ChestPlacer.chest_of(preset), ChestPlacer.chest_of(opened), ChestPlacer.prize_of(elite), bad.content[KEY]],
		[{"rarity": 4, "skin": "gold"}, {"rarity": 1, "skin": "ruins", "opened": true}, &"knife", "rare"], "原样")
	t.eq([p.reveal(preset, null, &"x")["why"], p.reveal(opened, null, &"x")["why"], p.reveal(elite, null, &"x")["why"], p.reveal(bad, null, &"x")["why"]],
		["kept", "opened", "elite", "bad_preset"], "单点：读回 / 拒")
	t.eq(bad.content[KEY], "rare", "坏预设本服务不动")
	var orig := _node(4, 8, 0, 0)
	orig.content[KEY] = "rare"
	t.check(ChestPlacer.roll_one(orig, null, &"ruins") and ChestPlacer.chest_of(orig).has("rarity"), "原 roll_one：坏预设被盖成新抽的（观察）")
	t.eq(p.check(g, null, &"ruins"), [] as Array[String], "对账：坏预设不算空宝箱（状态不是 new）")


static func run_order(t: TestCase) -> void:
	t.begin("MOD-273 · 节点顺序变化：同样的点倒着加进图，批量结果逐点相同（只看节点自己的种子）")
	var a := MapGraph.new()
	var b := MapGraph.new()
	var specs := [[1, 11, 0, 0], [2, 22, 1, 0], [3, 33, 2, 2], [4, 44, 1, 1], [5, 55, 0, 3]]
	for s in specs:
		a.add_node(_node(s[0], s[1], s[2], s[3]))
	specs.reverse()
	for s in specs:
		b.add_node(_node(s[0], s[1], s[2], s[3]))
	Mod273Place.new().place_all(a, ChestRules.new(), &"ruins")
	Mod273Place.new().place_all(b, ChestRules.new(), &"ruins")
	var same := 0
	for id in a.node_ids():
		if ChestPlacer.chest_of(a.get_node(id)) == ChestPlacer.chest_of(b.get_node(id)):
			same += 1
	t.eq(same, 5, "5 个点全同")


static func run_skip_and_stream(t: TestCase) -> void:
	t.begin("MOD-273 · 批量跳过非宝箱（内容一字不动）；随机点没揭 / 非宝箱单点拒；全局随机流与本局 RunRNG 不动")
	var run := _run("free_mode", 9)
	var copy := _stripped(run.map)
	var before := {}
	for id in copy.node_ids():
		if copy.get_node(id).type != &"chest":
			before[id] = JSON.stringify(copy.get_node(id).content, "", true)
	seed(12345)
	var want := randi()
	var rng_before := JSON.stringify(run.rng.to_dict())
	seed(12345)
	var res := Mod273Place.new().place_all(copy, _rules(run), run.chapter.chest_skin)
	t.eq(randi(), want, "全局随机流没被吃")
	t.eq(JSON.stringify(run.rng.to_dict()), rng_before, "本局 RunRNG 不动")
	var moved := 0
	for id in before:
		if JSON.stringify(copy.get_node(id).content, "", true) != before[id]:
			moved += 1
	t.eq([bool(res["ok"]), moved], [true, 0], "非宝箱 %d 个一字不动" % before.size())
	var p := Mod273Place.new()
	t.eq(p.reveal(_node(9, 1, 0, 0, &"random"), null, &"")["why"], "hidden", "随机点没揭：拒")
	t.eq(p.reveal(_node(9, 1, 0, 0, &"battle"), null, &"")["why"], "not_chest", "战斗点：拒")
	t.eq(p.reveal(null, null, &"")["why"], "no_node", "没点：拒")


static func run_save_check(t: TestCase) -> void:
	t.begin("MOD-273 · 存读与对账：布过的点登记（批量 / 揭晓），存读后对账无差；有人改了档 → changed；点被换种子 → gone；宝箱点空着 → empty_chest")
	var run := _run("free_mode", 14)
	var g := _stripped(run.map)
	var p := Mod273Place.new()
	p.place_all(g, _rules(run), run.chapter.chest_skin)
	var n := _node(900, 31, 1, 0, &"random")
	n.content["resolved_type"] = "chest"
	g.add_node(n)
	p.reveal(n, _rules(run), run.chapter.chest_skin)
	var back := Mod273Run.restore(JSON.parse_string(JSON.stringify(Mod273Run.save(p))))
	t.eq(back.book.size(), _chest_ids(g).size() + 1, "登记数 = 宝箱点 + 揭出的 1 个")
	t.eq(String(back.book["900@31"]["via"]), "reveal", "揭出的记 reveal")
	t.eq(back.check(g, _rules(run), run.chapter.chest_skin), [] as Array[String], "存读后对账无差")
	var ids := _chest_ids(g)
	(g.get_node(ids[0]).content[KEY] as Dictionary)["rarity"] = (int(g.get_node(ids[0]).content[KEY]["rarity"]) + 1) % 6
	g.get_node(ids[1]).content_seed += 1
	var blank := _node(901, 3, 0, 0)
	g.add_node(blank)
	var bad := back.check(g, _rules(run), run.chapter.chest_skin)
	t.check(bad.has("%d@%d:changed" % [ids[0], g.get_node(ids[0]).content_seed]), "改了档：changed")
	t.check(bad.has("%d@%d:gone" % [ids[1], g.get_node(ids[1]).content_seed - 1]), "换了种子：gone")
	t.check(bad.has("901:empty_chest"), "宝箱点空着：empty_chest")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-273 · 关 / 非布尔：照原 roll / roll_one 直走（不登记、不核对）—— 结果与开着一样")
	var run := _run("free_mode", 4)
	for raw in [{"chest.place_check": false}, {"chest.place_check": "on"}]:
		var g := _stripped(run.map)
		var p := Mod273Place.new(Mod273Config.from(raw))
		var res := p.place_all(g, _rules(run), run.chapter.chest_skin)
		t.eq(JSON.stringify(g.to_dict(), "", true), JSON.stringify(run.map.to_dict(), "", true), "%s：与开局一样" % str(raw))
		t.eq([String(res["why"]).begins_with("plain:"), p.book.size()], [true, 0], "直走、不登记")
		var bad := _node(4, 8, 0, 0)
		bad.content[KEY] = "rare"
		p.reveal(bad, null, &"ruins")
		t.check(bad.content[KEY] is Dictionary, "关着：坏预设照原样被盖")
