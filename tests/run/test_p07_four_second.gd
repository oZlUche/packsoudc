## P07-L1-22 A1 战前四秒（[P07FourSecond]）：同一组公开条件在隔离副本推到第 4 秒（含边界），读双方首次实际自主出手、
## 我方首次缺耐、我方第一次实扣生命；洞察每层只推迟敌方定时攻击首动 0.4 秒、之后间隔不变；抢先一步只提前首件、最早到 0；
## 同拍沿用原次序；全挡不算掉血；恰在 4 秒算、晚一个时间单位不算；缺信息只让受影响的行写「未知」；不开随机。
## 每个构造样本都和同条件下不经估算的确定性战斗（原 [BattleContext]、原 [BattleSim]）逐件对照前 4 秒的日志。
## 实局部分：真实敌人与本趟编译，估算不动物品编号、战斗计数、局内存档与战术次数，结果与随后真打的前 4 秒一致。
## 构造部分（明写）：双方棋盘用测试武器（固定伤害、冷却、耐力）直接搭；实局用马库斯（开关开着，没有闪避），盘上只放一把小刀。
extends RefCounted

const Comp := preload("res://tests/battle/test_compiler.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const F := preload("res://core/run/p07/p07_four_second.gd")


## 一方：[param ws] = [[名, 伤害, 冷却, 耐力]]，按次序放（次序 = 物品编号次序 = 同拍执行次序）
static func _side(ws: Array, stamina: float = 100.0, regen: float = 0.0, block: float = 0.0, crit: float = 0.0) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(8, 2), 1, false)
	var i := 0
	for w in ws:
		var d := Comp._weapon(String(w[0]), ["1"], float(w[1]), float(w[2]), ["weapon", "melee"])
		if w.size() > 3 and float(w[3]) > 0.0:
			var c := ResourceCost.new()
			c.amount = float(w[3])
			d.combat.rules[0].costs = [c] as Array[Cost]
		d.combat.base_stats["crit_chance"] = crit     # 测试武器默认不暴击（默认暴击率会让对照战斗掷出暴击）
		b.place(ItemInstance.create(d), Vector2i(i, 0), 0)
		i += 1
	var base := CombatantBaseline.with_hp(1000.0)
	base.base_stats["max_stamina"] = stamina
	base.base_stats["regen_stamina"] = regen
	if block > 0.0:
		base.base_stats["block"] = block
	return BattleCompiler.compile_board(b, base)


static func _names(spec: CombatantSpec) -> Dictionary:
	var out := {}
	for it in spec.items:
		out[(it as CompiledItem).source_uid] = String((it as CompiledItem).def_id)
	return out


static func _uid(spec: CombatantSpec, id: String) -> int:
	for it in spec.items:
		if String((it as CompiledItem).def_id) == id:
			return (it as CompiledItem).source_uid
	return 0


static func _est(me: CombatantSpec, foe: CombatantSpec, o: Dictionary = {}) -> Dictionary:
	var d := o.duplicate()
	d["names"] = [_names(me), _names(foe)]
	return F.simulate(me, foe, d)


static func _row(est: Dictionary, k: String) -> Dictionary:
	return (est["rows"] as Dictionary)[k]


static func _sec(v: float) -> int:
	return StatMath.from_float(v)


## 同条件确定性战斗：原上下文、原模拟，挂同样的洞察 / 抢先规则，跑 [param secs] 秒；不经估算，自己从日志认四件事（窗内）
static func _plain(me: CombatantSpec, foe: CombatantSpec, n: int = 0, rush: bool = false, secs: float = 8.0) -> Dictionary:
	var me2 := me
	var foe2 := foe
	var mn := me2.set_rules.size()
	var fn := foe2.set_rules.size()
	if n > 0:
		foe2.set_rules.append(P07AndreusTenInsight.rule_for(n))
	if rush:
		me2.set_rules.append(P07AndreusTenRush.rule_for())
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var res := BattleSim.run(me2, foe2, rng, secs)
	me2.set_rules.resize(mn)
	foe2.set_rules.resize(fn)
	var w := F.window()
	var out := {F.FOE_FIRST: [-1, 0], F.ME_FIRST: [-1, 0], F.ME_SHORT: [-1, 0], F.ME_HURT: [-1, 0], "log": []}
	for ev in res.log:
		var e := ev as BattleEvent
		if e.time > w or e.name == BattleEvent.BATTLE_END:
			break
		if e.name in [BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED, BattleEvent.DAMAGE]:
			(out["log"] as Array).append([String(e.name), e.time, e.side, e.get_int(&"uid"), e.get_int(&"amount")])
		if e.name == BattleEvent.ITEM_FIRED and String(e.payload.get("kind", "")) == "auto":
			var k := F.ME_FIRST if e.side == 0 else F.FOE_FIRST
			if int(out[k][0]) < 0:
				out[k] = [e.time, e.get_int(&"uid")]
		elif e.name == BattleEvent.ITEM_SKIPPED and e.side == 0 and String(e.payload.get("short", "")) == "stamina" and int(out[F.ME_SHORT][0]) < 0:
			out[F.ME_SHORT] = [e.time, e.get_int(&"uid")]
		elif e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"amount") > 0 and int(out[F.ME_HURT][0]) < 0:
			out[F.ME_HURT] = [e.time, e.get_int(&"uid")]
	return out


