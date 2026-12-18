## MOD-225 局内基础进账和额外收益分账（[Mod225Config] [Mod225Income] [Mod225Run]），真实 Wallet / 原 earn / 真实开局战后收入：
## 每格两只同样的钱包，一只走本层，一只直接调原 earn；临界取整、无效回调、零负数、余额不足、跨局与两次读回；
## 每笔正收入只记一次、加成不重复；核返回值、changed 三参数、余额与后续支付。
extends RefCounted

const I := preload("res://core/run/mod_225/mod225_income.gd")
const CS := preload("res://tests/run/test_character_skills.gd")


## 提供者替身：按来源给百分比，记被问了几次
static func provider(table: Dictionary, box: Dictionary) -> Callable:
	return func(reason: StringName) -> float:
		box["calls"] = int(box.get("calls", 0)) + 1
		return float(table.get(String(reason), 0.0))


static func listen(w: Wallet) -> Array:
	var sig: Array = []
	w.changed.connect(func(b: int, d: int, r: StringName) -> void: sig.append([b, d, String(r)]))
	return sig


static func run_config(t: TestCase) -> void:
	t.begin("MOD-225 · 开关：缺省开，关 / 非布尔只停加成，未知键留着")
	t.eq(Mod225Config.from({}).why(), "", "缺省开")
	t.eq(Mod225Config.from({"income.bonus": false}).why(), "off", "关")
	t.eq(Mod225Config.from({"income.bonus": "x"}).why(), "invalid", "非布尔")
	t.eq(Mod225Config.from({"a.b": 1}).unknown, {"a.b": 1}, "未知键原样留")
	t.eq(Mod225Run.restore(Mod225Run.save(Mod225Config.from({"income.bonus": false}))).why(), "off", "开关存读")
	t.eq(Mod225Run.restore({}).why(), "", "旧档：开")


## 临界取整：与原 earn 逐笔对照（返回值、余额、changed 三参数）
static func run_rounding(t: TestCase) -> void:
	t.begin("MOD-225 · 临界取整与原 earn 一样")
	var cfg := Mod225Config.from({})
	var cases := [[5, 10.0], [15, 10.0], [25, 10.0], [4, 12.5], [1, 49.0], [1, 50.0], [3, 0.1], [7, 33.333], [100, 7.5]]
	for cs in cases:
		var a := Wallet.new(10)
		var b := Wallet.new(10)
		var box := {}
		a.bonus_pct = provider({"battle": cs[1]}, box)
		b.bonus_pct = provider({"battle": cs[1]}, {})
		var sb := listen(b)
		var ledger := I.new_ledger("run1")
		var row := I.earn(a, cfg, ledger, int(cs[0]), &"battle")
		var got := b.earn(int(cs[0]), &"battle")
		t.eq([int(row["got"]), a.balance, row["signals"]], [got, b.balance, sb], "%d × (1+%s%%)：返回、余额、信号与原一样" % [cs[0], cs[1]])
		t.eq(int(row["base"]) + int(row["bonus"]), int(row["gain"]), "%d：基础 %d + 加成 %d = 实增" % [cs[0], row["base"], row["bonus"]])
		t.check(bool(row["ok"]) and int(box["calls"]) == 1, "%d：提供者只问一次、对账成" % cs[0])


