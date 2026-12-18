## MOD-338 猎手普通逃跑的显示概率与实际冷却（[Mod338Flee] [Mod338Config] [Mod338Run]）：free_mode 实局、只开猎手的探针难度、
## 定义副本改数（通用样例，不接「脱身」、不开求饶）。禁止逃跑、加成变动前后重复遭遇、概率封顶、同定义不同 UID、失败后体力不足、
## 成功后冷却归零再遭遇；选择前后的随机计数、体力、冷却归属与后续战斗，存读不重复掷骰。
extends RefCounted

const H := preload("res://tests/run/test_hunters.gd")


## 一局：只开猎手（[param count] 只同一定义），定义副本按 [param tweak] 改；[param bonus] = 难度上挂的 FleeBonus（可后改 amount）
static func _run(c: TestSupport.Content, tweak: Dictionary, count := 1, bonus: FleeBonus = null) -> Dictionary:
	var base := H._first_def(c)
	var defs := H._copy_defs(c.hunter_defs)
	var def: HunterDef = defs[base.id]
	for k in tweak:
		def.set(k, tweak[k])
	var diff := H._difficulty([base.id] as Array[StringName], count)
	if bonus != null:
		diff.effects.append(bonus)
	var s := H._start(c, defs, diff)
	if s == null:
		return {}
	s.events.offer_ransom = false     # 只核普通逃跑：不求饶
	H._step_once(s)
	return {"run": s, "def": def, "defs": defs, "diff": diff}


## 让第 [param k] 只猎手贴到玩家脚下、挂上遭遇
static func _meet(s: RunState, k := 0) -> Hunter:
	s.events.pending = {}
	s.close_sessions()
	var h: Hunter = s.hunters.alive()[k]
	h.node_id = s.travel.current_id
	s.poke_hunters()
	return h


static func run_config(t: TestCase) -> void:
	t.begin("MOD-338 开关：缺省开；false 停明细；非布尔只停这一项；未知键原样留；存读来回")
	t.eq(Mod338Config.from({}).why(), "", "缺省开")
	t.eq(Mod338Config.from({"hunter.flee_detail": false}).why(), "off", "关")
	t.eq(Mod338Config.from({"hunter.flee_detail": 0.5}).why(), "invalid", "小数 = invalid")
	var c := Mod338Config.from({"hunter.flee_detail": false, "k": 1})
	t.eq(c.unknown, {"k": 1}, "未知键留着")
	t.eq(Mod338Run.restore(JSON.parse_string(JSON.stringify(Mod338Run.save(c)))).why(), "off", "存读后仍关")
	t.check(Mod338Run.HOST_POINTS.size() >= 5, "宿主接点列了")


static func run_no_flee_and_cap(t: TestCase) -> void:
	t.begin("MOD-338 禁止逃跑（成功率 0）只有迎战；成功率 0.9 + 加成 0.5 封顶 100%，显示与实际都是 100% 必逃")
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var a := _run(c, {"flee_chance": 0.0})
	t.check(not a.is_empty(), "开局")
	if a.is_empty():
		return
	_meet(a["run"])
	var la := Mod338Flee.look(a["run"])
	t.check(not la["can_flee"] and int(la["flee_at"]) == -1 and int(la["options"]) == 1, "禁止逃跑：只有迎战一项")
	t.eq(Mod338Flee.choose_flee(a["run"])["why"], "no_flee", "没得逃")
	var bonus := FleeBonus.new()
	bonus.amount = 0.5
	var b := _run(c, {"flee_chance": 0.9}, 1, bonus)
	_meet(b["run"])
	var lb := Mod338Flee.look(b["run"])
	t.eq(float(lb["chance"]), 1.0, "封顶 1.0")
	t.eq(lb["shown"], Mod338Flee.label_for(1.0), "显示 %s" % lb["shown"])
	t.check(not lb["stale"], "显示 = 现算")
	var r := Mod338Flee.choose_flee(b["run"])
	t.check(r["escaped"] and r["predicted_ok"], "必逃")


static func run_success_and_cooldown(t: TestCase) -> void:
	t.begin("MOD-338 成功：hunters 流抽一把（计数 +1）、下一把随机数预判一致、只这只歇定义的步数、体力不动；同定义另一只（不同 UID）冷却不变；冷却归零再遭遇")
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var a := _run(c, {"flee_chance": 1.0, "flee_cooldown": 3}, 2)
	if a.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = a["run"]
	t.eq(s.hunters.alive().size(), 2, "两只同定义的猎手")
	var h := _meet(s, 0)
	var other: Hunter = s.hunters.alive()[1]
	t.ne(h.uid, other.uid, "不同 UID")
	var lk := Mod338Flee.look(s)
	t.eq(int(lk["uid"]), h.uid, "遭遇记着这一只")
	var r := Mod338Flee.choose_flee(s)
	t.check(r["ok"] and r["escaped"] and r["predicted_ok"], "逃掉，预判一致")
	t.eq(int(r["draws"]), 1, "hunters 流抽了一把")
	t.eq(int(r["cooldown"]), 3, "这只歇 3 步")
	t.check(r["others_same"], "另一只冷却不变")
	t.eq(int(r["spent"]), 0, "体力不动")
	t.eq(r["fights"], [], "没打")
	var rows := Mod338Flee.cooldown_walk(s, h.uid, 8)
	var cds: Array = []
	for x in rows:
		cds.append(int(x["cooldown"]))
	t.check(not rows.is_empty() and bool(rows.back()["engaged"]), "冷却走完又遭遇 %s" % str(rows))
	t.eq(int(rows.back()["cooldown"]), 0, "再遭遇时冷却 0")
	t.check(cds.size() >= 3, "歇的步数够 3 步 %s" % str(cds))
	var again := Mod338Flee.look(s)
	t.eq(again["event"], lk["event"], "同一份合成的遭遇屏复用")