## 估算四行和确定性战斗逐行一致（时刻、实例）；[param log] 真 = 估算副本的前 4 秒日志和原战斗逐条一致
static func _same(t: TestCase, est: Dictionary, plain: Dictionary, what: String) -> void:
	var a: Array = []
	var b: Array = []
	for k in F.ROWS:
		var r := _row(est, k)
		a.append([int(r["t"]), int(r["uid"])] if String(r["state"]) == F.SEEN else [-1, 0])
		b.append(plain[k])
	t.eq(a, b, "%s：四行 = 同条件确定性战斗（时刻、实例）" % what)
	t.eq(est.get("log", []), plain["log"], "%s：前 4 秒的出手、跳过、伤害逐条一致（%d 条）" % [what, (plain["log"] as Array).size()])


static func run_insight(t: TestCase) -> void:
	t.begin("P07-L1-22 A1 · 洞察：敌 1.2 秒、我 2.0 秒，洞察 1/2/3 层 → 敌 1.6/2.0/2.4 秒；第二下间隔不变；2.0 同拍标次序；与确定性战斗一致")
	var me := _side([["my_axe", 10, 2.0]])
	var foe := _side([["foe_spear", 10, 1.2]])
	for n in [0, 1, 2, 3]:
		var est := _est(me, foe, {"insight": n, "keep_log": true})
		var ff := _row(est, F.FOE_FIRST)
		var mf := _row(est, F.ME_FIRST)
		t.eq([int(ff["t"]), int(mf["t"])], [_sec(1.2) + P07AndreusTenInsight.delay_of(n), _sec(2.0)], "洞察 %d：敌 %s 秒、我 2.0 秒" % [n, F.secs(int(ff["t"]))])
		t.eq(int(ff["next"]) - int(ff["t"]), _sec(1.2), "洞察 %d：敌方第二下与首动相隔 1.2 秒（后续间隔不变）" % n)
		t.eq(String(ff["why"]), F.W_INSIGHT if n > 0 else F.W_TIMED, "洞察 %d：原因" % n)
		_same(t, est, _plain(me, foe, n), "洞察 %d" % n)
		if n == 2:
			t.eq([int(ff["same"]), int(mf["same"]), int(_row(est, F.ME_HURT)["t"])], [3, 3, _sec(2.0)], "2.0 秒同拍：敌方首动、我方首动、首次掉血三行都标同拍")
			t.check(int(ff["rank"]) != int(mf["rank"]) and (int(ff["rank"]) < int(mf["rank"])) == (int(ff["seq"]) < int(mf["seq"])), "同拍按原执行次序排先后（敌第 %d、我第 %d）" % [ff["rank"], mf["rank"]])
			var who: Array = est["order"]
			t.eq(who.slice(0, 2), [F.FOE_FIRST, F.ME_FIRST] if int(ff["rank"]) == 1 else [F.ME_FIRST, F.FOE_FIRST], "排序与同拍次序一致")
			t.check(F.row_text(ff).contains(F.tx("same") % int(ff["rank"])), "文本写出同拍第几：%s" % F.row_text(ff))
		if n == 1:
			t.eq(F.row_text(ff), "%s · %s · foe_spear · %s · %s" % [F.tx(F.FOE_FIRST), F.tx("at") % "1.6", F.tx(F.W_INSIGHT) % "0.4", F.tx("same") % 1],
				"一行（同一刻打到我 = 与首次掉血同拍，出手在前）：%s" % F.row_text(ff))
			t.eq([int(_row(est, F.ME_HURT)["t"]), int(_row(est, F.ME_HURT)["rank"])], [_sec(1.6), 2], "首次掉血同在 1.6 秒、排第 2")
	t.eq([me.set_rules.size(), foe.set_rules.size()], [0, 0], "传进来的双方没被改（推迟规则只挂在副本上）")


