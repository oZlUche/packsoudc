## QA-Skill-Log（#1618 定 B + C）：技巧之神六个机制事件在战记里 —— 连击叠层、清零静默；残心、大巧若拙、寻隙、化刚为巧各一句；
## 通用信仰机制分支缺字、空字、参数对不上就跳过这一行，不出键名、不报格式错、不断后文；其他信仰原样
extends RefCounted

const Skill := preload("res://tests/battle/test_faith_skill.gd")
const NAMES := ["安德烈乌斯", "坑蝰"]
const NAMES_EN := ["Andreus", "Pit Viper"]


static func _ev(n: StringName, t: float, side: int, p: Dictionary = {}) -> BattleEvent:
	return BattleEvent.make(n, StatMath.from_float(t), side, p)


static func _mech(t: float, side: int, key: String, extra: Dictionary = {}) -> BattleEvent:
	var p := {"effect": SkillMomentum.MECHANIC, "key": key}
	p.merge(extra, true)
	return _ev(BattleEvent.EFFECT_RESOLVED, t, side, p)


static func _result(evs: Array) -> BattleResult:
	var r := BattleResult.new()
	r.winner = -1
	r.duration = StatMath.from_float(10.0)
	var all: Array[BattleEvent] = [_ev(BattleEvent.BATTLE_START, 0.0, -1)]
	for e in evs:
		all.append(e)
	all.append(_ev(BattleEvent.BATTLE_END, 10.0, -1, {"winner": -1}))
	r.log = all
	return r


## 去掉末行战报后的人话行
static func _plain(r: BattleResult, names: Array = NAMES) -> Array[String]:
	var out: Array[String] = []
	for l in BattleNarrator.lines(r, names):
		if String(l.get("kind", "")) == "report":
			continue
		out.append(BattleNarrator.plain(l))
	return out


static func _six() -> BattleResult:
	return _result([
		_mech(1.0, 0, "skill_momentum", {"count": 1}),
		_mech(1.1, 0, "skill_reset", {"count": 5}),
		_mech(1.2, 0, "skill_refire", {"count": 1}),
		_mech(1.3, 0, "skill_zanshin", {"count": 1}),
		_mech(1.3, 0, "skill_zanshin", {"count": 1}),     # 残心抽中两件：每件一行，不把 count 当总件数
		_mech(1.4, 1, "skill_gap", {"count": 1}),     # 对手奉技巧：写对手的名字
		_mech(1.5, 0, "skill_soft", {"count": 1}),
	])


static func run_six_keys(t: TestCase) -> void:
	t.begin("QA-Skill-Log：六个技巧事件 —— 叠层、清零不出行；四句中英各插一个角色名")
	UiText.lang = "zh"
	var p := _plain(_six())
	t.eq(p, [
		"1.2s  安德烈乌斯触发了【大巧若拙】，断连的武器追加出手。",
		"1.3s  安德烈乌斯触发了【残心】，一件随机武器追加出手。",
		"1.3s  安德烈乌斯触发了【残心】，一件随机武器追加出手。",
		"1.4s  坑蝰触发了【寻隙】，本次攻击无视护甲。",
		"1.5s  安德烈乌斯触发了【化刚为巧】，暴击追加伤害。",
	] as Array[String], "中文五行（叠层、清零静默）：\n%s" % "\n".join(p))
	UiText.lang = "en"
	var e := _plain(_six(), NAMES_EN)
	t.eq(e, [
		"1.2s  Andreus triggers Artless Art. The weapon that broke the combo attacks again.",
		"1.3s  Andreus triggers Zanshin. A random weapon attacks again.",
		"1.3s  Andreus triggers Zanshin. A random weapon attacks again.",
		"1.4s  Pit Viper triggers Find the Gap. This attack ignores armor.",
		"1.5s  Andreus triggers Force into Finesse. The critical hit deals extra damage.",
	] as Array[String], "英文五行：\n%s" % "\n".join(e))
	UiText.lang = "zh"


