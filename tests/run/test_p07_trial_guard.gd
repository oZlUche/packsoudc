## P07-T09 trial "leave one shield place free and still hold" ([P07TrialGuard]) on L2-19's [P07MarcusGuard]: three
## constructed places with a kite shield (9) and two round shields (5, 5), the real block of each definition; the goal
## is a free place while the shield group still gives the block and gives at least 11. Positive and negative choices,
## both answers, identities and the original order of two shields of one kind, one instance reported twice, the same
## choice for another character, identity passed explicitly (never by name or count), refusals, the contrast sample's
## core and nothing written or drawn.
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_guard.gd")
const G := preload("res://core/run/faith/p07_marcus_guard.gd")

const KITE := T.UID0 + 1
const R2 := T.UID0 + 2
const R3 := T.UID0 + 3


static func _p(points: float) -> int:
	return StatMath.from_float(points)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## [role, part in points] per place
static func _roles(r: Dictionary) -> Array:
	var out: Array = []
	for p in r["places"]:
		out.append([String(p["role"]), float(p["part"]) / T.ONE])
	return out


static func _after(s: Dictionary, res: Dictionary) -> Dictionary:
	return res["state"] if bool(res["ok"]) else s


static func run_facts(t: TestCase) -> void:
	t.begin("P07-T09 · 起点：三处位置装满鸢盾 1、圆盾 2、圆盾 3；格挡读真实定义（9、5、5）；盾身份按定义显式给；马库斯；无独立来源")
	var s := T.fresh(T.S_THREE)
	t.eq(s["places"], [KITE, R2, R3], "三处都装上，按原序")
	t.eq(String(s["ch"]), T.MARCUS, "马库斯本人")
	t.eq(int(s["other"]), 0, "第一样本没有独立来源")
	var rows := T.shields_of(T.S_THREE)
	t.eq(rows.map(func(r): return int(r["value"])), [_p(9), _p(5), _p(5)], "鸢盾 9、两面圆盾 5（真实定义，品质 0）")
	t.eq(T.block_of(&"kite_shield"), _p(float(T.def_of(&"kite_shield").combat.base_stats["block"])), "与定义里的格挡一致")
	t.eq(T.is_shield_of(T.S_THREE), {KITE: true, R2: true, R3: true}, "三件都按定义标为盾")
	t.eq([T.shield_name(T.S_THREE, KITE, "zh"), T.shield_name(T.S_THREE, R2, "zh"), T.shield_name(T.S_THREE, R3, "zh")],
		["鸢盾 1", "圆盾 2", "圆盾 3"], "名字带原序，两面圆盾分得开")
	t.eq(T.shield_name(T.S_THREE, R3, "en"), "Round Shield 3", "英文名")
	t.eq(T.spares(s), [], "没有闲置")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T09 · A1 卡内各行：全装 13 未留位；取下任一圆盾 11 达标、主盾不变；取下鸢盾 7、单留鸢盾 9 不达标；两面圆盾对调按身份与原序；重复上报不变两件；其他角色同选择 9")
	for row in T.A1:
		var r := T.look(T.state_of(row))
		t.eq(int(r["guard"]["group"]), _p(float(row[3])), "%s：盾组 %d" % [row[0], int(row[3])])
		t.eq(bool(r["met"]), bool(row[4]), "%s：%s" % [row[0], "达标" if bool(row[4]) else "不达标"])
	var full := T.look(T.fresh(T.S_THREE))
	var g: Dictionary = full["guard"]
	t.eq([int(g["main"]), int(g["main_value"])], [KITE, _p(9)], "全装：鸢盾 1 是主盾，全额 9")
	t.eq((g["seconds"] as Array).map(func(x): return [int(x["uid"]), int(x["value"]), int(x["part"])]),
		[[R2, _p(5), _p(2)], [R3, _p(5), _p(2)]], "两面圆盾是副盾，各 5，各折 2")
	t.eq([int(g["second_sum"]), int(g["second_part"]), int(g["group"])], [_p(10), _p(4), _p(13)], "副盾先合计 10 再折 40% 得 4；盾组 13")
	t.eq([String(g["win_from"]), int(g["win"])], [G.WIN_GROUP, _p(13)], "盾组胜出，挡 13")
	t.eq(full["gaps"], [T.G_NO_ROOM], "差：没有空位")
	t.eq(_roles(full), [[T.R_MAIN, 9.0], [T.R_SECOND, 2.0], [T.R_SECOND, 2.0]], "三处：主盾 9、副盾 2、副盾 2")
	for at in [1, 2]:
		var s := _after(T.fresh(T.S_THREE), T.take(T.fresh(T.S_THREE), at))
		var r := T.look(s)
		var off_uid := R2 if at == 1 else R3
		t.check(bool(r["met"]) and (r["gaps"] as Array).is_empty(), "取下位置 %d 的圆盾：达标" % (at + 1))
		t.eq([int(r["guard"]["main"]), int(r["guard"]["group"]), String(r["guard"]["win_from"])], [KITE, _p(11), G.WIN_GROUP],
			"取下位置 %d：主盾仍是鸢盾 1，盾组 11 胜出" % (at + 1))
		t.eq(r["empty"], [at], "空出位置 %d" % (at + 1))
		var c := T.compare(full, r)
		t.eq([c["group"], c["win"], c["lost"], c["same_main"]], [[_p(13), _p(11)], [_p(13), _p(11)], _p(2), true],
			"对照：盾组 13 → 11，少挡 2，主盾不变")
		t.eq(c["freed"], [at], "空出位置 %d" % (at + 1))
		t.eq(c["removed"], [{"uid": off_uid, "at": at, "role": T.R_SECOND, "part": _p(2)}], "取下的是那面副盾，原来贡献 2")
		t.eq(c["moved"], [], "没有挪位")
		t.eq(c["met"], [false, true], "原样不达标，所选达标")
	var no_kite := T.look(_after(T.fresh(T.S_THREE), T.take(T.fresh(T.S_THREE), 0)))
	t.eq([int(no_kite["guard"]["main"]), int(no_kite["guard"]["group"])], [R2, _p(7)], "取下鸢盾：圆盾 2 接主盾，5 + 2 = 7")
	t.eq(no_kite["gaps"], [T.G_LOW], "取下鸢盾：有空位，差在盾组不到 11")
	var c2 := T.compare(full, no_kite)
	t.eq([c2["same_main"], c2["lost"], c2["freed"], c2["removed"]], [false, _p(6), [0], [{"uid": KITE, "at": 0, "role": T.R_MAIN, "part": _p(9)}]],
		"对照：主盾换了，少挡 6；空出位置 1，取下的是主盾，贡献 9")
	var kite_only := T.look(T.state_of(T.A1[4]))
	t.eq([int(kite_only["guard"]["group"]), int(kite_only["guard"]["second_part"]), kite_only["empty"]], [_p(9), 0, [1, 2]],
		"单留鸢盾：没有副盾，9；空出两处")
	t.eq(kite_only["gaps"], [T.G_LOW], "单留鸢盾：差在盾组不到 11")