static func run_rush(t: TestCase) -> void:
	t.begin("P07-L1-22 A1 · 抢先一步：两件原定 1.0、1.8 秒只把第一件移到 0 秒；同拍两件只移原次序第一件；没有合格武器照常")
	var foe := _side([["foe_club", 5, 3.0]])
	var me := _side([["my_knife", 5, 1.0], ["my_sword", 5, 1.8]])
	var est := _est(me, foe, {"rush": true, "keep_log": true})
	var mf := _row(est, F.ME_FIRST)
	t.eq([int(mf["t"]), int(mf["uid"]), String(mf["why"]), int(mf["shift"])], [0, _uid(me, "my_knife"), F.W_RUSH, -_sec(1.0)], "第一件 1.0 → 0 秒（最低到开战）")
	t.eq(int(mf["next"]), _sec(1.0), "第一件第二下 1.0 秒（间隔不变）")
	var plain := _plain(me, foe, 0, true)
	_same(t, est, plain, "抢先")
	var sword := (plain["log"] as Array).filter(func(x: Array) -> bool: return x[0] == "item_fired" and int(x[3]) == _uid(me, "my_sword"))
	t.eq(int((sword[0] as Array)[1]), _sec(1.8), "第二件仍在 1.8 秒（只动首件）")
	t.check(F.row_text(mf).contains(F.tx(F.W_RUSH) % "1.0"), "文本：%s" % F.row_text(mf))
	var tie := _side([["my_a", 5, 1.0], ["my_b", 5, 1.0]])
	var e2 := _est(tie, foe, {"rush": true, "keep_log": true})
	t.eq([int(_row(e2, F.ME_FIRST)["t"]), int(_row(e2, F.ME_FIRST)["uid"])], [0, _uid(tie, "my_a")], "同拍 1.0：只移原次序第一件 my_a")
	_same(t, e2, _plain(tie, foe, 0, true), "抢先同拍")
	var bare := _side([])
	var e3 := _est(bare, foe, {"rush": true})
	t.eq(String(_row(e3, F.ME_FIRST)["state"]), F.NONE, "没有合格武器：我方首动「前 4 秒未见」")
	t.eq(F.row_text(_row(e3, F.ME_FIRST)), "%s · %s" % [F.tx(F.ME_FIRST), F.tx(F.NONE)], "文本")


static func run_stamina(t: TestCase) -> void:
	t.begin("P07-L1-22 A1 · 耐力：两件同拍只够第一件 → 首动与首次缺耐同秒、按原次序；换序重算换了先出手的那件；补足耐力后缺耐消失")
	var foe := _side([["foe_club", 5, 3.5]])
	var me := _side([["my_a", 5, 1.0, 5.0], ["my_b", 5, 1.0, 5.0]], 6.0)
	var est := _est(me, foe, {"keep_log": true})
	var mf := _row(est, F.ME_FIRST)
	var ms := _row(est, F.ME_SHORT)
	t.eq([int(mf["t"]), int(ms["t"])], [_sec(1.0), _sec(1.0)], "首动与首次缺耐都在 1.0 秒")
	t.eq([int(mf["uid"]), int(ms["uid"])], [_uid(me, "my_a"), _uid(me, "my_b")], "先出手 my_a、没付得起 my_b")
	t.eq([int(mf["rank"]), int(ms["rank"])], [1, 2], "同拍：首动第 1、缺耐第 2")
	t.eq(int(ms["have"]), _sec(1.0), "缺耐那一刻耐力剩 1")
	t.check(F.row_text(ms).contains(F.tx(F.W_STAMINA) % "1.0"), "文本：%s" % F.row_text(ms))
	_same(t, est, _plain(me, foe), "缺耐")
	var swap := _side([["my_b", 5, 1.0, 5.0], ["my_a", 5, 1.0, 5.0]], 6.0)
	var e2 := _est(swap, foe)
	t.eq([String(_row(e2, F.ME_FIRST)["name"]), String(_row(e2, F.ME_SHORT)["name"])], ["my_b", "my_a"], "换序重算：先出手的换成 my_b")
	var full := _side([["my_a", 5, 1.0, 5.0], ["my_b", 5, 1.0, 5.0]], 10.0)
	var e3 := _est(full, foe, {"keep_log": true})
	t.eq([String(_row(e3, F.ME_SHORT)["state"]), int(_row(e3, F.ME_SHORT)["t"])], [F.SEEN, _sec(2.0)], "耐力 10：1.0 秒两件都出手，缺耐推到 2.0 秒")
	var regen := _side([["my_a", 5, 1.0, 5.0], ["my_b", 5, 1.0, 5.0]], 10.0, 10.0)
	var e4 := _est(regen, foe, {"keep_log": true})
	t.eq(String(_row(e4, F.ME_SHORT)["state"]), F.NONE, "耐力 10、每秒回 10：前 4 秒未见缺耐")
	_same(t, e4, _plain(regen, foe), "补足耐力")


