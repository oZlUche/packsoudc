## MOD-593：自然之神战后两条结算。收获读终局我方剩下的新生（每 40 / 升级每 30 一件），初种读逐条状态事件里我方新生累计加的层数；
## 各自推导，对照宿主实际赠物、赠物计数、初种阶段与攒点。自然：真实游戏屏打一场；构造日志单列。
extends RefCounted

const T := preload("res://tools/mod_593_renewal_settlement.gd")
const P := preload("res://core/run/faith/perks/nature_cycle_perk.gd")


static func _op(m: Mod593Run, prefix: String) -> Dictionary:
	for o in m.ops:
		if String(o["name"]).begins_with(prefix):
			return o
	return {}


static func _both(t: TestCase, op: Dictionary) -> void:
	var c: Dictionary = op["cmp"]
	t.check(bool(c["harvest_ok"]), "%s：收获件数 = 推导（%d / %d）" % [op["name"], int(c["gifts"]), int(c["want"])])
	t.check(bool(c["seed_ok"]), "%s：初种阶段 / 攒点 / 等着选 = 推导" % op["name"])
	t.eq(int(c["gift_n"]), int(c["gifts"]), "%s：赠物计数 = 实际件数" % op["name"])
	for g: Dictionary in op["gifts"]:
		t.eq(String(g["at"]), "地上", "%s：%s 落地上" % [op["name"], g["def"]])


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读")
	var r := Mod593Run.make_result(40, [40], [], 0, [])
	t.eq(String(Mod593Run.look(Mod593Config.from({}), LevelModule.new(), r).get("why", "")), "", "缺省开")
	t.eq(String(Mod593Run.look(Mod593Config.from({Mod593Config.KEY: false}), null, r).get("why", "")), "off", "关")
	t.eq(String(Mod593Run.look(Mod593Config.from({Mod593Config.KEY: "on"}), null, r).get("why", "")), "invalid", "非布尔")
	t.eq(Mod593Config.from({Mod593Config.KEY: true, "zz": 1}).unknown, {"zz": 1}, "未知键留")
	t.eq(Mod593Run.restore(Mod593Run.save(Mod593Config.from({Mod593Config.KEY: false}))).why(), "off", "存读后仍关")
	t.eq(Mod593Run.restore({}).why(), "", "旧档缺省开")


static func run_streams(t: TestCase) -> void:
	t.begin("两种层数：终局只读我方剩下的；逐条只累计我方加的，对手同名不算")
	var r := Mod593Run.make_result(25, [30, 25], [30], 50, [50])
	var f := Mod593Settle.final_of(r)
	var s := Mod593Settle.stream_of(r)
	t.eq(int(f["me_renewal"]), 25, "终局我方 25")
	t.eq(int(f["foe_renewal"]), 50, "终局对手 50")
	t.eq(int(s["me_up"]), 55, "逐条我方加 55")
	t.eq(int(s["me_down"]), 30, "逐条我方减 30")
	t.eq(int(s["foe_up"]), 50, "对手同名加 50（不进初种）")