static func run_identity(t: TestCase) -> void:
	t.begin("P07-T09 · 两面同名圆盾互换：按各自身份和原序；同一件重复上报只算一件；身份显式给，不按名字、件数或面板总值")
	var s := _after(T.fresh(T.S_THREE), T.swap(T.fresh(T.S_THREE), 1, 2))
	t.eq(s["places"], [KITE, R3, R2], "对调后位置 2 放圆盾 3、位置 3 放圆盾 2")
	var r := T.look(s)
	t.eq((r["guard"]["seconds"] as Array).map(func(x): return int(x["uid"])), [R2, R3], "副盾仍按原序：圆盾 2 在前")
	t.eq((r["places"] as Array).map(func(p): return int(p["n"])), [1, 3, 2], "每处显示的是自己的那一面（编号跟着盾走）")
	t.eq(int(r["guard"]["group"]), _p(13), "数值不变")
	var off := T.look(_after(s, T.take(s, 1)))
	t.eq([int(off["guard"]["group"]), (off["guard"]["seconds"] as Array).map(func(x): return int(x["uid"]))], [_p(11), [R2]],
		"对调后取下位置 2（圆盾 3）：剩圆盾 2 作副盾，11 达标")
	t.check(bool(off["met"]), "对调后的解同样成立")
	var full := T.look(T.fresh(T.S_THREE))
	var moved := T.compare(full, T.look(T.state_of(T.A1[5])))
	t.eq([moved["freed"], moved["removed"], moved["moved"]], [[1], [{"uid": R3, "at": 2, "role": T.R_SECOND, "part": _p(2)}],
		[{"uid": R2, "from": 1, "to": 2}]], "对照按身份：空出位置 2，取下的是圆盾 3（不是原在位置 2 的圆盾 2），圆盾 2 挪到位置 3")
	var dup := T.look(T.state_of(T.A1[6]))
	t.eq(int(dup["guard"]["group"]), _p(11), "圆盾 2 报两次：只算一件，9 + 2 = 11，不是 13")
	t.eq((dup["guard"]["dropped"] as Array).map(func(d): return [int(d["uid"]), String(d["why"])]), [[R2, G.DROP_DUP]], "多出的那次按重复剔除")
	t.eq(_roles(dup)[2], [T.R_DROPPED, 0.0], "第三处标为剔除，不贡献")
	t.eq([dup["empty"], dup["gaps"]], [[], [T.G_NO_ROOM]], "重复占着的位置不算空，不达标")
	var cdup := T.compare(T.look(T.fresh(T.S_THREE)), dup)
	t.eq([cdup["freed"], cdup["dups"], cdup["removed"].map(func(x): return int(x["uid"]))], [[], [{"uid": R2, "at": 2}], [R3]],
		"对照：没有空位；位 3 的重复注明已忽略；圆盾 3 确实不在了才列取下")
	var named := {KITE: true, R2: true, R3: false}
	var r3_not := T.look(T.fresh(T.S_THREE), named)
	t.eq([int(r3_not["guard"]["group"]), int(r3_not["guard"]["other_value"]), String(r3_not["guard"]["other_kind"])],
		[_p(11), _p(5), G.SRC_ITEM], "圆盾 3 不给盾身份：同名也不进组，留作自己的独立来源 5；盾组 11")
	t.eq(_roles(r3_not)[2], [T.R_DROPPED, 0.0], "它在位置上标为不在组里")
	var r3_take := T.look(_after(T.fresh(T.S_THREE), T.take(T.fresh(T.S_THREE), 1)), named)
	t.eq([int(r3_take["guard"]["group"]), r3_take["gaps"]], [_p(9), [T.G_LOW]],
		"再取下圆盾 2：装备两件、面板合计 14，盾组只有 9，不达标")
	var two := T.look(_after(T.fresh(T.S_THREE), T.take(T.fresh(T.S_THREE), 2)))
	var total := 0
	for p in two["places"]:
		total += int(p["value"])
	t.check(total == _p(14) and int(two["guard"]["win"]) == _p(11), "达标时面板合计 14、实际挡 11：按协防结果判，不按合计")


