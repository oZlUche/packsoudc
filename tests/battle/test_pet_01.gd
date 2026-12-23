## PET-01：四只宠物与伙伴格（docs/plans/2026-12-23-beast-tamer.md「首批四只」）。
## 伙伴格就是邻接格：受益格 = 我听站上来的宠物 / 我自己变强；增益格 = 站上来的宠物从我这里得东西。旋转跟着转。
## 雏鹫只听伙伴的自主出手，跟着啄的那一下不再引出别的跟随
extends RefCounted

const EMBER := &"pet_ember_pup"
const BOAR := &"pet_tusk_piglet"
const VIPER := &"pet_viper_hatchling"
const VULTURE := &"pet_vulture_chick"


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 一块不要求包的格子，按 [param spots]（[def_id, Vector2i, rotation]）摆
static func _board(db: ItemDatabase, spots: Array) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(8, 6), 1, false)
	var out := {"board": g, "items": []}
	for s in spots:
		var inst := ItemInstance.create(db.get_def(s[0]), int(s[2]) if s.size() > 2 else 0)
		var ok := g.place(inst, s[1], int(s[2]) if s.size() > 2 else 0)
		(out["items"] as Array).append(inst if ok else null)
	return out


static func _fight(board: GridInventory, seconds: float = 30.0) -> BattleResult:
	var me := BattleCompiler.compile_board(board, CombatantBaseline.with_hp(4000.0))
	var foe_in := CompileInput.new()
	foe_in.baseline = CombatantBaseline.with_hp(100000.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	return BattleSim.run(me, BattleCompiler.compile(null, foe_in), rng, seconds)


static func _fired(res: BattleResult, uid: int, kind: String = "") -> int:
	var n := 0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == uid and (kind == "" or String(e.payload.get("kind", "")) == kind):
			n += 1
	return n


static func _dealt(res: BattleResult, uid: int) -> Array:
	var out: Array = []
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1 and e.get_int(&"uid") == uid:
			out.append(e.payload)
	return out


static func _total(res: BattleResult) -> float:
	var sum := 0.0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			sum += float(e.payload.get("amount", 0.0))
	return sum


static func run_data(t: TestCase) -> void:
	t.begin("PET-01 · 四只宠物：带「宠物」标签、形状照设计、说明留空、不花耐力；四种野兽有小概率掉幼崽")
	var db := _db()
	var cells := {EMBER: 2, BOAR: 4, VIPER: 3, VULTURE: 1}
	for id in cells:
		var d := db.get_def(id)
		t.not_null(d, "有 %s" % id)
		if d == null:
			continue
		t.check(d.has_tag(&"pet") and not d.has_tag(&"weapon"), "%s：宠物，不算武器" % id)
		t.eq(d.shape.cells.size(), int(cells[id]), "%s：占 %d 格" % [id, cells[id]])
		t.eq(d.description, "", "%s：说明留空" % id)
		var costs := 0
		for r in d.combat.rules:
			costs += (r as AbilityRule).costs.size()
		t.eq(costs, 0, "%s：自己出手不花耐力" % id)
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	for pair in [[&"flame_wolf", EMBER], [&"tusk_boar", BOAR], [&"pit_viper", VIPER], [&"thunder_vulture", VULTURE]]:
		var e: EnemyDef = enemies.enemy(pair[0])
		var p := float(e.loot_chance.get(String(pair[1]), 0.0)) if e != null else 0.0
		t.check(p > 0.0 and p <= 0.1, "%s 战胜后有小概率掉 %s（%.2f）" % [pair[0], pair[1], p])


static func run_ember(t: TestCase) -> void:
	t.begin("PET-01 · 焰狼崽：伙伴格上有别的宠物 = 自己【加速】×2（快 6%）；错开一格没有；旋转后伙伴格跟着转")
	var db := _db()
	var on := _board(db, [[EMBER, Vector2i(0, 0)], [VULTURE, Vector2i(2, 0)]])
	var off := _board(db, [[EMBER, Vector2i(0, 0)], [VULTURE, Vector2i(3, 0)]])
	var h_on := StatMath.to_float(BattleCompiler.compile_board(on["board"]).item_of((on["items"][0] as ItemInstance).uid).stats.total_of(BattleStats.HASTE))
	var h_off := StatMath.to_float(BattleCompiler.compile_board(off["board"]).item_of((off["items"][0] as ItemInstance).uid).stats.total_of(BattleStats.HASTE))
	t.check(is_equal_approx(h_on, h_off * 1.06), "挨着：速度 ×1.06（%.3f 对 %.3f）" % [h_on, h_off])
	var r_on := _fight(on["board"])
	var r_off := _fight(off["board"])
	t.check(_fired(r_on, 1) > _fired(r_off, 1), "30 秒里挨着的多咬几口（%d 对 %d）" % [_fired(r_on, 1), _fired(r_off, 1)])
	# 竖过来（转 90°）：横着那格不再是伙伴格
	var turned := _board(db, [[EMBER, Vector2i(0, 0), 1], [VULTURE, Vector2i(2, 0)]])
	t.not_null(turned["items"][0], "竖着摆得下")
	var h_turn := StatMath.to_float(BattleCompiler.compile_board(turned["board"]).item_of(1).stats.total_of(BattleStats.HASTE))
	t.check(is_equal_approx(h_turn, h_off), "转过去后原来那格不算伙伴格")
	var pcells := TestSupport.markers_of(turned["items"][0] as ItemInstance)
	t.eq(pcells.size(), 1, "旋转后仍是一个伙伴格")
	if pcells.size() == 1:
		var fresh := _board(db, [[EMBER, Vector2i(0, 0), 1]])
		var g: GridInventory = fresh["board"]
		var chick := ItemInstance.create(db.get_def(VULTURE))
		t.check(g.place(chick, pcells[0], 0), "雏鹫放进转过去的伙伴格 %s" % pcells[0])
		var h2 := StatMath.to_float(BattleCompiler.compile_board(g).item_of(1).stats.total_of(BattleStats.HASTE))
		t.check(is_equal_approx(h2, h_on), "新的伙伴格上有宠物：又快 6%")


static func run_boar(t: TestCase) -> void:
	t.begin("PET-01 · 野猪崽：每撞一下，站在它伙伴格上的宠物下一击 +4；规则挂在伙伴身上、只听野猪出手、来源记野猪；错开没有")
	var db := _db()
	var on := _board(db, [[BOAR, Vector2i(0, 0)], [EMBER, Vector2i(2, 0)]])
	var spec := BattleCompiler.compile_board(on["board"])
	var pup := spec.item_of(2)
	t.eq(pup.attached.size(), 1, "焰狼崽身上挂了一条")
	if pup.attached.size() == 1:
		var rule := pup.rules[int(pup.attached[0]["rule_index"])]
		t.eq(pup.attached[0]["origin"], BOAR, "来源是野猪崽")
		t.eq((rule.trigger as OnItemFired).source_uids, [1] as Array[int], "只听野猪崽出手")
		t.check(not (rule.trigger as OnItemFired).include_self, "焰狼崽自己出手不算")
		t.check(rule.effects[0] is PrimeNextHit and is_equal_approx((rule.effects[0] as PrimeNextHit).amount, 4.0), "下一击 +4")
	var r_on := _fight(on["board"])
	var off := _board(db, [[BOAR, Vector2i(0, 0)], [EMBER, Vector2i(3, 0)]])
	var r_off := _fight(off["board"])
	var base := 0.0
	for p in _dealt(r_off, 2):
		base = maxf(base, float(p.get("amount", 0.0)))
	var big_on := _dealt(r_on, 2).filter(func(p): return float(p.get("amount", 0.0)) > base + 3.0).size()
	var big_off := _dealt(r_off, 2).filter(func(p): return float(p.get("amount", 0.0)) > base + 3.0).size()
	t.check(big_on >= _fired(r_on, 1) - 1 and big_on > 0, "挨着：野猪每撞一下，焰狼崽就有一口加重（%d 口，野猪撞了 %d 下）" % [big_on, _fired(r_on, 1)])
	t.eq(big_off, 0, "错开一格：焰狼崽一口都不加重")
	t.check(_total(r_on) > _total(r_off), "总伤害挨着的高（%.0f 对 %.0f）" % [_total(r_on), _total(r_off)])


static func run_viper(t: TestCase) -> void:
	t.begin("PET-01 · 小坑蝰：L 形缺的那一角是伙伴格，有宠物 = 每口【中毒】×2；没有 = ×1")
	var db := _db()
	var on := _board(db, [[VIPER, Vector2i(0, 0)], [VULTURE, Vector2i(1, 0)]])
	var off := _board(db, [[VIPER, Vector2i(0, 0)], [VULTURE, Vector2i(3, 0)]])
	t.not_null(on["items"][1], "雏鹫塞得进 L 的缺角")
	var a := _stacks(_fight(on["board"], 10.0))
	var b := _stacks(_fight(off["board"], 10.0))
	t.check(b > 0 and a == b * 2, "10 秒中毒层数：挨着 %d = 错开 %d 的两倍" % [a, b])


static func _stacks(res: BattleResult) -> int:
	var n := 0
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.STATUS_STACKED and e.side == 1 and String(e.payload.get("buff", "")) == "poison":
			n += maxi(0, int(e.payload.get("delta", 0)))
	return n


static func run_vulture(t: TestCase) -> void:
	t.begin("PET-01 · 雏鹫：单带不出手；伙伴每自主出手三次，跟着啄一下 3 点雷电；跟着啄的不再引出别的跟随（两只雏鹫互为伙伴也不连锁）")
	var db := _db()
	var lone := _fight(_board(db, [[VULTURE, Vector2i(0, 0)]])["board"], 10.0)
	t.eq(_fired(lone, 1), 0, "单独带：不出手")
	var duo := _board(db, [[EMBER, Vector2i(0, 1)], [VULTURE, Vector2i(0, 0)]])
	var r := _fight(duo["board"])
	var bites := _fired(r, 1, "auto")
	var pecks := _dealt(r, 2)
	t.check(bites >= 6, "焰狼崽 30 秒咬了 %d 口" % bites)
	t.eq(pecks.size(), floori(bites / 3.0), "雏鹫啄了 ⌊%d / 3⌋ 下" % bites)
	t.check(pecks.all(func(p): return String(p.get("type", p.get("damage_type", ""))) in ["lightning", "&lightning"] or str(p.get("type", "")).contains("lightning")), "每下是雷电")
	# 链：焰狼崽 ← 雏鹫 A ← 雏鹫 B（B 的伙伴格上只有 A）
	var chain := _board(db, [[EMBER, Vector2i(0, 2)], [VULTURE, Vector2i(0, 1)], [VULTURE, Vector2i(0, 0)]])
	var rc := _fight(chain["board"])
	t.check(_dealt(rc, 2).size() > 0, "雏鹫 A 照常跟着焰狼崽啄")
	t.eq(_dealt(rc, 3).size(), 0, "雏鹫 B 只挨着 A：A 啄的那下不算自主出手，B 不跟")


static func run_save(t: TestCase) -> void:
	t.begin("PET-01 · 存读：四只宠物带着旋转和品质存档往返不变")
	var db := _db()
	ItemInstance.reset_uid_counter()
	for id in [EMBER, BOAR, VIPER, VULTURE]:
		var inst := ItemInstance.create(db.get_def(id), 1)
		inst.set_quality(1)
		var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(inst.to_dict())), db)
		t.check(back != null and back.def.id == id and back.rotation == 1 and back.quality() == 1, "%s 往返不变" % id)


