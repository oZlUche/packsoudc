## MOD-40 08P1 开场盾 / 08P3 武器直伤两个开关（[Mod40Config] [Mod40Gear] [Mod40Run]），全部在 L2-12 原预查演练与原战斗上跑：
## T32 四态 9/6%、9/4%、6/4%、9/6%，单关只去对应一项、双关保留物品与历史；同名不同件按 UID、不继承；五件抢四个位 12 / 8% 与补位；
## space 三态；同布局无牌对照；过期换装拒；重复编译不叠加；开战锁定后关闭不重算；两次读回。
extends RefCounted

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const T := preload("res://core/run/faith/p07_trial_checkedgear.gd")

const S := Mod40Keys.SHIELD
const D := Mod40Keys.HIT


static func _cfg(off: Array) -> Mod40Config:
	return Mod40Config.without(off)


static func _sp(p: P07AppraiserCheckPractice, off: Array) -> Array:
	var l := Mod40Gear.look(p, _cfg(off))
	return [int(l["shield"]), int(l["pct"])]


## T32 四态：加工前、甲已加工、换未查丙、丙预查后
static func _states() -> Array:
	var out: Array = []
	var p := P07AppraiserCheckPractice.open(T.CARDS, {"cat": "numeric"})
	for key in ["sw_a", "sw_b", "mail"]:
		p.check(p.uid_of(key), [0])
	out.append(["加工前", P07AppraiserCheckPractice.from_dict(p.to_dict())])
	p.process(p.uid_of(T.OLD))
	out.append(["甲已加工", P07AppraiserCheckPractice.from_dict(p.to_dict())])
	p.next_chapter()
	p.unequip(p.uid_of(T.OLD))
	p.equip(p.uid_of(T.NEW))
	out.append(["换未查丙", P07AppraiserCheckPractice.from_dict(p.to_dict())])
	p.check(p.uid_of(T.NEW), [0])
	out.append(["丙预查后", P07AppraiserCheckPractice.from_dict(p.to_dict())])
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-40 · 配置：未设置开；false 关；非布尔只停本项；原服务不在 = absent")
	t.check(Mod40Keys.present(), "L2-12：预查演练在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var c := Mod40Config.from({"gear.shield": 0, "zz": 1})
	t.eq([c.reasons[S], c.on(D), c.unknown.has("zz")], ["invalid", true, true], "坏值只停本项，未知键留着不启用")
	t.eq(Mod40Config.from({}, false).reasons[D], "absent", "原服务不在")
	t.eq(Mod40Config.from_dict(Mod40Config.from({"gear.hit": false}).to_dict()).off_keys(), ["gear.hit"] as Array[String], "读回一致")


static func run_four(t: TestCase) -> void:
	t.begin("MOD-40 · A1 T32 四态：9/6、9/4、6/4、9/6；单关只去对应一项，双关保留物品与历史")
	var want := [[9, 6], [9, 4], [6, 4], [9, 6]]
	var i := 0
	for row in _states():
		var p: P07AppraiserCheckPractice = row[1]
		var before := JSON.stringify(p.to_dict())
		var w: Array = want[i]
		t.eq(_sp(p, []), w, "%s 全开" % row[0])
		t.eq(_sp(p, []), [int(p.plan()["shield"]), int(p.plan()["pct"])], "%s 全开 = 原 plan" % row[0])
		t.eq(_sp(p, [S]), [0, w[1]], "%s 关开场盾" % row[0])
		t.eq(_sp(p, [D]), [w[0], 0], "%s 关直伤" % row[0])
		t.eq(_sp(p, [S, D]), [0, 0], "%s 双关" % row[0])
		t.eq(JSON.stringify(p.to_dict()), before, "%s：看板不改物品、预查历史、加工" % row[0])
		i += 1
	var l := Mod40Gear.look(_states()[3][1], _cfg([S, D]))
	t.eq(l["off"], {"08P1": "disabled", "08P3": "disabled"}, "关着给原因")


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-40 · 同名不同件按 UID：换装前后不继承")
	var st := _states()
	var p: P07AppraiserCheckPractice = st[2][1]
	var a := p.uid_of(T.OLD)
	var c := p.uid_of(T.NEW)
	t.check(a != c and p.piece(a)["id"] == p.piece(c)["id"], "甲、丙同名不同 UID（%d / %d）" % [a, c])
	t.check(not R.checked(p.record, c), "丙没继承甲的预查")
	var l := Mod40Gear.look(p, _cfg([]))
	t.check(not (l["p1"]["rows"] as Array).has(c) and not (l["p3"]["rows"] as Array).has(c), "换未查丙：两列都不计丙")
	var q: P07AppraiserCheckPractice = st[3][1]
	var l2 := Mod40Gear.look(q, _cfg([]))
	t.check((l2["p1"]["rows"] as Array).has(c) and (l2["p3"]["rows"] as Array).has(c), "丙预查后：两列计丙")
	t.check(not (l2["inst"] as Dictionary).has(a), "甲不在装备区")


static func run_caps(t: TestCase) -> void:
	t.begin("MOD-40 · A2 五件抢四个位：12 盾、8% 上限与补位")
	var p := T.start_practice(T.S_FRESH)
	p.check(p.uid_of("kite"), [1])
	p.check(p.uid_of("plate"), [1])
	var l := Mod40Gear.look(p, _cfg([]))
	t.eq([l["shield"], l["pct"], (l["p1"]["rows"] as Array).size(), (l["p1"]["over"] as Array).size(), (l["p3"]["rows"] as Array).size(), (l["p3"]["over"] as Array).size()], [12, 8, 4, 1, 4, 1], "全开 12 / 8%，四个位、一件溢出")
	t.eq(_sp(p, [S]), [0, 8], "关开场盾：0 / 8%")
	t.eq(_sp(p, [D]), [12, 0], "关直伤：12 / 0")
	var fifth := int(l["p1"]["over"][0])
	t.eq(Mod40Gear.wear(p, _cfg([]), int(l["p1"]["rows"][0]), false, l)["why"], "", "按看板卸一件")
	var l2 := Mod40Gear.look(p, _cfg([]))
	t.check((l2["p1"]["rows"] as Array).has(fifth) and (l2["p3"]["rows"] as Array).has(fifth), "第五件（%d）补位" % fifth)
	t.eq([l2["shield"], l2["pct"]], [12, 8], "仍 12 / 8%")


static func run_space(t: TestCase) -> void:
	t.begin("MOD-40 · space 三态：edge / inner / crowded")
	var p := T.start_practice(T.S_SPACE)
	var got := {}
	for lay in ["edge", "inner", "crowded"]:
		p.set_layout(lay)
		got[lay] = [_sp(p, []), _sp(p, [S]), _sp(p, [D])]
	t.eq([got["edge"][0], got["inner"][0], got["crowded"][0]], [[6, 4], [3, 4], [3, 4]], "全开 6/3/3 盾、各 4%")
	t.eq([got["edge"][1], got["inner"][1], got["crowded"][1]], [[0, 4], [0, 4], [0, 4]], "关开场盾：只去盾")
	t.eq([got["edge"][2], got["inner"][2], got["crowded"][2]], [[6, 0], [3, 0], [3, 0]], "关直伤：只去增幅")


static func run_fight(t: TestCase) -> void:
	t.begin("MOD-40 · 开战：实际授予与吸收、直伤；同布局无牌对照；重复编译不叠加；锁定后关闭不重算")
	var p: P07AppraiserCheckPractice = _states()[3][1]
	var rec := Mod40Gear.fresh_rec()
	var on := Mod40Gear.fight(p, _cfg([]), rec, "f1")
	var orig: Dictionary = p.fight()["out"]
	t.eq([on["granted"], on["absorbed"], on["pct"], on["dealt_with"], on["boosted"]], [int(orig["plan"]["shield"]), int(orig["shield"]), int(orig["plan"]["pct"]), int(orig["dealt"]), int(orig["boosted"])], "全开 = 原 fight")
	t.check(int(on["dealt_with"]) > int(on["dealt_plain"]) and int(on["boosted"]) > 0, "直伤高于同布局无牌（%d > %d）" % [on["dealt_with"], on["dealt_plain"]])
	t.check(int(on["absorbed"]) > 0, "开场盾实吸收 %d" % on["absorbed"])
	var hit_off := Mod40Gear.fight(p, _cfg([D]), rec, "f2")
	t.eq([hit_off["granted"], hit_off["pct"], hit_off["boosted"], hit_off["dealt_with"]], [9, 0, 0, on["dealt_plain"]], "关直伤：盾照给，直伤回到无牌")
	var sh_off := Mod40Gear.fight(p, _cfg([S]), rec, "f3")
	t.eq([sh_off["granted"], sh_off["absorbed"], sh_off["pct"], sh_off["dealt_with"]], [0, 0, 6, on["dealt_with"]], "关开场盾：不给盾不吸收，直伤照原")
	var again := Mod40Gear.fight(p, _cfg([]), rec, "f4")
	t.eq([again["granted"], again["pct"], again["dealt_with"]], [on["granted"], on["pct"], on["dealt_with"]], "再编译一次不叠加")
	var lock := Mod40Gear.fight(p, _cfg([S, D]), rec, "f1")
	t.eq([lock["replay"], lock["granted"], lock["pct"], lock["dealt_with"]], [true, on["granted"], on["pct"], on["dealt_with"]], "f1 已锁定：关了也回原结果")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-40 · 过期换装拒")
	var p: P07AppraiserCheckPractice = _states()[2][1]
	var seen := Mod40Gear.look(p, _cfg([]))
	var before := JSON.stringify(p.to_dict())
	var r := Mod40Gear.wear(p, _cfg([S]), p.uid_of("sw_b"), false, seen)
	t.eq([r["why"], int(r["fresh"]["shield"]), JSON.stringify(p.to_dict()) == before], ["stale", 0, true], "看板后关项：拒，附新看板，一字不动")
	p.check(p.uid_of(T.NEW), [0])
	t.eq(Mod40Gear.wear(p, _cfg([]), p.uid_of("sw_b"), false, seen)["why"], "stale", "看板后又预查：拒")
	t.eq(Mod40Gear.wear(p, _cfg([]), p.uid_of("sw_b"), false, Mod40Gear.look(p, _cfg([])))["why"], "", "按新看板：照换")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-40 · 两次读回：演练、开关（含坏值）、锁定的开战")
	var p: P07AppraiserCheckPractice = _states()[3][1]
	var cfg := Mod40Config.from({"gear.hit": "x"})
	var rec := Mod40Gear.fresh_rec()
	var f := Mod40Gear.fight(p, cfg, rec, "f1")
	var got := Mod40Run.round_trip(p, cfg, rec)
	got = Mod40Run.round_trip(got[0], got[1], got[2])
	t.eq([JSON.stringify((got[0] as P07AppraiserCheckPractice).to_dict()) == JSON.stringify(p.to_dict()), (got[1] as Mod40Config).reasons[D]], [true, "invalid"], "演练与开关读回")
	var again := Mod40Gear.fight(got[0], _cfg([]), got[2], "f1")
	t.eq([again["replay"], again["pct"], again["dealt_with"]], [true, f["pct"], f["dealt_with"]], "读回后同号：锁定结果（直伤停着时的 0%）")
	t.eq((Mod40Run.restore({"practice": p.to_dict()})[1] as Mod40Config).off_keys(), [] as Array[String], "旧档：全开")
