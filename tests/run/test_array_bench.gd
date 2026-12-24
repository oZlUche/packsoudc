## BENCH-01 试阵台：和正式战斗同一个结果、真的那份一个字不动、只列打赢过的敌人、存成预设
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const Bench := preload("res://core/run/array_bench.gd")
const PREFIX := "array_bench"


static func _flow() -> GameFlow:
	var f := S.flow(TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties"]), PREFIX, 0.0)
	S.pass_tutorials(f)
	return f


static func _who(f: GameFlow, id: StringName) -> CharacterDef:
	return f.character_of(id)


static func _own(t: TestCase, f: GameFlow, ids: Array) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for id: StringName in ids:
		var inst := ItemInstance.create(f.items.get_def(id))
		inst.uid = f.meta.allocate_uid()
		t.check(f.meta.put_bag(inst) if BagRack.holds(inst.def) else f.meta.warehouse.try_add(inst, true), "放进 %s" % id)
		out.append(inst)
	return out


## 从旁边拿一件自动摆上
static func _put(t: TestCase, b: Bench, side: int, inst: ItemInstance) -> void:
	var copy := b.stocks[side].remove(inst.uid)
	t.check(copy != null and copy != inst and b.boards[side].try_add(copy, true), "摆上 %s" % inst.def.id)


static func run_open(t: TestCase) -> void:
	t.begin("BENCH-01 · 协会 50 声望开；只列打赢过的敌人，弱的在前")
	var f := _flow()
	f.meta.commissions.rep["society"] = 49
	t.check(not Bench.open_in(f.meta), "49 没开")
	f.meta.commissions.rep["society"] = 50
	t.check(Bench.open_in(f.meta), "50 开了")
	t.eq(Bench.foes(f.meta, f.enemies).size(), 0, "一场没赢过：没有人")
	f.meta.gallery.wins = {"butcher": 2, "raider": 1, "marksman": 0, "gone_enemy": 4}
	f.meta.core_kills = {"free_mode": ["grand_magus"]}
	f.meta.bark_memory = {"steam_turret": {"won": true, "by": ""}, "gear_golem": {"won": false, "by": ""}}
	var ids := Bench.foes(f.meta, f.enemies).map(func(e: EnemyDef) -> String: return String(e.id))
	ids.sort()
	t.eq(ids, ["butcher", "gear_golem", "grand_magus", "raider"], "赢过的四个")
	var strengths := Bench.foes(f.meta, f.enemies).map(func(e: EnemyDef) -> int: return e.strength)
	var sorted := strengths.duplicate()
	sorted.sort()
	t.eq(strengths, sorted, "弱的在前")
	S.cleanup(PREFIX)


static func run_same(t: TestCase) -> void:
	t.begin("BENCH-01 · 两套各打一场：同一套两次一样，和正式开局打同一个敌人逐条一样；真的那份、全局的几样都原样")
	var f := _flow()
	var own := _own(t, f, [&"shortsword", &"knife", &"whetstone", &"field_rations", &"bag_leather"])
	var ch := _who(f, &"brutus")
	var b := Bench.open(f, ch)
	b.foe = &"butcher"
	t.check(not b.ready(0), "空的不能打")
	_put(t, b, 0, own[0])
	_put(t, b, 0, own[2])
	_put(t, b, 1, own[1])
	t.check(b.ready(0) and b.ready(1), "两套都摆了")
	t.check(b.stocks[1].has_item(own[0].uid) and not b.stocks[0].has_item(own[0].uid), "两套各算各的")
	var meta := JSON.stringify(f.meta.to_dict())
	var mark := ItemInstance._next_uid
	var archive := BattleArchive.enabled
	var a := b.fight(0)
	var other := b.fight(1)
	t.check(not a.is_empty() and not other.is_empty(), "都打成了")
	if a.is_empty() or other.is_empty():
		return
	t.eq(JSON.stringify(f.meta.to_dict()), meta, "局外一个字没动")
	t.eq(ItemInstance._next_uid, mark, "道具编号没动")
	t.check(f.run == null and ItemFavorites.source() == f.meta and Commissions.active == f.meta.commissions, "全局的指向还是真的那份")
	t.check(not FileAccess.file_exists(Bench.TMP + "_run.json") and not FileAccess.file_exists(Bench.TMP + "_meta.json") and not FileAccess.file_exists(Bench.TMP + "_map.json"), "没留下文件")
	t.eq(BattleArchive.enabled, archive, "战斗日志开关放回")
	var log_of := func(r: BattleResult) -> String: return JSON.stringify(r.to_dict())
	t.eq(log_of.call(b.fight(0)["result"]), log_of.call(a["result"]), "再打一次：逐条一样")
	t.check(log_of.call(other["result"]) != log_of.call(a["result"]), "两套不一样")
	t.check(not (a["top"] as Array).is_empty() and String(a["top"][0]["name"]) == Names.of(own[0].def), "伤害最多的是短剑")
	t.check(a["seconds"] > 0.0 and (a["top"] as Array).size() <= Bench.TOP, "秒数、最多三件")

	# 正式的一局：同一张三点小图、同一个敌人、同一套摆法、同一个种子
	var layout := RunState.layout_of(b.boards[0])
	t.eq(MapPreset.save(Bench._map(), "user://array_bench_real.json"), OK, "小图")
	var c := f.chapter_of(&"free_mode").on_fixed_map("user://array_bench_real.json")
	c.intro_event = &""
	c.departure_event = &""
	c.opening_qual_pick = false
	c.main_role = &""
	f.playtest_all_characters = true
	t.not_null(f.begin(c, null, Bench.SEED, [] as Array[int], ch, layout, null, &"", 0, Bench.SPAWN), "正式开局")
	var node := f.run.map.get_node(Bench.TARGET)
	node.type = &"battle"
	node.content = Bench.foe_content(f, f.enemies.enemy(&"butcher"))
	t.eq(int(node.content["strength"]), Bench.STRENGTH, "一档")
	t.check(f.step_to(Bench.TARGET) and f.start_battle(), "正式开打")
	t.eq(log_of.call(f.last_payload["result"]), log_of.call(a["result"]), "和正式战斗逐条一样")
	f.run.dispose()
	f.run = null
	DirAccess.remove_absolute("user://array_bench_real.json")
	S.cleanup(PREFIX)


static func run_uses(t: TestCase) -> void:
	t.begin("BENCH-01 · 箭、魔晶石、药这些会用掉的：打完一件不少；每个角色都开得了")
	var f := _flow()
	var own := _own(t, f, [&"shortbow", &"arrows", &"bandage", &"bag_leather", &"bag_leather"])
	f.meta.gallery.wins = {"raider": 3}
	var before := JSON.stringify(f.meta.to_dict())
	for ch: CharacterDef in f.characters:
		var b := Bench.open(f, ch)
		b.foe = &"raider"
		for inst in own.slice(0, 3):
			var copy := b.stocks[0].remove(inst.uid)
			if copy != null and not b.boards[0].try_add(copy, true):
				b.stocks[0].rescue(copy)
		t.check(not b.fight(0).is_empty(), "%s 打成了" % ch.id)
	t.eq(JSON.stringify(f.meta.to_dict()), before, "弹药、药品、胜场、图鉴、委托、成就都没动")
	S.cleanup(PREFIX)


static func run_copy_and_save(t: TestCase) -> void:
	t.begin("BENCH-01 · 照抄另一套、清空、存成预设：存读一样，坏的整份丢掉，没存过不写键")
	var f := _flow()
	var own := _own(t, f, [&"shortsword", &"whetstone"])
	var b := Bench.open(f, _who(f, &"brutus"))
	_put(t, b, 0, own[0])
	_put(t, b, 0, own[1])
	b.copy_from(0)
	t.eq(b.rows(1), b.rows(0), "照抄：位置一样")
	t.check(not b.stocks[1].has_item(own[0].uid), "抄过去的不再躺在旁边")
	b.reset(1)
	b.foe = &"butcher"
	b.fight(0)
	t.check(b.fresh(0), "刚打完的结果算数")
	b.foe = &"raider"
	t.check(not b.fresh(0), "换了对手就不算")
	b.foe = &"butcher"
	f.meta.warehouse.remove(own[1].uid)
	b.resync()
	t.eq(b.rows(0).map(func(r: Dictionary) -> int: return r["uid"]).has(own[1].uid), false, "仓库里没了的，这一套里也没了")
	t.check(b.ready(0) and not b.fresh(0), "别的还在，旧结果不算了")
	f.meta.warehouse.try_add(own[1], true)
	b.resync()
	t.check(not b.ready(1) and b.stocks[1].has_item(own[0].uid) and b.ready(0), "清空只清这一套")
	t.check(not f.meta.to_dict().has("bench_carry"), "没存过不写键")
	t.check(b.save_preset(0), "存上了")
	t.eq(f.meta.bench_carry["rows"], b.rows(0), "存的就是这一套")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta_rules, f.tech_defs)
	t.eq(back.bench_carry, f.meta.bench_carry, "存读一样")
	t.eq(MetaState._bench_carry_of({"rows": [{"id": "shortsword"}]}), {}, "坏的丢掉")
	S.cleanup(PREFIX)


static func run_node(t: TestCase) -> void:
	t.begin("BENCH-01 · 协会 50 那个节点：到线提示一次，说明有中英文")
	var fac := Commissions.faction(&"society")
	t.eq(Commissions.crossed(fac, 0, 200).filter(func(x: Dictionary) -> bool: return x["id"] == "array_bench").size(), 1, "一次")
	t.check(Commissions.crossed(fac, 49, 50).any(func(x: Dictionary) -> bool: return x["id"] == "array_bench"), "正好 50")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.check(not Commissions.node_text(Commissions.node_of(fac, &"array_bench")).begins_with("node."), lang)
	UiText.lang = keep
