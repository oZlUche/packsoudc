## COLLECTOR-08 收藏家【展品图录】Ⅱ、Ⅲ 与【悬赏令】：13–24 各触发一次、差一件不亮不触发；静态装柜核对表逐行；
## 结算先后；悬赏令一次雇一名、钱只扣一次、提前打完不退、只管一战
extends RefCounted

const Cat := preload("res://core/run/roles/collector_catalog.gd")
const PS := preload("res://core/run/roles/private_shop.gd")
const Base := preload("res://tests/run/test_collector_catalog.gd")
const H := preload("res://tests/battle/test_effect_system.gd")
const Support := preload("res://tests/run/flow_support.gd")
const ONE := StatMath.ONE
const HP := BattleStats.RES_HP
const ARMOR := BattleStats.RES_ARMOR
const LETTERS := {"金": &"metal", "木": &"wood", "石": &"stone", "布": &"cloth", "草": &"herb", "晶": &"gem", "骨": &"bone",
	"皮": &"leather", "陶": &"clay", "肉": &"flesh"}
## 设计稿的需求列
const NEEDS := {"clockwork": "金金金金布布", "wicker": "木木木木草皮", "pavise": "石石石石金", "prism": "晶晶晶晶金金木木",
	"salve": "陶陶陶陶草草木木", "banner": "骨皮皮肉肉", "hush": "布布布布木晶", "rivet": "皮皮皮皮金石", "antidote": "草草草草布陶",
	"fang": "骨骨骨骨晶肉", "smoke": "肉肉肉肉草骨", "chime": "金木石布草晶"}


static func _have(letters: String) -> Dictionary:
	var out := {}
	for c in letters:
		var m: StringName = LETTERS[c]
		out[m] = int(out.get(m, 0)) + 1
	return out


static func _values(letters: String, tier: int = 3) -> Dictionary:
	return Cat.values(Cat.lit(_have(letters), tier))


## 只留 [param keys] 这几条（看单条效果用）；没亮的不会凭空出现
static func _only(letters: String, keys: Array) -> Dictionary:
	var all := _values(letters)
	var out := {}
	for k in keys:
		if all.has(k):
			out[k] = all[k]
	return out


static func _me(ctx: BattleContext) -> CombatantRuntime:
	return ctx.sides[0] as CombatantRuntime


static func _armored(ex: Dictionary, armor: int, items: Array = []) -> CombatantSpec:
	var s := Base._player(ex, items)
	s.baseline.set_base(BattleStats.MAX_ARMOR, armor * ONE)
	return s


static func _hurt(ctx: BattleContext, side: int, points: int, route: int = DamagePacket.Route.EFFECT) -> void:
	DamageResolver.deal(ctx, ctx.sides[side], points * ONE, DamageTypes.PHYSICAL, 1 - side, 0, route, "test")