static func run_fallback(t: TestCase) -> void:
	t.begin("QA-Skill-Log：缺字、参数对不上 → 跳过这一行，前后合法行照写；不出键名、不出空行")
	UiText.lang = "zh"
	BattleNarrator.missing_mechanics.clear()
	var r := _result([
		_mech(1.0, 0, "brute_strike", {"count": 3}),
		_mech(2.0, 0, "qa_no_such_key", {"count": 1}),     # 没有战记字
		_mech(3.0, 0, "hunt_mark"),     # 字里要两个参数，事件没带 arg
		_mech(4.0, 0, "nature_reap"),
	])
	var p := _plain(r)
	t.eq(p, [
		"1.0s  安德烈乌斯用 3 层怒气反击",
		"4.0s  安德烈乌斯收割了对手",
	] as Array[String], "未知键、参数不匹配都不出行，后文不截断：\n%s" % "\n".join(p))
	var joined := "\n".join(p)
	t.check(not joined.contains("log.") and not joined.contains("qa_no_such_key"), "没有裸键")
	t.check(BattleNarrator.missing_mechanics.has("qa_no_such_key") and BattleNarrator.missing_mechanics.has("hunt_mark"),
		"开发检查记下了缺字 / 参数不对的键：%s" % str(BattleNarrator.missing_mechanics.keys()))
	t.check(not BattleNarrator.missing_mechanics.has("skill_momentum") and not BattleNarrator.missing_mechanics.has("skill_reset"),
		"明确静默的不算缺字")
	t.eq(BattleNarrator.mechanic_line("skill_momentum", ["甲"]), "", "静默键直接跳过")
	BattleNarrator.missing_mechanics.clear()


static func run_format_slots(t: TestCase) -> void:
	t.begin("QA-Skill-Log：数占位 —— %s / %d / %% / 宽度精度；单个 % 后面不是占位算写坏")
	t.eq(BattleNarrator.format_slots("%s触发了"), 1, "一个人名")
	t.eq(BattleNarrator.format_slots("%s用 %d 层怒气"), 2, "人名 + 数")
	t.eq(BattleNarrator.format_slots("加 30%% 伤害，%s"), 1, "%% 不占参数")
	t.eq(BattleNarrator.format_slots("%5.1f 秒"), 1, "宽度精度")
	t.eq(BattleNarrator.format_slots("log.skill_momentum"), 0, "裸键没有占位")
	t.eq(BattleNarrator.format_slots("30% 的伤害"), -1, "单个 % 后接汉字：写坏")
	t.eq(BattleNarrator.mechanic_line("hunt_mark", ["甲"]), "", "少一个参数：跳过")
	t.eq(BattleNarrator.mechanic_line("nature_reap", ["甲", 3]), "", "多一个参数：跳过")


static func run_old_and_other_faiths(t: TestCase) -> void:
	t.begin("QA-Skill-Log：旧连携键仍可读；其他信仰的人名、计数、参数格式原样")
	UiText.lang = "zh"
	var r := _result([
		_mech(1.0, 0, "skill_combo"),     # 旧战记里的连携
		_mech(2.0, 1, "hunt_mark", {"arg": "hunt.mark_armor"}),
		_mech(3.0, 0, "brute_blood_for_blood", {"count": 1}),     # count 只是记次数，字里没有数
		_mech(4.0, 0, "nature_release", {"count": 7}),
		_mech(5.0, 0, "earth_ground", {"count": 2}),
	])
	var p := _plain(r)
	t.eq(p.size(), 5, "五行：\n%s" % "\n".join(p))
	if p.size() < 5:
		return
	t.eq(p[0], "1.0s  安德烈乌斯打出了连携", "旧 log.skill_combo 照读")
	t.eq(p[1], "2.0s  坑蝰盯上了对手的%s" % UiText.t("hunt.mark_armor"), "参数分支")
	t.eq(p[2], "3.0s  安德烈乌斯以血还血，一把武器立即出手", "count 不填进没有数的字")
	t.eq(p[3], "4.0s  安德烈乌斯放出生息，恢复 7 生命", "计数分支")
	t.eq(p[4], "5.0s  安德烈乌斯有 2 件【大地】", "计数分支")


