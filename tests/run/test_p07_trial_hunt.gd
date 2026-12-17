## P07-T01 hunt trial ([P07TrialHunt]) on the real hunt perk, items and battle rules: the goal (armour and recovery
## both really lower after one fight) is judged from the run's own stage events, never a fixed answer; the original
## and the choice share one start; isolated ledgers and real fights stay apart; a short fight reaches only the first
## stage; armour with a max but none left is eligible yet takes nothing; a second target gone by the second stage gives
## the original increment, never both; hints come one level at a time and never pick for the player; the uid counter,
## the global random stream and user:// stay as they were.
extends RefCounted

const H := preload("res://core/run/faith/p07_hunt_split.gd")
const P := preload("res://core/run/faith/p07_hunt_split_practice.gd")
const T := preload("res://core/run/faith/p07_trial_hunt.gd")


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


## The armour cut a percent of the max makes ([method HuntDismantle._reach])
static func _cut(base: int, percent: int) -> int:
	return StatMath.mul(base, StatMath.from_percent(percent))


## The flat recovery loss of [param percent] on [param regen] ([method HuntDismantle._reach])
static func _regen_loss(regen: int, percent: int) -> int:
	return StatMath.from_float(maxi(1, ceili(StatMath.to_float(StatMath.mul(regen, StatMath.from_percent(percent))))))


static func _user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(_user_files(dir.path_join(sub)))
	return out


static func _targets(r: Dictionary) -> Array:
	return (r["stages"] as Array).map(func(s): return [int(s["stage"]), String(s["kind"]), String(s["target"])])


static func run_samples(t: TestCase) -> void:
	t.begin("P07-T01 · 样本：隔离账本三份、实战四份；护甲当前与上限、恢复、能拆的项都从样本读；余量区分有没有和还剩没剩")
	t.eq(T.SAMPLES.size(), T.ISOLATED.size() + T.REAL.size(), "样本 = 隔离 + 实战")
	for s in T.ISOLATED:
		t.check(T.is_isolated(s) and not (s in T.REAL), "%s 是隔离账本" % s)
	for s in T.REAL:
		t.check(not T.is_isolated(s), "%s 是实战" % s)
	var full := T.facts(T.S_FULL)
	t.eq([full["armor_max"], full["armor"], full["regen"]], [_fp(100.0), _fp(100.0), _fp(10.0)], "满甲样本：护甲 100/100，恢复 10/秒")
	var bare := T.facts(T.S_BARE)
	t.eq([bare["armor_max"], bare["armor"], bare["regen"]], [_fp(100.0), 0, _fp(10.0)], "空甲样本：上限 100，当前 0")
	t.eq(T.room(T.S_BARE)[String(H.ARMOR)], {"has": true, "left": false}, "空甲：有护甲这一项，没有余量")
	t.eq(T.room(T.S_FULL)[String(H.ARMOR)], {"has": true, "left": true}, "满甲：有且有余量")
	t.eq(T.room(T.S_REGEN)[String(H.ARMOR)], {"has": false, "left": false}, "无甲弓手：没有护甲")
	t.eq(T.facts(T.S_PIERCE), P.foe_facts(P.SCENE_ARMORED), "穿甲样本打的就是演练里带甲会回血的弓手")
	t.eq(T.my_weapon(T.S_PIERCE), T.PIERCE_WEAPON, "穿甲样本：你带真实穿甲武器")
	t.eq(T.my_weapon(T.S_ARMORED), P.ME_WEAPON, "其余实战：演练原来的手斧")
	t.check(T.targets(T.S_FULL).has(H.ARMOR) and T.targets(T.S_FULL).has(H.REGEN), "满甲样本能拆护甲和恢复")