## 不同来源：只有提供者给的来源有加成；停加成照原数进账
static func run_reasons_and_off(t: TestCase) -> void:
	t.begin("MOD-225 · 不同来源与停加成")
	var table := {"battle": 20.0, "event": 10.0}
	var a := Wallet.new(0)
	var b := Wallet.new(0)
	var box := {}
	a.bonus_pct = provider(table, box)
	b.bonus_pct = provider(table, {})
	var ledger := I.new_ledger("r")
	var on := Mod225Config.from({})
	for r in [[&"battle", 10], [&"event", 10], [&"shop_sell", 10], [&"save_repair", 3]]:
		I.earn(a, on, ledger, int(r[1]), r[0])
		b.earn(int(r[1]), r[0])
	t.eq(a.balance, b.balance, "四种来源：余额与原一样")
	var tot := I.totals(ledger)
	t.eq([tot["battle"]["base"], tot["battle"]["bonus"], tot["shop_sell"]["bonus"]], [10, 2, 0], "分账：战斗 10 + 2，卖货没有加成")
	var off := Mod225Config.from({"income.bonus": false})
	box["calls"] = 0
	var row := I.earn(a, off, ledger, 10, &"battle")
	t.eq([int(row["got"]), String(row["provider"]), int(box["calls"])], [10, "off", 0], "停加成：照原数进账，不问提供者")
	t.check(a.bonus_pct.is_valid(), "停加成不拆原提供者")
	t.eq(int(I.earn(a, Mod225Config.from({"income.bonus": 2}), ledger, 10, &"battle")["got"]), 10, "非布尔：同样只停加成")
	# 直接调原 earn 的入口（商店等）：attach 套上开关
	var c := Wallet.new(0)
	var cbox := {}
	c.bonus_pct = provider(table, cbox)
	I.attach(c, off)
	t.eq(c.earn(10, &"battle"), 10, "attach + 关：直接调原 earn 也不加")
	I.attach(c, on)
	t.eq(c.earn(10, &"battle"), 12, "再 attach 开：重复调不叠套，加一次")
	t.eq(int(cbox["calls"]), 1, "提供者只被问一次（关着那笔没问）")
	I.detach(c)
	t.eq(c.earn(10, &"battle"), 12, "拆掉：回到原提供者")


## 无效回调：没有、对象释放了、返回的不是数 / 不是有限数
static func run_bad_provider(t: TestCase) -> void:
	t.begin("MOD-225 · 无效回调")
	var cfg := Mod225Config.from({})
	var w := Wallet.new(0)
	var row := I.earn(w, cfg, I.new_ledger(), 10, &"battle")
	t.eq([int(row["got"]), String(row["provider"])], [10, "none"], "没有提供者：原数")
	var holder := RefCounted.new()
	w.bonus_pct = Callable(holder, "get_reference_count")
	holder = null
	t.check(not w.bonus_pct.is_valid(), "前提：对象释放了")
	t.eq(String(I.earn(w, cfg, I.new_ledger(), 10, &"battle")["provider"]), "none", "释放了：当没有")
	for v in ["abc", null, INF, NAN]:
		var x := Wallet.new(0)
		var val: Variant = v
		x.bonus_pct = func(_r: StringName) -> Variant: return val
		var r := I.earn(x, cfg, I.new_ledger(), 10, &"battle")
		t.eq([int(r["got"]), String(r["provider"]), bool(r["ok"])], [10, "bad", true], "返回 %s：当 0、原数进账" % str(v))


## 零、负数、余额不足、后续支付
static func run_zero_and_spend(t: TestCase) -> void:
	t.begin("MOD-225 · 零负数、余额不足与后续支付")
	var cfg := Mod225Config.from({})
	var a := Wallet.new(5)
	var b := Wallet.new(5)
	var box := {}
	a.bonus_pct = provider({"battle": 50.0}, box)
	b.bonus_pct = provider({"battle": 50.0}, {})
	var sa := listen(a)
	var sb := listen(b)
	var ledger := I.new_ledger("r")
	for amt in [0, -7]:
		var row := I.earn(a, cfg, ledger, amt, &"battle")
		t.eq([int(row["got"]), b.earn(amt, &"battle")], [0, 0], "%d：返回 0" % amt)
	t.eq([(ledger["rows"] as Array).size(), int(box.get("calls", 0)), sa.size()], [0, 0, 0], "零 / 负：不记账、不问提供者、不发信号")
	I.earn(a, cfg, ledger, 10, &"battle")
	b.earn(10, &"battle")
	t.eq([a.balance, b.balance], [20, 20], "5 + 10×1.5")
	t.eq([a.spend(25, &"shop"), b.spend(25, &"shop")], [false, false], "余额不足：一分不动")
	t.eq([a.spend(20, &"shop"), b.spend(20, &"shop")], [true, true], "够：花光")
	t.eq(sa, sb, "信号序列与原一样（进账 delta 为实增、花钱为负）")
	t.eq((ledger["rows"] as Array).size(), 1, "花钱不进分账本，每笔正收入一行")