static func run_other_character(t: TestCase) -> void:
	t.begin("P07-T09 · 同一选择换其他角色：原规则只取最高一层，9；借不到协防")
	for row in [[1, 2, 3], [1, 2, 0], [1, 0, 0]]:
		var s := T.state_of(["", row, T.MARCUS])
		var ours := T.look(s)
		var theirs := T.look(_after(s, T.set_ch(s, T.OTHER_CH)))
		t.eq(int(theirs["guard"]["win"]), _p(9), "%s：其他角色挡 9" % str(row))
		t.eq(int(ours["plain"]["win"]), _p(9), "%s：马库斯同选择的原规则对照也是 9" % str(row))
		t.check((theirs["gaps"] as Array).has(T.G_NO_GUARD) and not bool(theirs["met"]), "%s：其他角色差在没有协防" % str(row))
		t.eq(int(theirs["marcus"]["group"]), int(ours["guard"]["group"]), "%s：换角色只换规则，马库斯那一栏不变" % str(row))
	t.eq(T.set_ch(T.fresh(T.S_THREE), "brute")["why"], T.W_BAD_CH, "未知角色拒绝")


static func run_actions(t: TestCase) -> void:
	t.begin("P07-T09 · 逐件取下、放回、对调；拒绝时不改状态；放回后与起点一致")
	var s0 := T.fresh(T.S_THREE)
	var sig0 := T.sig(T.look(s0))
	var a := T.take(s0, 1)
	t.check(bool(a["ok"]) and T.spares(a["state"]) == [R2], "取下位置 2：圆盾 2 闲置")
	t.eq(s0["places"], [KITE, R2, R3], "原状态不被改")
	var b := T.put(a["state"], R2)
	t.check(bool(b["ok"]) and T.sig(T.look(b["state"])) == sig0, "放回第一个空位：与起点一致")
	var c := T.put(a["state"], R2, 2)
	t.eq([c["ok"], c["why"]], [false, T.W_TAKEN], "放到已占的位置：拒绝")
	t.eq([T.take(a["state"], 1)["why"], T.take(s0, 3)["why"], T.take(s0, -1)["why"]], [T.W_EMPTY, T.W_BAD_PLACE, T.W_BAD_PLACE],
		"取空位、越界：拒绝")
	t.eq([T.put(s0, R2)["why"], T.put(a["state"], KITE)["why"], T.put(a["state"], T.UID0 + 9)["why"]],
		[T.W_WORN, T.W_WORN, T.W_UNKNOWN], "放已装上的、未知的：拒绝")
	var full_again := _after(a["state"], T.put(a["state"], R2, 1))
	t.eq(T.put(full_again, R3)["why"], T.W_WORN, "满了再放：已装上")
	var bare := T.fresh(T.S_THREE)
	for at in 3:
		bare = _after(bare, T.take(bare, at))
	t.eq(bare["places"], [0, 0, 0], "三件都取下")
	var none := T.look(bare)
	t.eq([int(none["guard"]["win"]), String(none["guard"]["win_from"]), none["gaps"]], [0, G.WIN_NONE, [T.G_NO_SHIELD, T.G_LOW]],
		"全空：没有格挡；差在没有盾、不到 11")
	var back := _after(bare, T.put(bare, R3, 0))
	t.eq(back["places"], [R3, 0, 0], "可以把任一面放到任一处")
	t.eq(T.swap(s0, 1, 1)["why"], T.W_SAME, "同一处对调：拒绝")
	t.eq(T.swap(s0, 0, 5)["why"], T.W_BAD_PLACE, "越界对调：拒绝")
	var sw := _after(a["state"], T.swap(a["state"], 0, 1))
	t.eq(sw["places"], [0, KITE, R3], "可以和空位对调")


