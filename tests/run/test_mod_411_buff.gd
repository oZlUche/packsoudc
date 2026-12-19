extends RefCounted
## MOD-411：状态浮窗的层数、剩余时间与效果段。永久、限时、按层、零秒、整秒两侧、未传剩余时间、空描述、多层效果；
## 中英各跑两轮，列取整与显示差异。不改倒数或到期逻辑。

const K := preload("res://core/run/mod_411/mod411_keys.gd")
const B := preload("res://core/run/mod_411/mod411_buff.gd")


static func _buff(id: String, stackable: bool, duration: float, per_stack: int = 0, desc: String = "", mods: int = 0) -> BuffDef:
	var d := BuffDef.new()
	d.id = StringName(id)
	d.display_name = "测试" + id
	d.display_names = {"en": "Test " + id}
	d.stackable = stackable
	d.duration_sec = duration
	d.seconds_per_stack = per_stack
	d.description = desc
	var arr: Array[StatModifier] = []
	for i in mods:
		var m := StatModifier.new()
		m.stat = BattleStats.DAMAGE if i == 0 else BattleStats.MAX_ARMOR
		m.amount = 2.0 + i
		arr.append(m)
	d.mods = arr
	return d


static func _same(t: TestCase, r: Dictionary, tag: String) -> void:
	t.check(r["time_same"] and r["body_same"] and r["count_shown"] == r["count_want"], "%s：时间行、效果段逐行、层数都与独立推的一致（%s）" % [tag, str(r["lines"])])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-411 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var d := _buff("a", false, 0.0, 0, "", 1)
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 2.0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(B.detail(d, 0, -1.0, "", {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(B.detail(d)["body_same"], "缺键：照常出表")


static func run_kinds(t: TestCase) -> void:
	t.begin("MOD-411 · 永久、限时、按层、未传剩余时间、空描述")
	var perm := B.check(_buff("perm", false, 0.0, 0, "", 1))
	_same(t, perm, "永久")
	t.eq(perm["time"]["kind"], "none", "永久：没有时间行")
	var timed := B.check(_buff("timed", false, 4.5, 0, "", 1))
	_same(t, timed, "限时 4.5 秒")
	t.eq(timed["lines"].back(), "持续 4.5 秒", "未传剩余：写定义时长")
	var per := B.check(_buff("per", true, 0.0, 3, "", 1), 2)
	_same(t, per, "按层 3 秒")
	t.eq([per["time"]["kind"], per["count_shown"]], ["per_stack", true], "按层：写每层时长；名字行 ×2")
	var stk := B.check(_buff("stk", true, 6.0, 0, "", 1), 2)
	_same(t, stk, "可叠层且有时长、无按层")
	t.eq(stk["time"]["kind"], "none", "可叠层算永久：定义时长 6 秒不显示（只记）")
	var desc := B.check(_buff("desc", false, 0.0, 0, "先说明一句", 1))
	_same(t, desc, "有说明")
	t.eq(desc["lines"][0], "先说明一句", "说明在效果前")
	var empty := B.check(_buff("empty", false, 0.0, 0, "   ", 1))
	t.eq([empty["desc"], empty["lines"].size()], [false, 1], "空白说明：不占行")
	var none := B.check(_buff("none", false, 0.0, 0, "", 0))
	t.eq([none["effects"], none["lines"]], [0, [""]], "无效果无说明无时间：效果段只剩一个空行（只记）")


static func run_left(t: TestCase) -> void:
	t.begin("MOD-411 · 运行中剩余时间：零秒、整秒两侧向上取整；永久状态传了剩余也写")
	var d := _buff("timed", false, 4.5, 0, "", 1)
	var table := []
	for s in [0.0, 0.001, 0.999, 1.0, 1.001, 2.5, 3.0, 4.5]:
		var r := B.check(d, 0, s)
		_same(t, r, "剩 %s 秒" % str(s))
		table.append([s, r["time"]["seconds"]])
	t.eq(table, [[0.0, 0], [0.001, 1], [0.999, 1], [1.0, 1], [1.001, 2], [2.5, 3], [3.0, 3], [4.5, 5]], "向上取整：0 写 0，0.001 写 1，1.001 写 2")
	var perm := B.check(_buff("perm", false, 0.0, 0, "", 1), 0, 2.0)
	t.eq(perm["time"]["kind"], "left", "永久状态传了剩余时间也写「还剩」（调用方决定，只记）")
	var per := B.check(_buff("per", true, 0.0, 3, "", 1), 3, 7.2)
	t.eq([per["time"]["kind"], per["time"]["seconds"]], ["left", 8], "按层状态运行中：写剩余，不写每层时长")


static func run_stacks(t: TestCase) -> void:
	t.begin("MOD-411 · 多层多效果：数值按层乘；0 层按 1 层算、名字行不写 ×；不可叠层不写 ×")
	var d := _buff("multi", true, 0.0, 0, "", 2)
	var one := B.check(d, 1)
	var five := B.check(d, 5)
	_same(t, five, "5 层")
	t.eq([one["effects"], five["effects"]], [2, 2], "两条效果，条数不随层数变")
	t.check(five["lines"][0] != one["lines"][0] and five["lines"][0].contains("10"), "伤害 2 × 5 层 = 10（%s）" % five["lines"][0])
	var zero := B.check(d, 0)
	t.eq([zero["lines"], zero["count_shown"]], [one["lines"], false], "0 层：效果同 1 层，名字行不写 ×")
	var solo := B.check(_buff("solo", false, 0.0, 0, "", 1), 3)
	t.eq([solo["count_shown"], solo["count_want"]], [false, false], "不可叠层：传 3 层也不写 ×")


static func run_lang(t: TestCase) -> void:
	t.begin("MOD-411 · 中英各跑两轮：结果稳定、语言恢复")
	var defs := [_buff("perm", false, 0.0, 0, "", 1), _buff("timed", false, 4.5, 0, "", 2), _buff("per", true, 0.0, 3, "", 1)]
	for lang in ["zh", "en"]:
		for d in defs:
			var a := B.check(d, 2, 1.5, lang)
			var b := B.check(d, 2, 1.5, lang)
			_same(t, a, "%s %s" % [lang, d.id])
			t.eq(a["lines"], b["lines"], "%s %s：两轮一样" % [lang, d.id])
	t.eq(B.check(_buff("timed", false, 4.5, 0, "", 1), 0, -1.0, "en")["lines"].back(), "Lasts 4.5s", "英文定义时长")
	t.eq(UiText.lang, "zh", "语言已恢复")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-411 · 真实道具里的全部状态：中英、1 / 3 层、未传与传剩余时间都一致")
	var db := ItemDatabase.new()
	db.load_dir()
	var buffs := {}
	for id in db.ids():
		buffs.merge(Glossary.buffs_in_item(db.get_def(id)))
	var bad: Array = []
	var kinds := {}
	for id in buffs:
		var d: BuffDef = buffs[id]
		kinds[B.expect_time(d, -1.0)["kind"]] = int(kinds.get(B.expect_time(d, -1.0)["kind"], 0)) + 1
		for lang in ["zh", "en"]:
			for st in [1, 3]:
				for left in [-1.0, 2.4]:
					var r := B.check(d, st, left, lang)
					if not (r["time_same"] and r["body_same"] and r["count_shown"] == r["count_want"]):
						bad.append([String(id), lang, st, left])
	t.check(buffs.size() > 0, "状态 %d 个；时间行种类 %s" % [buffs.size(), str(kinds)])
	t.eq(bad.slice(0, 4), [], "全部一致（%d 处不一致）" % bad.size())