static func run_table(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 十二条需求与强化照表：凑够就亮，少任何一件都不亮；要到对应的图录级别；强化各计两次")
	for key in NEEDS:
		var need := String(NEEDS[key])
		var tier := 2 if NEEDS.keys().find(key) < 6 else 3
		t.check(_values(need).has(key), "%s 凑够就亮" % key)
		t.check(not _values(need, tier - 1).has(key), "%s 图录级别不够不亮" % key)
		for i in need.length():
			t.check(not _values(need.erase(i)).has(key), "%s 少一件%s不亮" % [key, need[i]])
	var full := {}
	for c in LETTERS:
		full[LETTERS[c]] = 9
	var v := Cat.values(Cat.lit(full, 3))
	t.eq(v.size(), 24, "全满：二十四条都亮")
	var most := {"clockwork": {"dmg": 16, "every": 4}, "wicker": {"armor": 5, "gap_ms": 2000}, "pavise": {"armor": 16}, "prism": {"extra": 2},
		"salve": {"cap": 6}, "banner": {"pct": 12}, "hush": {"times": 3}, "rivet": {"cut": 4}, "antidote": {"stacks": 2, "every_ms": 4000},
		"fang": {"dmg": 10}, "smoke": {"heal": 16}, "chime": {"pct": 18, "every_ms": 6000}}
	for key in most:
		t.eq(v[key], most[key], "%s 强化各计到两次" % key)
	t.eq(Cat.COMBOS.filter(func(c: Dictionary) -> bool: return bool(c.get("weapon", false))).map(func(c: Dictionary) -> String: return String(c["no"])),
		["08", "12", "13", "18", "22", "24"], "这几条要柜外武器")


static func run_static_rows(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 设计稿「静态装柜核对」逐行")
	var rows := [["金金木木石晶晶", ["01", "02", "05", "08", "09"]], ["金金木木石晶晶晶晶", ["01", "02", "05", "08", "09", "16"]],
		["木木草草皮肉陶陶布", ["03", "07", "10"]], ["金金石石石石晶晶皮皮皮皮", ["02", "05", "15", "20"]],
		["骨骨骨骨肉肉肉肉草晶皮皮", ["06", "18", "22", "23"]]]
	for row in rows:
		var lit := Cat.lit(_have(row[0]), 3)
		t.eq(Cat.COMBOS.filter(func(c: Dictionary) -> bool: return lit.has(c["key"])).map(func(c: Dictionary) -> String: return String(c["no"])), row[1], String(row[0]))
	t.eq(int(_values(rows[1][0])["cannon"]["pct"]), 50, "第二行：炮伤 50%")
	t.eq(int(_values(rows[1][0])["echo"]["pct"]), 45, "第二行：留声机 45%")
	t.eq(int(_values(rows[2][0])["incense"]["heal"]), 6, "第三行：每 4 秒治 6")
	t.eq([int(_values(rows[3][0])["wall"]["armor"]), int(_values(rows[3][0])["pavise"]["armor"])], [24, 12], "第四行：开场 24 甲，破甲回补 12")
	t.eq([int(_values(rows[4][0])["feast"]["dmg"]), int(_values(rows[4][0])["smoke"]["heal"])], [22, 12], "第五行：追击 22，治疗 12")


static func run_weapons(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 发条盒每 4 次自主发动射一针；狩猎旗半血以下加伤；兽牙串追加一次不积累；百宝钟缩短剩余等待")
	for lit: bool in [true, false]:
		var ex := _only("金金金金布布" if lit else "金金金金布", ["clockwork"])
		var ctx := Base._ctx(Base._player(ex, [Base._gun(1, 1.0, 10.0), Base._gun(2, 3.0, 5.0)]), Base._foe(1000.0))
		H._advance_to(ctx, 2.9)
		t.eq(Base._hp(ctx, 1), 980 * ONE, "发条盒：两次还没到")
		H._advance_to(ctx, 3.0)
		t.eq(Base._hp(ctx, 1), (965 - (12 if lit else 0)) * ONE, "两把枪合计第 4 次：%s" % ("飞针 12" if lit else "差一件，没有飞针"))
	for lit: bool in [true, false]:
		var ex := _only("骨皮皮肉肉" if lit else "骨皮皮肉", ["banner"])
		var ctx := Base._ctx(Base._player(ex, [Base._gun(1, 1.0, 50.0)]), Base._foe(100.0))
		H._advance_to(ctx, 1.0)
		t.eq(Base._hp(ctx, 1), 50 * ONE, "狩猎旗：满血不加；正好一半")
		var foe := ctx.sides[1] as CombatantRuntime
		_hurt(ctx, 1, 1)
		t.eq(Base._hp(ctx, 1), 49 * ONE, "没有来源武器的伤害不加")
		DamageResolver.deal(ctx, foe, 25 * ONE, DamageTypes.PHYSICAL, 0, 1, DamagePacket.Route.ATTACK, "")
		t.eq(Base._hp(ctx, 1), (22 if lit else 24) * ONE, "低于一半：25 %s" % ("加 8% 打 27" if lit else "照原样"))
	for lit: bool in [true, false]:
		var ex := _only("骨骨骨骨晶肉" if lit else "骨骨骨骨晶", ["fang"])
		var ctx := Base._ctx(Base._player(ex, [Base._gun(1, 1.0, 10.0)]), Base._foe(1000.0))
		H._advance_to(ctx, 1.0)
		t.eq(Base._hp(ctx, 1), 990 * ONE, "兽牙串：没掉过血不追加")
		_hurt(ctx, 0, 3)
		_hurt(ctx, 0, 3)
		H._advance_to(ctx, 2.0)
		t.eq(Base._hp(ctx, 1), (980 - (6 if lit else 0)) * ONE, "掉两次血只追加一次")
		H._advance_to(ctx, 3.0)
		t.eq(Base._hp(ctx, 1), (970 - (6 if lit else 0)) * ONE, "再下一击不追加")
	for lit: bool in [true, false]:
		var ex := _only("金木石布草晶" if lit else "金木石布草", ["chime"])
		var ctx := Base._ctx(Base._player(ex, [Base._gun(1, 8.0, 10.0)]), Base._foe(1000.0))
		H._advance_to(ctx, 7.75)
		t.eq(Base._hp(ctx, 1), 1000 * ONE, "百宝钟：还没到")
		H._advance_to(ctx, 7.76)
		t.eq(Base._hp(ctx, 1), (990 if lit else 1000) * ONE, "第 6 秒剩 2 秒缩短 12%：7.76 秒出手" if lit else "差一件：照原来 8 秒")
		H._advance_to(ctx, 8.0)
		t.eq(Base._hp(ctx, 1), 990 * ONE, "8 秒前后各只出手一次")


static func run_armor(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 藤编甲听实治、2 秒一次；重盾座首次破甲；药瓮转溢出；铆钉带看击前护甲")
	for lit: bool in [true, false]:
		var ctx := Base._ctx(Base._player(_only("木木木木草皮" if lit else "木木木木草", ["wicker"])), Base._foe(1000.0))
		H._advance_to(ctx, 0.5)
		_me(ctx).heal(ctx, 5 * ONE)
		t.eq(Base._res(ctx, 0, ARMOR), 0, "藤编甲：满血没有实治")
		_hurt(ctx, 0, 20)
		_me(ctx).heal(ctx, 5 * ONE)
		_me(ctx).heal(ctx, 5 * ONE)
		t.eq(Base._res(ctx, 0, ARMOR), (3 if lit else 0) * ONE, "同一刻治两次只加一次甲")
	for lit: bool in [true, false]:
		var ctx := Base._ctx(_armored(_only("石石石石金" if lit else "石石石金", ["pavise"]), 5), Base._foe(1000.0))
		_hurt(ctx, 0, 4)
		t.eq(Base._res(ctx, 0, ARMOR), ONE, "重盾座：没破不补")
		_hurt(ctx, 0, 3)
		t.eq([Base._hp(ctx, 0), Base._res(ctx, 0, ARMOR)], [98 * ONE, (12 if lit else 0) * ONE], "首次破甲：掉 2 血，补 12")
		_hurt(ctx, 0, 12)
		t.eq(Base._res(ctx, 0, ARMOR), 0, "第二次破甲不再补")
	for lit: bool in [true, false]:
		var ex := _only("陶陶陶陶草草木木" if lit else "陶陶陶草草木木", ["incense", "salve", "flask"])
		var ctx := Base._ctx(Base._player(ex), Base._foe(1000.0))
		_hurt(ctx, 0, 2)
		H._advance_to(ctx, 4.0)
		t.eq([Base._hp(ctx, 0), Base._res(ctx, 0, ARMOR)], [100 * ONE, (4 if lit else 0) * ONE], "药瓮：治 6 缺 2，溢出 4 转甲")
		H._advance_to(ctx, 8.0)
		t.eq(Base._res(ctx, 0, ARMOR), (8 if lit else 0) * ONE, "满血溢出 6，每次最多 4")
	for lit: bool in [true, false]:
		var ctx := Base._ctx(_armored(_only("皮皮皮皮金石" if lit else "皮皮皮皮金", ["rivet"]), 5), Base._foe(1000.0))
		_hurt(ctx, 0, 1)
		t.eq(Base._res(ctx, 0, ARMOR), 4 * ONE, "铆钉带：不是直接攻击不减")
		_hurt(ctx, 0, 1, DamagePacket.Route.ATTACK)
		t.eq(Base._res(ctx, 0, ARMOR), (4 if lit else 3) * ONE, "1 点减到零为止")
		_hurt(ctx, 0, 10, DamagePacket.Route.ATTACK)
		t.eq(Base._hp(ctx, 0), (96 if lit else 93) * ONE, "击前有甲：少 2 点")
		_hurt(ctx, 0, 10, DamagePacket.Route.ATTACK)
		t.eq(Base._hp(ctx, 0), (86 if lit else 83) * ONE, "没甲了不减")


static func run_rest(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 散射镜最多待发一箭；消音帷免一次持续伤害；解毒囊每 5 秒去 2 层；熏肉架跟着猎宴")
	for lit: bool in [true, false]:
		var ex := _only("晶晶晶晶金金木木" if lit else "晶晶晶金金木木", ["crossbow", "cannon", "prism"])
		var ctx := Base._ctx(Base._player(ex), Base._foe(1000.0))
		H._advance_to(ctx, 1.0)
		t.eq(Base._hp(ctx, 1), 980 * ONE, "散射镜：开场没开过炮，只有两箭")
		_hurt(ctx, 0, 1)
		var at := Base._hp(ctx, 1)
		t.eq(at, 980 * ONE, "掉 1 血炮伤不足 1，不算开火")
		_hurt(ctx, 0, 11)
		_hurt(ctx, 0, 21)
		at = Base._hp(ctx, 1)
		t.check(at < 980 * ONE, "炮响了两次")
		H._advance_to(ctx, 4.0)
		t.eq(at - Base._hp(ctx, 1), (30 if lit else 20) * ONE, "下一轮%s" % ("多一箭" if lit else "还是两箭"))
		at = Base._hp(ctx, 1)
		H._advance_to(ctx, 8.0)
		t.eq(at - Base._hp(ctx, 1), 20 * ONE, "再下一轮回到两箭")
	var poison := load("res://data/buffs/poison.tres") as BuffDef
	for lit: bool in [true, false]:
		var ctx := Base._ctx(Base._player(_only("布布布布木晶" if lit else "布布布木晶", ["hush"])), Base._foe(1000.0))
		_hurt(ctx, 0, 5)
		t.eq(Base._hp(ctx, 0), 95 * ONE, "消音帷：不是持续伤害照扣")
		_hurt(ctx, 0, 5, DamagePacket.Route.DOT)
		t.eq(Base._hp(ctx, 0), (95 if lit else 90) * ONE, "首次持续伤害")
		_hurt(ctx, 0, 5, DamagePacket.Route.DOT)
		t.eq(Base._hp(ctx, 0), (90 if lit else 85) * ONE, "第二次照扣")
	for lit: bool in [true, false]:
		var ctx := Base._ctx(Base._player(_only("草草草草布陶" if lit else "草草草布陶", ["antidote"])), Base._foe(1000.0))
		_me(ctx).apply_buff(poison, 3, ctx.now)
		H._advance_to(ctx, 4.9)
		t.eq(_me(ctx).stacks_of(&"poison"), 3, "解毒囊：等满 5 秒")
		H._advance_to(ctx, 5.0)
		t.eq(_me(ctx).stacks_of(&"poison"), 1 if lit else 3, "第 5 秒去 2 层")
		H._advance_to(ctx, 10.0)
		t.eq(_me(ctx).stacks_of(&"poison"), 0 if lit else 3, "第 10 秒去掉剩下的")
	for lit: bool in [true, false]:
		var ctx := Base._ctx(Base._player(_only("骨骨肉肉肉肉草" if lit else "骨骨肉肉肉草", ["feast", "smoke"])), Base._foe(100.0))
		_hurt(ctx, 0, 50)
		_hurt(ctx, 1, 50)
		var feast := 16 + 3 * int(Cat.boosts(Cat.COMBOS[5], _have("骨骨肉"))[&"bone"])
		t.eq([Base._hp(ctx, 1), Base._hp(ctx, 0)], [(50 - feast) * ONE, (62 if lit else 50) * ONE], "熏肉架：猎宴追击时回 12")
		_me(ctx).resources.change(HP, -10 * ONE, BattleEvent.REASON_DAMAGE)
		_hurt(ctx, 1, 5)
		t.eq(Base._hp(ctx, 0), (52 if lit else 40) * ONE, "只跟随那一次")


static func run_order(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 先后：替身衣先减、铆钉带再减；重盾座先补甲、碎晶炮后补；倒下就停；同一份结果打两次一样")
	var ex := {"decoy": {"pct": 30}, "rivet": {"cut": 2}, "pavise": {"armor": 12}, "cannon": {"pct": 40}}
	var ctx := Base._ctx(_armored(ex, 5), Base._foe(1000.0))
	_hurt(ctx, 0, 30, DamagePacket.Route.ATTACK)     # 30 → 21 → 19；5 甲吃掉，掉 14；重盾座 12，炮补 14
	t.eq([Base._hp(ctx, 0), Base._res(ctx, 0, ARMOR), Base._hp(ctx, 1)], [86 * ONE, 26 * ONE, 995 * ONE], "掉 14 血，补 12+14 甲，炮伤 5")
	ctx = Base._ctx(_armored(ex, 5), Base._foe(1000.0))
	_hurt(ctx, 0, 500, DamagePacket.Route.ATTACK)
	t.eq([_me(ctx).is_alive(), Base._res(ctx, 0, ARMOR), Base._hp(ctx, 1)], [false, 0, 1000 * ONE], "倒下：不补甲、不开炮、不复活")
	var all := {}
	for c in LETTERS:
		all[LETTERS[c]] = 4
	var v := Cat.values(Cat.lit(all, 3))
	v["bounty"] = {"n": 3}
	var a := BattleSim.run_context(Base._ctx(Base._player(v, [Base._gun(1, 1.3, 9.0)]), Base._foe(700.0, 30, [Base._gun(9, 0.9, 12.0)])))
	var b := BattleSim.run_context(Base._ctx(Base._player(v, [Base._gun(1, 1.3, 9.0)]), Base._foe(700.0, 30, [Base._gun(9, 0.9, 12.0)])))
	t.eq([a.winner, a.duration, a.log.size()], [b.winner, b.duration, b.log.size()], "二十四条加射手：两次逐条一样")
	t.check(a.log.size() > 20, "真的打起来了")


static func run_bounty_battle(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 悬赏令：第 1、3、5 秒各一枪，雇几名开几枪，按开场最大生命 12%，照常过护甲")
	for n in [1, 2, 3]:
		var ctx := Base._ctx(Base._player({"bounty": {"n": n}}), Base._foe(105.0, 5))
		H._advance_to(ctx, 0.9)
		t.eq(Base._hp(ctx, 1), 105 * ONE, "1 秒前没动静")
		H._advance_to(ctx, 1.0)
		t.eq(Base._hp(ctx, 1), 98 * ONE, "105 的 12% 取整 12，先扣 5 甲")
		H._advance_to(ctx, 2.9)
		t.eq(Base._hp(ctx, 1), 98 * ONE, "第二枪前")
		H._advance_to(ctx, 3.0)
		t.eq(Base._hp(ctx, 1), (86 if n >= 2 else 98) * ONE, "第 3 秒")
		H._advance_to(ctx, 5.0)
		t.eq(Base._hp(ctx, 1), (98 - 12 * (n - 1)) * ONE, "第 5 秒")
		H._advance_to(ctx, 9.0)
		t.eq(Base._hp(ctx, 1), (98 - 12 * (n - 1)) * ONE, "之后不再开枪")


static func run_bounty_shop(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 悬赏令：没拿牌看不到；一名 80、最多三名；写进下一战、存读不变不重扣；打完就走不退钱；改信不再卖")
	var got := Base._begin(t, [])
	var flow := got[0] as GameFlow
	var rs := got[2] as RunState
	if rs == null:
		return
	rs.wallet.earn(1000, &"test")
	var ids := func() -> Array: return PS.rows(rs).map(func(r: Dictionary) -> StringName: return r["id"])
	t.check(not (ids.call() as Array).has(PS.BOUNTY), "没拿牌：没有这一行")
	t.check(PS.buy(PS.BOUNTY, rs) != "", "没拿牌：买不了")
	LevelModule.of(rs).taken["card_collector_bounty"] = 1
	t.eq((ids.call() as Array).slice(0, 3), [PS.ESCORT, PS.DOCTOR, PS.BOUNTY], "拿了牌：和护卫、医生同一页")
	t.eq(flow.open_private_shop(), "", "开店")
	var s := rs.events.current_shop
	if s == null:
		return
	var bal := rs.wallet.balance
	for n in 3:
		t.eq(String(s.buy_service.call(PS.BOUNTY)), "", "雇第 %d 名" % (n + 1))
		t.eq([bal - rs.wallet.balance, PS.shooters(rs)], [80 * (n + 1), n + 1], "合计 %d 金" % (80 * (n + 1)))
	t.check(String(s.buy_service.call(PS.BOUNTY)) != "", "雇满了不卖")
	t.eq(bal - rs.wallet.balance, 240, "没多扣")
	s.leave()
	t.eq(CollectorBattle.lit(rs.compile_player()).get("bounty", {}), {"n": 3}, "写进下一战")
	rs.compile_player()
	t.eq(bal - rs.wallet.balance, 240, "反复编译不再扣钱")
	t.eq(int((rs.to_dict()["exhibit"] as Dictionary)["bounty"]), 3, "跟着存档")
	rs.selected_faith = &"brute"
	t.check(not (ids.call() as Array).has(PS.BOUNTY), "改信：不再卖")
	t.eq(CollectorBattle.lit(rs.compile_player()).get("bounty", {}), {"n": 3}, "已经付过钱的照样来")
	rs.selected_faith = &""
	rs.events.battle_finished.emit(rs.current_node(), BattleResult.new(), true)
	t.eq([PS.shooters(rs), bal - rs.wallet.balance], [0, 240], "打完就走，不退钱")
	Support.cleanup(Base.PREFIX)


static func run_catalog_levels(t: TestCase) -> void:
	t.begin("COLLECTOR-08 · 图录选三次，每次多六条，选满退池；柜外没有武器时写明缺少")
	var got := Base._begin(t, [&"copper_ore", &"copper_ore", &"copper_ore", &"copper_ore", &"linen_bolt", &"linen_bolt"])
	var rs := got[2] as RunState
	if rs == null:
		return
	var lv := LevelModule.of(rs)
	lv.taken[String(Cat.CARD_OPENING)] = 1
	for n in 4:
		if n > 0:
			lv.taken[String(Cat.CARD_CATALOG)] = n
		t.eq(Cat.opened(rs), n, "图录 %d 级" % n)
		t.eq(lv.eligible(Cat.CARD_CATALOG), n < 3, "%d 级时%s" % [n, "还能选" if n < 3 else "退池"])
	t.check(lv.eligible(&"card_collector_bounty"), "悬赏令能出")
	t.check(Cat.next_text(1).contains("第二级：发条盒"), "已有一级：牌面写第二级开哪几条")
	t.eq(Cat.next_text(3), "", "满级不写")
	var have := Cat.counts(rs.board)
	t.eq([int(have.get(&"metal", 0)), int(have.get(&"cloth", 0))], [4, 2], "柜里：金 4 布 2")
	var row: Array = Cat.board_rows(rs).filter(func(r: Dictionary) -> bool: return r["key"] == "clockwork")
	t.eq([row.size(), bool(row[0]["lit"]) if row.size() > 0 else false], [1, true], "发条盒亮了")
	if row.size() > 0:
		t.check(bool(row[0]["needs_weapon"]), "空手：缺少柜外武器")
	t.check(preload("res://ui/game/inventory_panel.gd").combo_text(rs).contains("缺少柜外武器"), "列表写明")
	t.check(CollectorBattle.lit(rs.compile_player()).has("clockwork"), "写进战斗")
	Support.cleanup(Base.PREFIX)