static func run_contrast_core(t: TestCase) -> void:
	t.begin("P07-T09 · 对照样本核心（A2 再接界面）：先到的独立格挡 11 与留位后的盾组 11 同值，原独立来源胜出；调到 10 原解成立；失效仍占位")
	var s := T.fresh(T.S_TIED)
	t.eq(int(s["other"]), _p(11), "对照样本带独立格挡 11")
	var full := T.look(s)
	t.eq([String(full["guard"]["win_from"]), int(full["guard"]["win"])], [G.WIN_GROUP, _p(13)], "全装 13 胜过 11")
	var one_off := T.look(_after(s, T.take(s, 1)))
	t.eq([int(one_off["guard"]["group"]), String(one_off["guard"]["win_from"]), int(one_off["guard"]["other_uid"])],
		[_p(11), G.WIN_OTHER, -1], "留位后盾组 11，与独立 11 同值：原独立来源胜出")
	t.eq(one_off["gaps"], [T.G_OTHER], "差在胜出来源")
	var ten := _after(s, T.set_other(s, 10))
	var ten_off := T.look(_after(ten, T.take(ten, 1)))
	t.check(bool(ten_off["met"]) and String(ten_off["guard"]["win_from"]) == G.WIN_GROUP, "独立来源调到 10：原解再次成立")
	var dead := _after(s, T.set_off(s, KITE, true))
	var dl := T.look(dead)
	t.eq([dl["empty"], _roles(dl)[0]], [[], [T.R_DROPPED, 0.0]], "鸢盾失效：仍占位置，不算腾空，不进组")
	t.eq(String(dl["places"][0]["why"]), G.DROP_INACTIVE, "剔除原因：已失效")
	var cd := T.compare(full, dl)
	t.eq([cd["freed"], cd["removed"], cd["stopped"]], [[], [], [{"uid": KITE, "at": 0, "role": T.R_MAIN, "part": _p(9)}]],
		"对照：没有空出、没有取下；鸢盾失效仍在位 1，原来是主盾，计 9")
	t.eq([int(dl["guard"]["main"]), int(dl["guard"]["group"])], [R2, _p(7)], "失效后圆盾 2 接主盾，7")
	var alive := _after(dead, T.set_off(dead, KITE, false))
	t.eq(T.sig(T.look(alive)), T.sig(full), "恢复后与原来一致")
	t.eq(T.set_off(_after(s, T.take(s, 0)), KITE, true)["why"], T.W_NOT_ON, "不在位置上的不能设失效")
	t.eq([T.set_other(s, -1)["why"], T.set_other(s, T.OTHER_MAX + 1)["why"]], [T.W_BAD_VALUE, T.W_BAD_VALUE], "独立来源越界（0～12 以外）：拒绝")
	var zero := T.look(_after(s, T.set_other(s, 0)))
	t.eq([int(zero["guard"]["other_value"]), String(zero["guard"]["other_kind"])], [0, ""], "独立来源 0：没有这一层")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T09 · 只做演练计算：物品编号计数器、全局随机流、user:// 文件、真实定义都不动；同一输入结果相同")
	var uid0 := ItemInstance._next_uid
	var files0 := _user_files()
	seed(20261217)
	var r0 := randi()
	seed(20261217)
	var kite_block := T.def_of(&"kite_shield").combat.base_stats.duplicate()
	var sigs: Array = []
	for i in 2:
		for row in T.A1:
			sigs.append(T.sig(T.look(T.state_of(row))))
	t.eq(sigs.slice(0, T.A1.size()), sigs.slice(T.A1.size()), "同一输入两次结果一样")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(_user_files(), files0, "user:// 下的文件不动")
	t.eq(T.def_of(&"kite_shield").combat.base_stats, kite_block, "鸢盾定义不动")