static func run_a1(t: TestCase) -> void:
	t.begin("P07-T01 · A1 隔离账本：满甲 100、恢复 10/秒打到第二档；原样专拆护甲共减 20；先甲后恢复、先恢复后甲各减 10 和 1/秒，都达标；换副标为节奏或不选副标不达标")
	var par := H.params()
	var w1 := int(par["weaken1"])
	var w2 := int(par["weaken2"])
	var hundred := _fp(100.0)
	var ten := _fp(10.0)
	var a := T.attempt(T.S_FULL, H.ARMOR, H.REGEN, T.L_LONG)
	t.check(a["isolated"], "隔离账本标明")
	t.eq(T.lost(a["original"], H.ARMOR), _cut(hundred, w2), "原样专拆护甲：两档共减 %d%% = 20" % w2)
	t.eq(T.lost(a["original"], H.REGEN), 0, "原样不动恢复")
	t.check(not T.met(a["original"]), "原样不达标（只少了护甲）")
	t.eq([T.lost(a["chosen"], H.ARMOR), T.lost(a["chosen"], H.REGEN)], [_cut(hundred, w1), _regen_loss(ten, w1)], "先甲后恢复：护甲 −10，恢复 −1/秒")
	t.check(a["met"] and (a["gaps"] as Array).is_empty(), "先甲后恢复达标")
	t.eq(_targets(a["chosen"]), [[1, H.D_STAGE1, String(H.ARMOR)], [2, H.D_REPLACE, String(H.REGEN)]], "两次削弱落点：第一档护甲，第二档改拆恢复")
	t.eq(a["lost"], {String(H.ARMOR): [_cut(hundred, w2), _cut(hundred, w1)], String(H.REGEN): [0, _regen_loss(ten, w1)]}, "原样与所选并排，各项分开不相加")
	var ch: Array = a["changed"]
	t.eq(ch.size(), 1, "只有第二档走法不同")
	t.eq([ch[0]["stage"], ch[0]["original"]["target"], ch[0]["chosen"]["target"]], [2, String(H.ARMOR), String(H.REGEN)], "改变的事件：第二档，原样护甲 → 所选恢复")
	t.eq([ch[0]["original"]["from"], ch[0]["original"]["to"]], [hundred - _cut(hundred, w1), hundred - _cut(hundred, w2)], "原样第二档前后值")
	var b := T.attempt(T.S_FULL, H.REGEN, H.ARMOR, T.L_LONG)
	t.eq([T.lost(b["chosen"], H.ARMOR), T.lost(b["chosen"], H.REGEN)], [_cut(hundred, w1), _regen_loss(ten, w1)], "先恢复后甲：恢复 −1/秒，护甲 −10")
	t.check(b["met"], "先恢复后甲也达标")
	t.eq(T.lost(b["original"], H.REGEN), _regen_loss(ten, w1) + _regen_loss(ten - _regen_loss(ten, w1), w2 - w1), "这时原样是专拆恢复两档")
	var c := T.attempt(T.S_FULL, H.ARMOR, H.TEMPO, T.L_LONG)
	t.check(not c["met"] and H.TEMPO in [StringName(String(T.stage_of(c["chosen"], 2)["target"]))], "副标换节奏：第二档落节奏，不达标")
	t.eq(c["gaps"], [T.G_OFF_GOAL], "差距：两项不是护甲和恢复")
	var d := T.attempt(T.S_FULL, H.ARMOR, &"", T.L_LONG)
	t.eq([d["met"], d["gaps"], d["changed"]], [false, [T.G_NO_SECOND], []], "不选副标：与原样同一份，差距是没有副标")
	t.check(T.example()["met"] and T.example()["sample"] == T.S_FULL, "只读示例：满甲先甲后恢复达标")