static func frame_built(t: TestCase, root: Window) -> void:
	t.begin("构造日志：刚好过档 / 差一层 / 多档 / 清掉再叠 / 对手同名 / 等着选 / 硕果；普通与升级收获、无初种")
	var sets := [
		["普通", [P.HARVEST, P.SEED], 40],
		["升级", [P.HARVEST, P.HARVEST_UP, P.SEED], 30],
		["无初种", [P.HARVEST], 40],
	]
	for i in sets.size():
		var pre := "m593_t_built_%d" % i
		var pair := T.open(root, pre, 7, sets[i][1])
		var m: Mod593Run = pair[1]
		t.check(m.run != null, "%s：开局" % sets[i][0])
		if m.run == null:
			T.shut(pair, pre)
			continue
		T.built_cases(m)
		t.eq(m.ops.size(), 7, "%s：七档都跑了" % sets[i][0])
		for op: Dictionary in m.ops:
			_both(t, op)
			var lk: Dictionary = op["look"]
			t.check(bool(lk["same"]) and bool(lk["state_same"]) and bool(lk["save_same"]), "%s：反复推导不给东西、不动状态与存档" % op["name"])
			t.eq(int((op["pred"]["harvest"] as Dictionary)["every"]), int(sets[i][2]), "%s：%s 每 %d 层一件" % [op["name"], sets[i][0], int(sets[i][2])])
		var has_seed := i != 2
		var exact := _op(m, "刚好过档")
		var short := _op(m, "差一层")
		var short_want := 1 if i == 1 else 0
		t.eq(int(exact["cmp"]["gifts"]), 1, "%s：终局 40 → 1 件" % sets[i][0])
		t.eq(int(short["cmp"]["gifts"]), short_want, "%s：终局 39 → %d 件" % [sets[i][0], short_want])
		if has_seed:
			t.eq(String(exact["pred"]["seed"]["kind"]), "advance", "%s：初种 60 + 40 = 100 进阶" % sets[i][0])
			t.eq(String(short["pred"]["seed"]["kind"]), "short", "%s：初种 99 不进" % sets[i][0])
			var multi := _op(m, "多档")
			t.eq(int(multi["pred"]["seed"]["lost"]), 150, "%s：累计 250 只进一阶、丢 150" % sets[i][0])
			var held := _op(m, "等着选")
			t.eq(String(held["pred"]["seed"]["kind"]), "held", "%s：等着选时这一场不进" % sets[i][0])
			t.eq(int(held["pred"]["seed"]["lost"]), 50, "%s：等着选丢 50" % sets[i][0])
			var reap := _op(m, "新蕊")
			t.eq(String(reap["pred"]["seed"]["kind"]), "reap", "%s：新蕊过档给硕果" % sets[i][0])
			t.eq(int(reap["after"]["stage"]), -1, "%s：硕果后初种结束" % sets[i][0])
		else:
			for op: Dictionary in m.ops:
				t.eq(String(op["pred"]["seed"]["kind"]), "none", "%s：无初种" % op["name"])
		var cleared := _op(m, "清掉后再叠")
		t.eq(int(cleared["pred"]["stream"]["me_up"]), 55, "%s：清掉再叠累计 55" % sets[i][0])
		t.eq(int(cleared["pred"]["harvest"]["renewal"]), 25, "%s：收获读剩下 25" % sets[i][0])
		var foe := _op(m, "对手同名")
		t.eq(int(foe["cmp"]["gifts"]), 0, "%s：对手新生 50 不给收获" % sets[i][0])
		T.shut(pair, pre)


static func frame_natural(t: TestCase, root: Window) -> void:
	t.begin("自然战斗：真走到最近战斗点打一场，收获 / 初种各自对上宿主；带护佑清掉的只少收获不少初种")
	var nat := [
		["护佑", [P.REJUV, P.REJUV, P.REJUV, P.HARVEST, P.SEED, P.GUARD]],
		["升级", [P.REJUV, P.REJUV, P.REJUV, P.HARVEST, P.HARVEST_UP, P.SEED]],
	]
	for i in nat.size():
		var pre := "m593_t_nat_%d" % i
		var pair := T.open(root, pre, 7, nat[i][1])
		var m: Mod593Run = pair[1]
		t.check(m.run != null, "%s：开局" % nat[i][0])
		if m.run != null:
			var op := m.natural(String(nat[i][0]))
			t.check(not op.is_empty(), "%s：打了一场（%s）" % [nat[i][0], ", ".join(m.notes)])
			if not op.is_empty():
				t.check(bool(op["won"]), "%s：赢了" % nat[i][0])
				_both(t, op)
				var pred: Dictionary = op["pred"]
				t.check(int(pred["stream"]["me_up"]) >= int(pred["final"]["me_renewal"]), "%s：累计 ≥ 终局" % nat[i][0])
				t.check(int(pred["stream"]["me_up"]) > 0, "%s：这一场叠过新生" % nat[i][0])
		T.shut(pair, pre)