## 源码里发出的每个信仰机制键：要么有能填上的战记字，要么列在静默名单里（新缺字会在这里点名）
static func run_dev_check(t: TestCase) -> void:
	t.begin("QA-Skill-Log：开发检查 —— 所有发出的信仰机制键都有战记字或明确静默")
	var keys := {}
	var rx := RegEx.create_from_string("\"effect\": (?:SkillMomentum\\.)?MECHANIC, \"key\": \"([a-z0-9_]+)\"")
	for path in _gd_files("res://core"):
		var src := FileAccess.get_file_as_string(path)
		for m in rx.search_all(src):
			keys[m.get_string(1)] = path
	# 键是拼出来的：自然 _mark、狩猎档位、大地三件、蛮神竭力
	for k in ["nature_wither", "nature_heal", "hunt_stage1", "hunt_stage2", "earth_ram", "earth_heavy", "earth_jade", BruteRage.EXERT_KEY]:
		keys[k] = "dynamic"
	t.check(keys.size() >= 30, "扫到 %d 个键" % keys.size())
	for k in ["skill_momentum", "skill_reset", "skill_refire", "skill_zanshin", "skill_gap", "skill_soft"]:
		t.check(keys.has(k), "扫到 %s" % k)
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var bad: Array[String] = []
		for k in keys:
			if BattleNarrator.SILENT_MECHANICS.has(k):
				continue
			var body := UiText.pick(UiText.TEXT.get("log." + String(k), null), "")
			if body.strip_edges() == "" or BattleNarrator.format_slots(body) < 1:
				bad.append("%s（%s）" % [k, keys[k]])
		t.check(bad.is_empty(), "[%s] 非静默却没有可用战记字：%s" % [lang, ", ".join(bad)])
	UiText.lang = "zh"


static func _gd_files(dir: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for sub in d.get_directories():
		out.append_array(_gd_files(dir.path_join(sub)))
	return out


## 真打一场：残心、大巧若拙（升级）、寻隙、化刚为巧都开着，中英战记无裸键无空行；每次事件各一行；叠层清零不出行；战斗日志不受叙述影响
static func run_real_battle(t: TestCase) -> void:
	t.begin("QA-Skill-Log：真实对局 —— 每次机制事件一行、静默两种不出、无裸键空行，日志不变")
	var tune := {"zanshin": 2, "clumsy_pct": 50.0, "clumsy_refire": true, "gap_every": 3, "gap_pct": 20.0, "soft_pct": 50.0}
	var r := BattleSim.run(Skill._me(tune, 40.0, true, 0.5), Skill._hitter(5.0), Skill._rng(3), 20.0)
	var counts := {}
	for k in ["skill_momentum", "skill_reset", "skill_refire", "skill_zanshin", "skill_gap", "skill_soft"]:
		counts[k] = Skill._mech(r, k)
		t.check(int(counts[k]) > 0, "%s 发生了 %d 次" % [k, int(counts[k])])
	var before := r.log.size()
	var want := {"zh": ["触发了【大巧若拙】", "触发了【残心】", "触发了【寻隙】", "触发了【化刚为巧】"],
		"en": ["triggers Artless Art.", "triggers Zanshin.", "triggers Find the Gap.", "triggers Force into Finesse."]}     # 只数机制行（同名出处的伤害行另算）
	for lang in ["zh", "en"]:
		UiText.lang = lang
		BattleNarrator.missing_mechanics.clear()
		var ls := BattleNarrator.lines(r, NAMES if lang == "zh" else NAMES_EN)
		var seen := [0, 0, 0, 0]
		var raw := 0
		var blank := 0
		for l in ls:
			var s := BattleNarrator.plain(l)
			if s.contains("log.") or s.contains("skill_"):
				raw += 1
			if String(l["text"]).strip_edges() == "":
				blank += 1
			for j in 4:
				if s.contains(String(want[lang][j])):
					seen[j] += 1
		t.eq(raw, 0, "[%s] 没有裸键" % lang)
		t.eq(blank, 0, "[%s] 没有空行" % lang)
		t.eq(seen, [int(counts["skill_refire"]), int(counts["skill_zanshin"]), int(counts["skill_gap"]), int(counts["skill_soft"])],
			"[%s] 大巧若拙 / 残心 / 寻隙 / 化刚为巧 每次一行" % lang)
		t.check(BattleNarrator.missing_mechanics.is_empty(), "[%s] 没有缺字的机制键：%s" % [lang, str(BattleNarrator.missing_mechanics.keys())])
	UiText.lang = "zh"
	t.eq(r.log.size(), before, "叙述不改战斗日志")
	var again := BattleSim.run(Skill._me(tune, 40.0, true, 0.5), Skill._hitter(5.0), Skill._rng(3), 20.0)
	t.eq(again.log.size(), r.log.size(), "同种子同事件序列")
	t.eq(again.winner, r.winner, "同种子同结果")