static func run_hurt(t: TestCase) -> void:
	t.begin("P07-L1-22 A1 · 掉血：第一下全挡不算、只记第二下；恰在 4 秒算、晚一个时间单位不算；缺伤害信息只让这一行写未知")
	var me := _side([["my_axe", 10, 2.5]], 100.0, 0.0, 6.0)
	var foe := _side([["foe_jab", 5, 1.0], ["foe_hammer", 20, 1.5]])
	var est := _est(me, foe, {"keep_log": true})
	var mh := _row(est, F.ME_HURT)
	t.eq([int(mh["t"]), int(mh["uid"]), int(mh["blocked_before"])], [_sec(1.5), _uid(foe, "foe_hammer"), 1], "1.0 秒那下全挡（格挡 6 ≥ 5），1.5 秒那下才算掉血")
	t.eq(int(mh["amount"]), _sec(14.0), "扣 20 − 6 = 14")
	t.check(F.row_text(mh).contains(F.tx("blocked") % 1), "文本：%s" % F.row_text(mh))
	_same(t, est, _plain(me, foe), "全挡后掉血")
	var at4 := _side([["foe_jab", 5, 1.0], ["foe_hammer", 20, 4.0]])
	var e4 := _est(me, at4, {"keep_log": true})
	t.eq([String(_row(e4, F.ME_HURT)["state"]), int(_row(e4, F.ME_HURT)["t"]), int(_row(e4, F.ME_HURT)["blocked_before"])], [F.SEEN, _sec(4.0), 4], "恰在 4.0 秒：算（前面 4 下全挡）")
	_same(t, e4, _plain(me, at4), "恰在 4 秒")
	var late := _side([["foe_jab", 5, 1.0], ["foe_hammer", 20, 4.0001]])
	var e5 := _est(me, late, {"keep_log": true})
	t.eq(String(_row(e5, F.ME_HURT)["state"]), F.NONE, "晚一个时间单位（4.0001 秒）：前 4 秒未见")
	t.eq(F.row_text(_row(e5, F.ME_HURT)), "%s · %s" % [F.tx(F.ME_HURT), F.tx(F.NONE)], "文本")
	_same(t, e5, _plain(me, late), "晚一个单位")
	var hid := _est(me, foe, {"hide": {_uid(foe, "foe_hammer"): [F.H_DAMAGE]}})
	t.eq([String(_row(hid, F.ME_HURT)["state"]), String(_row(hid, F.ME_HURT)["why"])], [F.UNKNOWN, F.U_HIDDEN], "缺伤害信息：首次掉血写未知")
	t.eq([String(_row(hid, F.FOE_FIRST)["state"]), String(_row(hid, F.ME_FIRST)["state"])], [F.SEEN, F.SEEN], "其余行照常")
	t.eq(F.row_text(_row(hid, F.ME_HURT)), "%s · %s" % [F.tx(F.ME_HURT), F.tx(F.UNKNOWN)], "文本")
	var ht := _est(me, foe, {"hide": {_uid(foe, "foe_jab"): [F.H_TIME]}})
	t.eq([String(_row(ht, F.FOE_FIRST)["state"]), String(_row(ht, F.ME_HURT)["state"])], [F.UNKNOWN, F.SEEN], "缺出手时刻：只有敌方首动写未知")
	t.check(not ((ht["inputs"]["cool"] as Array)[1] as Dictionary).has(_uid(foe, "foe_jab")), "未公开的冷却不写进输入记录")