static func run_edge(t: TestCase) -> void:
	t.begin("P07-T09 · 非盾层：铆钉挎包里的锁子甲按包的规则得格挡，不是盾，留作自己的独立来源；没有可用盾时由它给格挡；失效、恢复、取下时的标记")
	t.eq(T.piece_block(), _p(2), "挎包给护甲和盾的格挡 2（读真实定义）")
	t.check(not T.def_of(T.PIECE).has_tag(&"shield") and T.def_of(T.PIECE_BAG).bag_targets(T.def_of(T.PIECE)), "锁子甲不是盾，但在挎包目标里")
	var s := T.fresh(T.S_EDGE)
	t.eq(T.is_shield_of(T.S_EDGE)[T.PIECE_UID], false, "锁子甲显式标为非盾")
	var r := T.look(s)
	t.eq([int(r["guard"]["group"]), int(r["guard"]["other_value"]), int(r["guard"]["other_uid"]), String(r["guard"]["other_kind"])],
		[_p(13), _p(2), T.PIECE_UID, G.SRC_ITEM], "全装：盾组 13，锁子甲是独立来源 2（非盾物品）")
	t.check(not bool(r["piece"]["shield"]) and not bool(r["piece"]["wins"]), "它不进组，也没胜出")
	var one := T.look(_after(s, T.take(s, 2)))
	t.check(bool(one["met"]), "取下一面圆盾仍达标：非盾层不影响")
	var bare := s
	for at in 3:
		bare = _after(bare, T.take(bare, at))
	var none := T.look(bare)
	t.eq([String(none["guard"]["win_from"]), int(none["guard"]["win"]), none["gaps"]], [G.WIN_OTHER, _p(2), [T.G_NO_SHIELD, T.G_LOW]],
		"三面都取下：没有盾，由锁子甲给 2")
	t.check(bool(none["piece"]["wins"]), "标出是它胜出")
	var dead := s
	for uid in [KITE, R2, R3]:
		dead = _after(dead, T.set_off(dead, uid, true))
	var dl := T.look(dead)
	t.eq([dl["empty"], dl["gaps"]], [[], [T.G_NO_ROOM, T.G_NO_SHIELD, T.G_LOW]], "三面都失效：位置都还占着；没有可用盾")
	t.eq((dl["places"] as Array).map(func(p): return String(p["why"])), [G.DROP_INACTIVE, G.DROP_INACTIVE, G.DROP_INACTIVE], "每处的剔除原因：已失效")
	var taken: Dictionary = T.take(dead, 0)["state"]
	t.eq(taken["off"], [R2, R3], "取下失效的鸢盾：它的失效标记一起去掉")
	var back: Dictionary = T.put(taken, KITE, 0)["state"]
	t.eq(int(T.look(back)["guard"]["main"]), KITE, "放回后它是好的，重新当主盾")
	t.check(T.same(_after(dead, T.set_off(dead, R2, false)), _after(dead, T.set_off(dead, R2, false))), "同一选择判为相同")
	t.check(not T.same(dead, s), "失效不同就是不同的选择")