static func run_real(t: TestCase) -> void:
	t.begin("P07-T01 · A1 实战：穿甲样本真打 30 秒，先甲后恢复、先恢复后甲都达标，前后值与隔离账本一致；手斧打带甲弓手时护甲先被打空，换顺序也不达标；原样与共用规则同一场")
	var iso := T.attempt(T.S_FULL, H.ARMOR, H.REGEN, T.L_LONG)
	for pair in [[H.ARMOR, H.REGEN], [H.REGEN, H.ARMOR]]:
		var a := T.attempt(T.S_PIERCE, pair[0], pair[1], T.L_LONG)
		var tag := "%s→%s" % pair
		t.check(not a["isolated"], "%s：实战标明" % tag)
		t.check(a["met"], "%s：穿甲实战达标" % tag)
		var r: Dictionary = a["chosen"]
		t.check(int(T.stage_of(r, 1)["t"]) < int(T.stage_of(r, 2)["t"]), "%s：第一档先到" % tag)
		var j := T.attempt(T.S_FULL, pair[0], pair[1], T.L_LONG)
		t.eq([T.lost(r, H.ARMOR), T.lost(r, H.REGEN)], [T.lost(j["chosen"], H.ARMOR), T.lost(j["chosen"], H.REGEN)], "%s：削弱量与隔离账本相同" % tag)
		t.check(r["sig"] != "" and r["sig"] != a["original"]["sig"], "%s：所选与原样是两场不同的真实对战" % tag)
	t.eq(iso["chosen"]["sig"], "", "隔离账本没有战斗记录")
	for pair in [[H.ARMOR, H.REGEN], [H.REGEN, H.ARMOR]]:
		var a := T.attempt(T.S_ARMORED, pair[0], pair[1], T.L_LONG)
		var tag := "手斧 %s→%s" % pair
		t.check(not a["met"] and T.G_EMPTY_ARMOR in (a["gaps"] as Array), "%s：护甲先被打空，护甲那一档没有可少的，不达标" % tag)
		var on_armor := (a["chosen"]["stages"] as Array).filter(func(s): return StringName(String(s["target"])) == H.ARMOR)
		t.check(not on_armor.is_empty() and on_armor.all(func(s): return int(s["from"]) == 0 and not bool(s["real"])), "%s：落到护甲时前后都是 0" % tag)
	var mine := T.run(T.S_ARMORED, H.ARMOR, &"", T.L_LONG)
	var shared := P.run(P.SCENE_ARMORED, H.ARMOR, &"", true)
	t.eq([mine["sig"], mine["end"], mine["winner"]], [shared["sig"], shared["end"], shared["winner"]], "原样 30 秒 = 共用狩猎规则打的同一场")


static func run_a2(t: TestCase) -> void:
	t.begin("P07-T01 · A2 边界：短战只到第一档；上限在而当前护甲为零有资格但实减零；副标失效回原增量，不两处同扣；没有护甲的对手说明缺什么")
	var par := H.params()
	var hundred := _fp(100.0)
	for s in [T.S_FULL, T.S_PIERCE]:
		var a := T.attempt(s, H.ARMOR, H.REGEN, T.L_SHORT)
		t.eq([(a["chosen"]["stages"] as Array).size(), a["met"]], [1, false], "%s 短战：只到第一档，不达标" % s)
		t.check(T.G_SHORT in (a["gaps"] as Array), "%s 短战：差距是没到第二档" % s)
		t.check(int(a["chosen"]["points"]) < int(par["stage2"]), "%s 短战：有效命中不到第二档的 %d 点" % [s, int(par["stage2"])])
	var bare := T.attempt(T.S_BARE, H.ARMOR, H.REGEN, T.L_LONG)
	var s1 := T.stage_of(bare["chosen"], 1)
	t.check(H.applies(H.ARMOR, T.facts(T.S_BARE)), "空甲：护甲仍有资格当标记")
	t.eq([s1["target"], s1["from"], s1["to"], s1["real"]], [String(H.ARMOR), 0, 0, false], "空甲：第一档落护甲，0 → 0，实减零")
	t.check(not bare["met"] and T.G_EMPTY_ARMOR in (bare["gaps"] as Array), "空甲：不达标，差距是护甲没有可少的")
	t.check(T.lost(bare["chosen"], H.REGEN) > 0, "空甲：第二档恢复照样真的少了")
	var fade := T.attempt(T.S_FADE, H.ARMOR, H.REGEN, T.L_LONG)
	var s2 := T.stage_of(fade["chosen"], 2)
	t.eq([s2["kind"], s2["target"], s2["why"]], [H.D_ORIGINAL, String(H.ARMOR), H.W_GONE], "副标失效：第二档回到主标原增量")
	t.eq([T.lost(fade["chosen"], H.ARMOR), T.lost(fade["chosen"], H.REGEN)], [_cut(hundred, int(par["weaken2"])), 0], "副标失效：护甲照原样减 20，恢复不扣")
	t.eq((fade["chosen"]["stages"] as Array).size(), 2, "只两档，没有第三次落点")
	t.eq(fade["gaps"], [T.G_GONE], "差距：副标到第二档时已经不在")
	t.eq(fade["changed"], [], "副标失效后与原样同一份")
	var fr := T.attempt(T.S_FADE, H.REGEN, H.ARMOR, T.L_LONG)
	t.check(fr["met"], "同一样本先恢复后甲：恢复在第一档就削到了，达标（不是写死答案）")
	var none := T.attempt(T.S_REGEN, H.REGEN, H.TEMPO, T.L_LONG)
	t.eq(none["gaps"], [T.G_NO_ARMOR], "没有护甲的弓手：差距只说没有护甲")