static func run_random(t: TestCase) -> void:
	t.begin("P07-L1-22 A1 · 不开随机：暴击按不中，记在省略项；百分百暴击照算；不碰传进来的随机流")
	var me := _side([["my_axe", 10, 3.0]])
	var foe := _side([["foe_spear", 10, 1.0]], 100.0, 0.0, 0.0, 0.5)
	var est := _est(me, foe)
	var mh := _row(est, F.ME_HURT)
	t.eq([int(mh["t"]), int(mh["amount"])], [_sec(1.0), _sec(10.0)], "50% 暴击：按不中，扣 10")
	t.check(int(est["omit"]["crit"]) >= 4, "前 4 秒 4 下的暴击机会记进省略项（%d）" % int(est["omit"]["crit"]))
	t.check(F.omit_text(est["omit"]).contains(F.tx("omit")), "省略项文本：%s" % F.omit_text(est["omit"]))
	var sure := _side([["foe_spear", 10, 1.0]], 100.0, 0.0, 0.0, 1.0)
	var e2 := _est(me, sure)
	t.check(int(_row(e2, F.ME_HURT)["amount"]) > _sec(10.0), "百分百暴击：照算（扣 %s）" % F.secs(int(_row(e2, F.ME_HURT)["amount"])))
	t.eq(int(e2["omit"]["crit"]), 0, "百分百的不算省略")
	var lines := F.lines(est)
	t.eq(lines.size(), 5, "四行 + 省略项")


static func run_real(t: TestCase) -> void:
	t.begin("P07-L1-22 A1 · 实局：真实敌人的只读预览 + 本趟编译；估算不动物品编号、战斗计数、局内存档、战术次数；结果 = 随后真打的前 4 秒；敌人未知不推演")
	var f := E._begin(TT._content(), &"marcus", true)
	if f == null:
		t.check(false, "开局")
		return
	var run := f.run
	var tgt := E._point(run)
	run.relocate(MoveIntent.teleport(run.travel.current_id, tgt.id, 0))
	run.board = GridInventory.new(Vector2i(6, 4), 1, false)
	run.board.place(ItemInstance.create(run.items.get_def(&"knife"), 0), Vector2i.ZERO, 0)
	run.hooks.register(&"player_spec", func() -> CombatantSpec: return run.compile_player())
	var uid0 := ItemInstance._next_uid
	var started := BattleSim.started
	var save0 := JSON.stringify(run.to_dict())
	var est := {}
	for i in 3:
		est = F.of_run(run, tgt)
	t.eq([ItemInstance._next_uid, BattleSim.started], [uid0, started], "估算 3 次：物品下一号、战斗计数都不变")
	t.eq(JSON.stringify(run.to_dict()), save0, "局内存档逐字不变（含战术次数、随机种子）")
	t.check(bool(est["known"]), "真实敌人：能估")
	var ins: Dictionary = est["inputs"]
	t.eq([int(ins["foe"]["node"]), (ins["layout"] as Array).size()], [tgt.id, 1], "记录：对手节点、摆法（一把小刀）")
	t.check(not (ins["cool"] as Array)[1].is_empty(), "记录：敌方公开冷却 %s" % str((ins["cool"] as Array)[1]))
	t.check(int((ins["sides"] as Array)[0]["stamina_max"]) > 0, "记录：我方耐力上限 / 回复")
	t.check(F.shown(run, tgt), "LIVE-SIGHT-01：马库斯也有这一页（所有角色默认可用）")
	var got: Array = []
	run.events.battle_finished.connect(func(_n: MapNode, r: BattleResult, _w: bool) -> void: got.append(r))
	run.events.fight_content(tgt, &"battle", tgt.content)
	if got.is_empty():
		t.check(false, "真打了一场")
		return
	var res := got[0] as BattleResult
	var w := F.window()
	var first := {F.FOE_FIRST: -1, F.ME_FIRST: -1, F.ME_SHORT: -1, F.ME_HURT: -1}
	for ev in res.log:
		var e := ev as BattleEvent
		if e.time > w:
			break
		if e.name == BattleEvent.ITEM_FIRED and String(e.payload.get("kind", "")) == "auto":
			var k := F.ME_FIRST if e.side == 0 else F.FOE_FIRST
			if int(first[k]) < 0:
				first[k] = e.time
		elif e.name == BattleEvent.ITEM_SKIPPED and e.side == 0 and String(e.payload.get("short", "")) == "stamina" and int(first[F.ME_SHORT]) < 0:
			first[F.ME_SHORT] = e.time
		elif e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"amount") > 0 and int(first[F.ME_HURT]) < 0:
			first[F.ME_HURT] = e.time
	var mine := {}
	for k in F.ROWS:
		mine[k] = int(_row(est, k)["t"])
	t.eq(mine, first, "估算四行时刻 = 真打前 4 秒（%s）" % str(first))
	var none := F.of_run(run, null)
	t.eq([bool(none["known"]), String(_row(none, F.FOE_FIRST)["state"]), BattleSim.started], [false, F.UNKNOWN, started + 1], "敌人未知：四行未知、不推演")
	t.eq(F.lines(none), [F.tx(F.U_NO_FOE)] as Array[String], "文本：只写敌人未知")