static func run_zero(t: TestCase) -> void:
	t.begin("P07-T09 · 零值：独立来源调到 0 就没有这一层；同值归独立来源；10 让盾组胜出")
	var s := T.fresh(T.S_TIED)
	var steps := {}
	for v in [0, 10, 11, 12]:
		var one: Dictionary = T.take(_after(s, T.set_other(s, v)), 1)["state"]
		var r := T.look(one)
		steps[v] = [String(r["guard"]["win_from"]), bool(r["met"])]
	t.eq(steps, {0: [G.WIN_GROUP, true], 10: [G.WIN_GROUP, true], 11: [G.WIN_OTHER, false], 12: [G.WIN_OTHER, false]},
		"留位后盾组 11：独立来源 0 / 10 时盾组胜出，11 同值或 12 更高时独立来源胜出")
	var zero := T.look(_after(s, T.set_other(s, 0)))
	t.eq(T.layers(_after(s, T.set_other(s, 0))).filter(func(l): return int(l["uid"]) < 0), [], "0 不成层")
	t.eq(int(zero["guard"]["other_value"]), 0, "没有独立来源")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T09 · 两级提示：一级只说差在哪（空位、协防、可用盾、胜出来源、盾组数值），二级再说主盾全额、副盾合计折算、同值归属、失效仍占位；达标后没有")
	var keys := func(r: Dictionary, level: int) -> Array:
		return T.hint(r, level).map(func(h): return String(h["key"]))
	var full := T.look(T.fresh(T.S_THREE))
	t.eq(keys.call(full, 1), ["room"], "全装一级：差一处空位")
	t.eq(keys.call(full, 2), ["room", "main", "seconds"], "全装二级：加主盾与副盾的算法")
	var sec: Dictionary = T.hint(full, 2)[2]
	t.eq([sec["sum"], sec["part"], (sec["seconds"] as Array).size()], [_p(10), _p(4), 2], "副盾：5 + 5 = 10 → 4")
	var no_kite := T.look(T.state_of(T.A1[3]))
	var low: Dictionary = T.hint(no_kite, 1)[0]
	t.eq([low["key"], low["group"], low["need"]], ["value", _p(7), _p(11)], "取下鸢盾一级：盾组 7、要 11")
	var tied := T.fresh(T.S_TIED)
	var tie := T.look(T.take(tied, 1)["state"])
	t.eq(keys.call(tie, 1), ["source"], "同值一级：差在胜出来源")
	t.eq([T.hint(tie, 1)[0]["other"], T.hint(tie, 1)[0]["group"], T.hint(tie, 1)[0]["kind"]], [_p(11), _p(11), G.SRC_TEMP], "写出 11 对 11、临时格挡")
	t.eq(keys.call(tie, 2), ["source", "main", "seconds", "tie"], "同值二级：加同值归属")
	var other := T.look(T.state_of(T.A1[8]))
	t.eq([T.hint(other, 1), T.hint(other, 2)], [[], []], "其他角色只作对照，不给提示（不让玩家去试无解的目标）")
	var bare := T.fresh(T.S_THREE)
	for at in 3:
		bare = T.take(bare, at)["state"]
	t.eq(keys.call(T.look(bare), 2), ["shield", "value"], "全空：没有盾、不到 11（没有主盾可解释）")
	var dead: Dictionary = T.set_off(T.fresh(T.S_THREE), R3, true)["state"]
	t.eq(keys.call(T.look(dead), 2), ["room", "main", "seconds", "off_place"], "失效仍占位：二级点明")
	var met := T.look(T.state_of(T.A1[1]))
	t.eq([T.hint(met, 1), T.hint(met, 2)], [[], []], "达标后没有提示")
	t.eq(T.hint(full, 0), [], "零级没有提示")