## 跨局：换局换本，新局用新局的提供者；两次读回
static func run_runs_and_reload(t: TestCase) -> void:
	t.begin("MOD-225 · 跨局与两次读回")
	var cfg := Mod225Config.from({})
	var ledger := I.new_ledger("run1")
	var w1 := Wallet.new(0)
	w1.bonus_pct = provider({"battle": 100.0}, {})
	I.attach(w1, cfg)
	I.earn(w1, cfg, I.ledger_for(ledger, "run1"), 10, &"battle")
	t.eq((ledger["rows"] as Array).size(), 1, "第一局一行")
	var w2 := Wallet.new(0)
	w2.bonus_pct = provider({"battle": 10.0}, {})
	I.attach(w2, cfg)
	var row := I.earn(w2, cfg, I.ledger_for(ledger, "run2"), 10, &"battle")
	t.eq([int(row["got"]), (ledger["rows"] as Array).size(), String(ledger["run"])], [11, 1, "run2"], "新局：新局的提供者、上一局的账不带进来")
	var d := w2.to_dict()
	for i in 2:
		var back := Wallet.from_dict(JSON.parse_string(JSON.stringify(d)))
		t.check(not back.bonus_pct.is_valid() and not back.has_meta(I.INNER), "第 %d 轮读回：钱包只有余额，提供者不进存档" % (i + 1))
		t.eq(back.balance, int(d["balance"]), "第 %d 轮读回：余额与存的一样" % (i + 1))
		back.bonus_pct = provider({"battle": 10.0}, {})     # 宿主按当前局重装（LevelModule.install）
		I.attach(back, Mod225Run.restore(Mod225Run.save(cfg)))
		t.eq(int(I.earn(back, cfg, I.new_ledger("run2"), 10, &"battle")["got"]), 11, "第 %d 轮读回后再进账：加成照当前局" % (i + 1))
		d = back.to_dict()


## 真实开局的战后收入：本层与原 _pay_battle_reward 同局同点对照
static func run_real_battle(t: TestCase) -> void:
	t.begin("MOD-225 · 真实战后收入")
	var c := TestSupport.load_content("free_mode")
	var a := CS._start(c, null)
	var b := CS._start(c, null)
	var n := CS._battle_node(a)
	var nb := b.map.get_node(n.id)
	for s in [a, b]:
		(s as RunState).wallet.bonus_pct = provider({"battle": 15.0}, {})     # 万象要大地之神 + 牌，这里用替身百分比
	var ev := a.events
	var amount := int(roundf(float(ev.economy.battle_reward(int(n.content.get("strength", 0)), ev._depth_of(n), ev.difficulty)) * ev.hooks.run_context().battle_reward_mult))
	var sb := listen(b.wallet)
	var row := I.earn(a.wallet, Mod225Config.from({}), I.new_ledger("real"), amount, &"battle")
	b.events._pay_battle_reward(nb, nb.content)
	t.check(amount > 0, "前提：这一场有战斗收入（%d）" % amount)
	t.eq([a.wallet.balance, row["signals"]], [b.wallet.balance, sb], "余额与 changed 三参数和原入口一样")
	t.check(bool(row["ok"]) and int(row["bonus"]) == int(row["gain"]) - amount, "分账：基础 %d + 加成 %d" % [amount, row["bonus"]])
	var real := CS._start(c, null)
	var row2 := I.earn(real.wallet, Mod225Config.from({}), I.new_ledger("real2"), amount, &"battle")
	t.eq([String(row2["provider"]), int(row2["bonus"])], ["ok" if real.wallet.bonus_pct.is_valid() else "none", 0], "真实提供者（没有万象）：加成 0")