static func run_bonus_change(t: TestCase) -> void:
	t.begin("MOD-338 加成变动前后重复遭遇：遭遇屏按定义 id 合成一次复用，显示停在第一次的百分比；选的时候按现在的加成算")
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var bonus := FleeBonus.new()
	bonus.amount = 0.0
	var a := _run(c, {"flee_chance": 0.5, "flee_cooldown": 1}, 1, bonus)
	if a.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = a["run"]
	var h := _meet(s)
	var first := Mod338Flee.look(s)
	t.eq(first["shown"], Mod338Flee.label_for(0.5), "第一次显示 50%")
	t.check(not first["stale"], "第一次显示 = 现算")
	bonus.amount = 0.3
	var mid := Mod338Flee.look(s)
	t.eq(float(mid["chance"]), 0.8, "加成变了：现算 0.8")
	t.check(mid["stale"], "同一屏没重画：显示 %s、现算 %s" % [mid["shown"], mid["fresh"]])
	s.events.pending = {}
	_meet(s)
	var re := Mod338Flee.look(s)
	t.eq(re["event"], first["event"], "再遭遇复用同一份")
	t.eq(re["shown"], Mod338Flee.label_for(0.5), "再遭遇仍显示 50%")
	t.check(re["stale"], "显示与实际不一致（50% vs 80%）")
	var r := Mod338Flee.choose_flee(s)
	t.check(r["predicted_ok"], "实际按 0.8 掷：预判（按现算）一致，掷到 %.3f" % float(re["roll"]))
	t.check(h != null, "同一只")


static func run_fail(t: TestCase) -> void:
	t.begin("MOD-338 失败：扣定义的体力后接着开打一场；体力不够扣到 0：先报 hunter 战败，choose 再判 vitality_depleted，不再开打")
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var a := _run(c, {"flee_chance": 0.000001, "flee_fail_vitality": 1})
	if a.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = a["run"]
	s.player_baseline = CombatantBaseline.with_hp(10000.0)
	_meet(s)
	var lk := Mod338Flee.look(s)
	t.check(not lk["will_escape"], "预判逃不掉")
	var r := Mod338Flee.choose_flee(s)
	t.check(not r["escaped"] and r["predicted_ok"], "没逃掉，预判一致")
	t.eq(int(r["spent"]) >= 1, true, "至少扣 1（逃跑失败 1，输了另扣）：%d" % int(r["spent"]))
	t.eq((r["fights"] as Array).size(), 1, "接着打了一场")
	t.check(int(r["draws"]) >= 1, "hunters 流至少抽 1 把（战斗另抽）：%d" % int(r["draws"]))
	var b := _run(c, {"flee_chance": 0.000001, "flee_fail_vitality": 3})
	var s2: RunState = b["run"]
	s2.vitality.spend(s2.vitality.current - 1)
	_meet(s2)
	var r2 := Mod338Flee.choose_flee(s2)
	t.eq(int(r2["vit_after"]), 0, "体力 1 扣 3：扣到 0")
	t.eq(int(r2["spent"]), 1, "实际只扣掉 1")
	t.eq(r2["defeats"], ["hunter", "vitality_depleted"], "战败信号两次：hunter（spend_vitality）再 vitality_depleted（choose）")
	t.eq(r2["fights"], [], "不再开打")
	t.eq(String(s2.end_reason), "hunter", "局的结局原因停在第一次 hunter")


static func run_save_load(t: TestCase) -> void:
	t.begin("MOD-338 存读：遭遇挂着时存、读回再选，与不存直接选结果、随机计数、体力、冷却一样；逃掉后存读不再掷、冷却原样")
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var a := _run(c, {"flee_chance": 0.5, "flee_cooldown": 2})
	if a.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = a["run"]
	_meet(s)
	var d := s.to_dict()
	var r1 := Mod338Flee.choose_flee(s)
	var s2 := RunState.from_dict(JSON.parse_string(JSON.stringify(d)), c.chapter, c.items, c.enemies, c.sets)
	s2.difficulty = a["diff"]
	s2.hunter_defs = a["defs"]
	s2.install_modules()
	s2.events.offer_ransom = false
	s2.player_baseline = s.player_baseline
	var l2 := Mod338Flee.look(s2)
	t.eq(int(l2["index"]), int(r1["before"]["index"]), "读回计数同存档时")
	t.eq(float(l2["roll"]), float(r1["before"]["roll"]), "下一把一样")
	var r2 := Mod338Flee.choose_flee(s2)
	t.eq([r2["escaped"], r2["index_after"], r2["vit_after"]], [r1["escaped"], r1["index_after"], r1["vit_after"]], "读回再选：结果、计数、体力一样")
	if r1["escaped"]:
		var d2 := s.to_dict()
		var s3 := RunState.from_dict(JSON.parse_string(JSON.stringify(d2)), c.chapter, c.items, c.enemies, c.sets)
		s3.difficulty = a["diff"]
		s3.hunter_defs = a["defs"]
		s3.install_modules()
		t.eq(s3.rng.index_of(HunterSystem.STREAM), int(r1["index_after"]), "逃掉后存读：计数不变（不再掷）")
		t.eq((s3.hunters.alive()[0] as Hunter).cooldown, int(r1["cooldown"]), "冷却原样")
		t.check(s3.events.pending.is_empty(), "没有挂着的遭遇")
	else:
		t.skip("这一局没逃掉，逃掉后存读的那半在 run_success_and_cooldown 的种子里看")