static func run_hints(t: TestCase) -> void:
	t.begin("P07-T01 · 按需提示：达标没有提示；第一级说余量和两档落点；第二级只指出可调的变量，不替玩家选")
	t.eq(T.hint(T.example(), 1), [], "达标：没有提示")
	var short := T.attempt(T.S_FULL, H.ARMOR, H.REGEN, T.L_SHORT)
	var h1 := T.hint(short, 1)
	t.eq(h1.slice(0, 2).map(func(h): return [h["key"], h["target"]]), [["room_ok", String(H.ARMOR)], ["room_ok", String(H.REGEN)]], "第一级：护甲和恢复都有余量")
	t.eq(h1.slice(2).map(func(h): return [h["key"], h["stage"], h["target"]]), [["went", 1, String(H.ARMOR)]], "第一级：这一战第一档落在护甲")
	t.eq(T.hint(short, 2).map(func(h): return h["key"]), ["change_length"], "第二级：可调交手长度")
	t.eq(T.hint(T.attempt(T.S_FULL, H.ARMOR, &"", T.L_LONG), 2).map(func(h): return h["key"]), ["change_second"], "没选副标：第二级指副标")
	t.eq(T.hint(T.attempt(T.S_BARE, H.ARMOR, H.REGEN, T.L_LONG), 1)[0]["key"], "room_empty", "空甲：第一级说护甲没有余量")
	t.eq(T.hint(T.attempt(T.S_BARE, H.ARMOR, H.REGEN, T.L_LONG), 2).map(func(h): return h["key"]), ["change_order"], "空甲：第二级指顺序")
	t.eq(T.hint(T.attempt(T.S_FADE, H.ARMOR, H.REGEN, T.L_LONG), 2).map(func(h): return h["key"]), ["second_gone"], "副标失效：第二级说副标到时已不在")
	t.eq(T.hint(T.attempt(T.S_REGEN, H.REGEN, H.TEMPO, T.L_LONG), 1)[0]["key"], "room_none", "无甲：第一级说没有护甲")
	t.eq(T.hint(T.attempt(T.S_REGEN, H.REGEN, H.TEMPO, T.L_LONG), 2).map(func(h): return h["key"]), ["change_sample"], "无甲：第二级指换样本")
	t.eq(T.hint(short, 0), [], "第 0 级没有提示")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-T01 · 隔离：跑遍样本 × 长度，物品编号计数器、全局随机流、user:// 都不变；同一选择跑两次一样")
	var uid0 := ItemInstance._next_uid
	var files := _user_files()
	seed(6161)
	var r0 := randi()
	seed(6161)
	for s in T.SAMPLES:
		var ts := T.targets(s)
		for length in T.LENGTHS:
			T.attempt(s, ts[0] if ts.size() > 0 else &"", ts[1] if ts.size() > 1 else &"", length)
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不变")
	t.eq(randi(), r0, "全局随机流不变")
	t.eq(_user_files(), files, "user:// 下文件不变")
	var a := T.attempt(T.S_PIERCE, H.ARMOR, H.REGEN, T.L_LONG)
	var b := T.attempt(T.S_PIERCE, H.ARMOR, H.REGEN, T.L_LONG)
	t.eq(JSON.stringify(a), JSON.stringify(b), "同一选择跑两次一样（可重放）")
