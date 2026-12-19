## MOD-431：正负轴门槛、轴条件与扣层；原入口照调，只读付前付后层数与原战斗记录
extends RefCounted

const X := preload("res://core/run/mod_431/mod431_axis.gd")
const TOTAL := OnAxisAtLeast.Layer.TOTAL
const CONTENT := OnAxisAtLeast.Layer.CONTENT
const SYSTEM := OnAxisAtLeast.Layer.SYSTEM


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原战斗照跑；未知键留；存读回")
	var on := X.look()
	t.check(on["why"] == "" and on.has("events") and int(on["fires"]) == 5, "缺省开")
	var off := X.look({"combat.axis_payment_detail": false})
	t.check(off["why"] == "off" and not off.has("events") and int(off["fires"]) == 5, "关：原战斗照跑、只停明细")
	t.eq(String(X.look({"combat.axis_payment_detail": 0})["why"]), "invalid", "非布尔")
	var c := Mod431Config.from({"combat.axis_payment_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod431Run.restore(JSON.parse_string(JSON.stringify(Mod431Run.save(c)))).why(), "off", "存读回")


static func run_trigger(t: TestCase) -> void:
	t.begin("门槛三种取层、正负临界与零、敌方")
	var cases := [
		[2, TOTAL, true, 1, 1, true, "合计 2（内容 1 + 系统 1）达 2"],
		[2, CONTENT, true, 1, 1, false, "只数内容层 1，不达 2"],
		[2, SYSTEM, true, 0, 2, true, "系统层单独 2 达标"],
		[2, TOTAL, true, 1, 0, false, "正临界差一层"],
		[2, TOTAL, true, 2, 0, true, "正临界恰等"],
		[-2, TOTAL, true, -2, 0, true, "负临界恰等（减到 2 层）"],
		[-2, TOTAL, true, -1, 0, false, "负临界差一层"],
		[-2, TOTAL, true, 0, -2, true, "负向由系统层达标"],
		[0, TOTAL, true, 0, 0, false, "门槛 0 按至少 1 层：0 层不响应"],
		[0, TOTAL, true, 1, 0, true, "门槛 0：1 层就响应"],
		[0, TOTAL, true, -3, 0, false, "门槛 0：负层不响应"],
		[2, TOTAL, false, 2, 0, true, "看对手：对手 2 层"],
	]
	for c: Array in cases:
		t.eq(bool(X.probe_trigger(c[0], c[1], c[2], c[3], c[4])["match"]), c[5], c[6])
	t.check(not bool(X.probe_trigger(2, TOTAL, true, 3, 0, 1)["match"]), "看自己的门槛：对手那边的事件不响应")


static func run_condition(t: TestCase) -> void:
	t.begin("轴条件：看合计层、取反、敌方；门槛 0 与触发器不同（条件判不过，取反才过）")
	var cases := [
		[2, true, false, 1, 1, true, "合计 2 过"],
		[2, true, false, 1, 0, false, "1 层不过"],
		[-2, true, false, -2, 0, true, "负 2 恰等过"],
		[-2, true, false, -1, 0, false, "负 1 不过"],
		[2, false, false, 2, 0, true, "看对手 2 层过"],
		[2, true, true, 2, 0, false, "取反：达标反而不过"],
		[2, true, true, 1, 0, true, "取反：不达标才过"],
		[0, true, false, 5, 0, false, "条件 0：一律不过"],
		[0, true, true, 5, 0, true, "条件 0 取反：一律过"],
	]
	for c: Array in cases:
		t.eq(bool(X.probe_condition(c[0], c[1], c[2], c[3], c[4])["pass"]), c[5], c[6])


static func run_settle(t: TestCase) -> void:
	t.begin("扣层（经原 _settle）：只扣内容层；不查够不够，透支到反向照样出手；后面条件不过就整条不付不出手")
	var a := X.probe_settle([["cost", 2]], 3, 1)
	t.check(bool(a["fired"]) and int(a["after"]["content"]) == 1 and bool(a["system_kept"]), "内容 3 扣 2 剩 1，系统层 1 不动")
	var b := X.probe_settle([["cost", 2]], 1, 2)
	t.check(bool(b["fired"]) and int(b["after"]["content"]) == -1 and bool(b["reversed"]) and bool(b["system_kept"]), "内容 1 扣 2 透支到 -1（反向），系统层 2 不动、不拿来付")
	var z := X.probe_settle([["cost", 2]], 0, 0)
	t.check(bool(z["fired"]) and int(z["after"]["content"]) == -2 and bool(z["reversed"]), "无条件：0 层照扣到 -2")
	var g := X.probe_settle([["cond", 2], ["cost", 2]], 1, 1)
	t.check(bool(g["fired"]) and int(g["after"]["content"]) == -1 and int(g["after"]["total"]) == 0, "条件看合计 2 过（系统层帮着达标），扣的却只有内容层 → 反向 -1")
	var f := X.probe_settle([["cost", 2], ["cond", 5]], 3, 0)
	t.check(not bool(f["fired"]) and f["skip"] == "AxisCondition" and int(f["paid"]) == 0 and int(f["shifts"]) == 0, "扣层在前、条件在后不过：不扣、不出手、不发轴事件")
	var n := X.probe_settle([["cost", -2]], 1, 0)
	t.eq(int(n["after"]["content"]), 3, "负扣数 = 反过来加 2 层")
	var o := X.probe_settle([["cost", 0]], 1, 0)
	t.check(bool(o["fired"]) and int(o["shifts"]) == 0, "扣 0 层：出手、不发轴事件")


static func run_fight(t: TestCase) -> void:
	t.begin("实战：每秒 +1 层，门槛每条达标的轴事件都响应（不是只在越过那一下）；扣层产生的事件也参与；与独立预期一致")
	var plain := X.fight(2)
	t.eq(int(plain["fires"]), 5, "门槛 2、不扣：6 次加层，后 5 次都响应")
	t.eq(int(plain["fires"]), int(plain["expect"]), "与按事件层数的独立预期一致")
	var paid := X.fight(2, TOTAL, [["cost", 1]])
	t.eq((paid["events"] as Array).size(), 11, "扣 1：6 次加层 + 5 次扣层事件")
	t.eq(int(paid["fires"]), int(paid["expect"]), "扣层事件回到 1 层，不再触发自己")
	var big := X.fight(3, TOTAL, [["cost", 3]])
	t.check(int(big["fires"]) == 2 and int(big["end"]["content"]) == 0, "门槛 3 扣 3：攒到 3 就清空，6 秒 2 次")
	var zero := X.fight(0)
	t.eq(int(zero["fires"]), 6, "门槛 0：每次加层都响应")
	t.check(int(plain["overflow"]) == 0 and int(paid["overflow"]) == 0, "没有连锁截断")