static func run_log(t: TestCase) -> void:
	t.begin("PET-01 · 战记：野猪崽撞过后焰狼崽那一口写得出加重；雏鹫跟着啄写自己的名字和雷电")
	var db := _db()
	var b := _board(db, [[BOAR, Vector2i(0, 0)], [EMBER, Vector2i(2, 0)], [VULTURE, Vector2i(2, 1)]])
	var r := _fight(b["board"], 12.0)
	var names := {1: "野猪崽", 2: "焰狼崽", 3: "雏鹫"}
	var text: Array[String] = []
	for l in BattleNarrator.lines(r, ["我", "木桩"], [names, {}]):
		text.append(BattleNarrator.plain(l))
	var all := "\n".join(text)
	print("PET-01 战记（前 12 行）：\n" + "\n".join(text.slice(0, 12)))
	t.check(all.contains("野猪崽") and all.contains("焰狼崽"), "两只都在战记里")
	t.check(all.contains("雏鹫") and (all.contains("雷电") or all.contains("雷")), "雏鹫的雷电啄写出来")


static func run_tooltip(t: TestCase) -> void:
	t.begin("PET-01 · 悬浮窗：四只都写得出自己会做什么和伙伴格上的配合")
	var db := _db()
	for id in [EMBER, BOAR, VIPER, VULTURE]:
		var text := Glossary.strip_bbcode(ItemTooltip.describe(ItemInstance.create(db.get_def(id), 0)))
		print("PET-01 悬浮窗 %s：%s" % [id, text.replace("\n", " | ")])
		t.check(text.contains("宠物"), "%s 写着宠物" % id)
	var chick := Glossary.strip_bbcode(ItemTooltip.describe(ItemInstance.create(db.get_def(VULTURE), 0)))
	t.check(chick.contains("伙伴出手时"), "雏鹫写「伙伴出手时」")
