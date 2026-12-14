## P04-4（A9）：战后事实（[PostBattleFacts]）。只读战斗记录：最多两条，耐力不够错过出手优先，再按点数挑实际防护 / 反击；
## 静态加成不算；正常、跳过、回放簿（存档往返）同一份记录、同一个结果；旧记录缺字段降级不报错。
extends RefCounted

const Call := preload("res://tests/battle/test_p04_call.gd")


#region 构造
static func _ev(name: StringName, side: int, t: float, payload: Dictionary) -> BattleEvent:
	return BattleEvent.make(name, StatMath.from_float(t), side, payload)


static func _result(events: Array) -> BattleResult:
	var r := BattleResult.new()
	for e in events:
		r.log.append(e)
	r.duration = StatMath.from_float(10.0)
	return r


static func _fp(v: float) -> int:
	return StatMath.from_float(v)


static func _def(id: StringName, stats: Dictionary, rules: Array) -> ItemDef:
	var def := Call._def(id, rules)
	def.combat.base_stats = stats
	return def


## 我方一行 defs、对面一行 foes，正式编译 + 正式战斗循环；返回 {ctx, result, uids, foe_uids}
static func _fight(defs: Array, foes: Array, sec: float, stamina: float = 20.0) -> Dictionary:
	var mine: Dictionary = Call._row(defs)
	var theirs: Dictionary = Call._row(foes)
	var inp := CompileInput.new()
	inp.baseline = Call._baseline()
	var a := BattleCompiler.compile(mine["board"], inp)
	var inp2 := CompileInput.new()
	inp2.baseline = Call._baseline()
	var b := BattleCompiler.compile(theirs["board"], inp2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ctx := BattleContext.create(CombatantRuntime.from_spec(a, 0), CombatantRuntime.from_spec(b, 1), rng)
	ctx.overtime = OvertimeRules.or_default(null)
	Call._put(ctx, BattleStats.RES_STAMINA, stamina)
	var result := BattleSim.run_context(ctx, sec)
	return {"ctx": ctx, "result": result, "uids": mine["uids"], "foe_uids": theirs["uids"]}


static func _kinds(facts: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for f in facts:
		out.append(String(f["kind"]))
	return out
#endregion


static func run_pick_from_record(t: TestCase) -> void:
	t.begin("P04-4 A9 · 只读记录：按物品与原因聚合，错过出手优先，再挑点数最大的防护 / 反击，最多两条")
	var rec := [
		_ev(BattleEvent.ITEM_SKIPPED, 0, 1.0, {"uid": 5, "ready_at": 0, "short": "stamina"}),
		_ev(BattleEvent.ITEM_SKIPPED, 0, 2.0, {"uid": 5, "ready_at": 0, "short": "stamina"}),
		_ev(BattleEvent.ITEM_SKIPPED, 0, 2.5, {"uid": 6, "ready_at": 0, "short": "stamina"}),
		_ev(BattleEvent.ITEM_SKIPPED, 0, 3.0, {"uid": 7, "ready_at": 0}),     # 次数 / 充能 / 条件没过：不带 short，不算
		_ev(BattleEvent.ITEM_SKIPPED, 1, 3.0, {"uid": 9, "ready_at": 0, "short": "stamina"}),     # 对面的不算
		_ev(BattleEvent.DAMAGE, 0, 1.5, {"amount": _fp(4), "absorbed": 0, "block": _fp(3), "block_uid": 8, "source_side": 1, "uid": 30}),
		_ev(BattleEvent.DAMAGE, 0, 2.5, {"amount": _fp(4), "absorbed": _fp(2), "block": _fp(3), "block_uid": 8, "source_side": 1, "uid": 30}),
		_ev(BattleEvent.DAMAGE, 1, 2.6, {"amount": _fp(5), "absorbed": 0, "block": 0, "source_side": 0, "uid": 8, "counter": true}),
		_ev(BattleEvent.DAMAGE, 1, 2.7, {"amount": _fp(9), "absorbed": 0, "block": 0, "source_side": 0, "uid": 5}),     # 平常出手，不是反击
	]
	var facts := PostBattleFacts.of(_result(rec))
	t.eq(facts.size(), 2, "最多两条")
	t.eq(_kinds(facts), ["stamina_miss", "block"] as Array[String], "先错过出手，再点数最大的防护（格挡 6 > 反击 5 > 护甲 2）")
	t.eq(int(facts[0]["uid"]), 5, "错过出手：次数最多的那件（uid 5，2 次）")
	t.eq(int(facts[0]["value"]), 2, "2 次")
	t.eq(int(facts[0]["at"]), _fp(1.0), "第一条证据 1.0 秒")
	t.eq(int(facts[1]["uid"]), 8, "格挡算到生效那面盾（uid 8）")
	t.eq(int(facts[1]["value"]), 6, "实际挡下 3 + 3 = 6 点")
	t.eq(int(facts[1]["at"]), _fp(1.5), "第一下格挡 1.5 秒")
	t.eq([int(facts[0]["event"]), int(facts[1]["event"])], [0, 5], "第一条证据在记录里的下标：0、5（战记据它跳到那一行）")
	# 没有错过出手：两条都是防护 / 反击，大的在前
	var no_miss := rec.filter(func(e): return (e as BattleEvent).name != BattleEvent.ITEM_SKIPPED)
	var f2 := PostBattleFacts.of(_result(no_miss))
	t.eq(_kinds(f2), ["block", "counter"] as Array[String], "格挡 6、反击 5")
	t.eq(int(f2[1]["value"]), 5, "反击只算带 counter 的那下（5），平常出手的 9 不算")
	# 只有错过出手：两件都报
	var only_miss := rec.filter(func(e): return (e as BattleEvent).name == BattleEvent.ITEM_SKIPPED)
	var f3 := PostBattleFacts.of(_result(only_miss))
	t.eq(_kinds(f3), ["stamina_miss", "stamina_miss"] as Array[String], "两条都是错过出手")
	t.eq([int(f3[0]["uid"]), int(f3[1]["uid"])], [5, 6], "按次数排：5（2 次）、6（1 次）")
	# 什么证据都没有：不报
	t.eq(PostBattleFacts.of(_result([_ev(BattleEvent.DAMAGE, 1, 1.0, {"amount": _fp(3), "source_side": 0, "uid": 5})])).size(), 0, "只有普通伤害：一条都不报")
	t.eq(PostBattleFacts.of(null).size(), 0, "没有记录：不报")
	# 小于 1 点的不报（定点转整数是 0）
	t.eq(PostBattleFacts.of(_result([_ev(BattleEvent.DAMAGE, 0, 1.0, {"amount": 0, "block": 3000, "block_uid": 8, "source_side": 1})])).size(), 0, "格挡 0.3 点不报")


static func run_old_record(t: TestCase) -> void:
	t.begin("P04-4 A9 · 旧回放缺字段：降级不报错 —— 错过出手、反击无证据就不报，格挡缺来源只报原因不点名")
	var old := [
		_ev(BattleEvent.ITEM_SKIPPED, 0, 1.0, {"uid": 5, "ready_at": 0}),
		_ev(BattleEvent.DAMAGE, 0, 1.5, {"amount": _fp(4), "absorbed": _fp(1), "block": _fp(3), "source_side": 1, "uid": 30}),
		_ev(BattleEvent.DAMAGE, 1, 2.6, {"amount": _fp(5), "source_side": 0, "uid": 8}),
	]
	var facts := PostBattleFacts.of(_result(old))
	t.eq(_kinds(facts), ["block", "armor"] as Array[String], "旧记录只剩格挡、护甲两条（不猜错过出手和反击）")
	t.eq(int(facts[0]["uid"]), 0, "格挡没来源：不点名")
	t.eq(PostBattleFacts.text(facts[0], {8: "反击小盾"}), UiText.t("fact.block_plain") % 3, "文字：只报原因")
	t.eq(PostBattleFacts.text(facts[1]), UiText.t("fact.armor") % 1, "护甲 1 点")
	var names := {5: "制式短剑", "8": "反击小盾"}
	t.eq(PostBattleFacts.text({"kind": "stamina_miss", "uid": 5, "value": 3}, names), "制式短剑耐力不够，错过了 3 次出手", "名字按 uid 查")
	t.eq(PostBattleFacts.text({"kind": "counter", "uid": 8, "value": 7}, names), "反击小盾反击造成 7 点伤害", "存档里的字符串 uid 也查得到")
	t.eq(PostBattleFacts.text({"kind": "counter", "uid": 99, "value": 7}, names), "反击造成 7 点伤害", "名字查不到：只报原因")


static func run_real_battles(t: TestCase) -> void:
	t.begin("P04-4 A9 · 正式战斗：记录里的证据是实际发生的 —— 耐力不够才算错过、格挡记来源盾、反击只认挨打后连带的那下")
	# 耐力不够：一下要 15，耐力 20 不回 → 第 1 秒出手、之后每秒都缺
	var heavy := _def(&"p04_heavy", {}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(2.0)], [Call._stamina(15.0)])])
	var charge := _def(&"p04_charged", {}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(1.0)], [Call._charge(9)])])
	var fx := _fight([heavy, charge], [], 4.05)
	var facts := PostBattleFacts.of(fx["result"])
	t.eq(facts.size(), 1, "只有一条：耐力不够（攒充能没过的不算错过）")
	t.eq(String(facts[0]["kind"]), "stamina_miss", "错过出手")
	t.eq(int(facts[0]["uid"]), int(fx["uids"][0]), "是那把重武器")
	t.eq(int(facts[0]["value"]), 3, "第 2、3、4 秒各错过一次")
	t.eq(int(facts[0]["at"]), _fp(2.0), "第一次错过在 2 秒")
	var lines := BattleNarrator.lines(fx["result"], ["我", "敌"], [{int(fx["uids"][0]): "重剑"}, {}])
	var short_lines := 0
	for l in lines:
		if BattleNarrator.plain(l).ends_with("我的重剑耐力不够，没能出手"):     # 行首是时刻「2.0s  」
			short_lines += 1
			t.eq(int(l["uid"]), int(fx["uids"][0]), "战记那一行挂在这件上（回放簿能按它筛）")
	t.eq(short_lines, 3, "战记里 3 行「耐力不够，没能出手」，和事实的次数一致")
	var linked := lines.filter(func(l): return int(l.get("at", -1)) == int(facts[0]["event"]))
	t.eq(linked.size(), 1, "事实指着的那条事件正好写成一行")
	t.check(not linked.is_empty() and BattleNarrator.plain(linked[0]).ends_with("耐力不够，没能出手"), "就是第一行「耐力不够」")
	# 格挡：盾带 3 点格挡；对面每秒打 5 物理。只放着不挨打 = 没有证据
	var shield := _def(&"p04_shield", {"block": 3.0}, [])
	var idle := _fight([shield], [], 3.05)
	t.eq(PostBattleFacts.of(idle["result"]).size(), 0, "带着格挡但没挨打：不报（静态加成不当实际减伤）")
	var striker := _def(&"p04_striker", {}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(5.0)])])
	var hit := _fight([shield], [striker], 3.05)
	var hf := PostBattleFacts.of(hit["result"])
	t.eq(_kinds(hf), ["block"] as Array[String], "挨了 3 下：一条格挡")
	t.eq(int(hf[0]["uid"]), int(hit["uids"][0]), "来源是这面盾")
	t.eq(int(hf[0]["value"]), 9, "实际挡下 3 × 3 = 9 点")
	# 反击：挨打时连带打回去 4 点；它自己每 2 秒还会平常出手打 1 点（不算反击）
	var taken := OnDamage.new()
	taken.direction = DamageTrigger.Direction.TAKEN
	var riposte := _def(&"p04_riposte", {}, [Call._rule(OnSchedule.new(), 2.0, [Call._hit(1.0)]), Call._rule(taken, 0.0, [Call._hit(4.0)])])
	var rp := _fight([riposte], [striker], 3.05)
	var rf := PostBattleFacts.of(rp["result"])
	t.eq(_kinds(rf), ["counter"] as Array[String], "一条反击")
	t.eq(int(rf[0]["value"]), 12, "挨了 3 下、反击 3 × 4 = 12；平常出手那 1 点不算")
	var plain_hits := 0
	for e in (rp["result"] as BattleResult).log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and not e.get_bool(&"counter"):
			plain_hits += 1
	t.eq(plain_hits, 1, "平常出手的那 1 下没被标成反击")
	print("[p04-facts] 错过：%s；格挡：%s；反击：%s" % [facts, hf, rf])


static func run_same_record(t: TestCase) -> void:
	t.begin("P04-4 A9 · 同一份记录：回放簿读存档往返后结果一样；记不记内部日志一样")
	var shield := _def(&"p04_shield", {"block": 3.0}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(2.0)], [Call._stamina(15.0)])])
	var striker := _def(&"p04_striker", {}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(5.0)])])
	var fx := _fight([shield], [striker], 3.05)
	var live := PostBattleFacts.of(fx["result"])
	var saved := JSON.parse_string(JSON.stringify((fx["result"] as BattleResult).to_dict())) as Dictionary
	var back := BattleResult.from_dict(saved)
	t.eq(PostBattleFacts.of(back), live, "存档 → JSON → 读回：事实逐字段一样（%s）" % [live])
	t.eq(_kinds(live), ["stamina_miss", "block"] as Array[String], "这一场两条：错过出手、格挡")


static func frame_facts_box(t: TestCase, root: Window) -> void:
	t.begin("P04-4 A9 · 战斗画面：跳过到底才出事实、最多两行、点了战记跳到第一条证据；中英文都不空")
	var striker := _def(&"p04_striker", {}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(5.0)])])
	var heavy := _def(&"p04_heavy", {"block": 3.0}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(2.0)], [Call._stamina(15.0)])])
	var fx := _fight([heavy], [striker], 3.05)
	var view := BattleView.new()
	view.bronze = true
	root.add_child(view)
	view.set_item_names(0, {int(fx["uids"][0]): "重盾"})
	view.play(fx["result"], ["我", "敌"])
	var box := view.facts_box()
	t.check(box != null, "铜面板底栏里有事实那块")
	t.check(not box.visible, "还在播：不出")
	view.skip_to_end()
	t.check(box.visible, "跳到底：出了")
	var buttons := box.buttons()
	t.eq(buttons.size(), 2, "两行")
	t.eq(buttons[0].text, "重盾耐力不够，错过了 2 次出手", "第一行点名、次数对")
	t.eq(buttons[1].text, "重盾的【格挡】实际挡下 9 点伤害", "第二行点名、点数对")
	view.set_log_open(false)
	buttons[0].pressed.emit()
	t.check(view.log_open, "点了：战记打开")
	t.eq(view.now(), 2.0, "回放跳到第一次错过（2 秒）")
	view.play(fx["result"], ["我", "敌"])
	t.check(not box.visible, "重播：先收起")
	var was := UiText.lang
	for loc in ["en", "zh"]:
		UiText.lang = loc
		for f in PostBattleFacts.of(fx["result"]):
			var s := PostBattleFacts.text(f, {int(fx["uids"][0]): "Shield"})
			t.check(s != "" and not s.contains("%"), "%s：%s" % [loc, s])
			print("[p04-facts] %s %s" % [loc, s])
	UiText.lang = was
	view.queue_free()


## 新加的记录字段（P04-4）；旧回放没有它们
const NEW_KEYS := ["kind", "root", "parent", "short", "block_uid", "counter"]


static func _strip(d: Variant) -> Variant:
	if d is Dictionary:
		var out := {}
		for k in d:
			if not NEW_KEYS.has(String(k)):
				out[k] = _strip(d[k])
		return out
	if d is Array:
		return (d as Array).map(func(x): return _strip(x))
	return d


static func _plain_lines(view: BattleView) -> Array[String]:
	var out: Array[String] = []
	for l in view.log_lines():
		out.append(BattleNarrator.plain(l))
	return out


## 会耐力不够、会被格挡的一场
static func _mixed() -> Dictionary:
	var striker := _def(&"p04_striker", {}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(5.0)])])
	var heavy := _def(&"p04_heavy", {"block": 3.0}, [Call._rule(OnSchedule.new(), 1.0, [Call._hit(2.0)], [Call._stamina(15.0)])])
	return _fight([heavy], [striker], 3.05)


static func frame_skip_equals_play(t: TestCase, root: Window) -> void:
	t.begin("P04-4 A8 · 跳过和正常播放：同一份记录，战记逐行一样、战报一样、战后事实一样")
	var fx := _mixed()
	var names := {int(fx["uids"][0]): "重盾"}
	var played := BattleView.new()
	played.bronze = true
	root.add_child(played)
	played.set_item_names(0, names)
	played.play(fx["result"], ["我", "敌"])
	played.set_speed(8.0)
	var guard := 0
	while played.is_playing() and guard < 2000:
		played._process(0.05)
		guard += 1
	t.check(not played.is_playing(), "正常播放放完了（%d 帧）" % guard)
	t.check(not played.ended_by_jump, "不是跳过的")
	var skipped := BattleView.new()
	skipped.bronze = true
	root.add_child(skipped)
	skipped.set_item_names(0, names)
	skipped.play(fx["result"], ["我", "敌"])
	skipped.skip_to_end()
	t.check(skipped.ended_by_jump, "这一个是跳过的")
	t.eq(_plain_lines(played), _plain_lines(skipped), "战记逐行一样（%d 行）" % played.log_lines().size())
	t.eq(played.report(), skipped.report(), "战报一样")
	t.eq(played.facts_box().facts(), skipped.facts_box().facts(), "战后事实一样")
	t.eq(played.facts_box().facts(), PostBattleFacts.of(fx["result"]), "就是记录算出来的那份")
	played.queue_free()
	skipped.queue_free()


static func frame_old_replay(t: TestCase, root: Window) -> void:
	t.begin("P04-4 A8 · 旧回放（没有发动类型、父链、short / block_uid / counter）照样读、照样放：战记只少「耐力不够」那几行，事实降级不点名、不报错")
	var fx := _mixed()
	var dict := JSON.parse_string(JSON.stringify((fx["result"] as BattleResult).to_dict())) as Dictionary
	var old_dict := _strip(dict) as Dictionary
	var leftover := JSON.stringify(old_dict)
	for k in NEW_KEYS:
		t.check(not leftover.contains("\"%s\"" % k), "旧格式里没有 %s" % k)
	var dir := "user://test_p04_old_replay"
	RunReplays.keep_only(dir, "")
	var run_dir := RunReplays.dir_of(dir, "old_run")
	var path := RunReplays.append(run_dir, BattleResult.from_dict(old_dict), {"step": 1, "won": true}, null, null, null)
	t.check(path != "", "写成回放文件")
	var doc := RunReplays.read(path)
	t.check(not doc.is_empty(), "读得回来")
	var old := BattleResult.from_dict(doc.get("result", {}))
	t.eq(old.log.size(), (fx["result"] as BattleResult).log.size(), "事件一条不少")
	var names := [{int(fx["uids"][0]): "重盾"}, {}]
	var new_lines := BattleNarrator.lines(fx["result"], ["我", "敌"], names).map(func(l): return BattleNarrator.plain(l))
	var old_lines := BattleNarrator.lines(old, ["我", "敌"], names).map(func(l): return BattleNarrator.plain(l))
	var without_short := new_lines.filter(func(s: String) -> bool: return not s.ends_with("耐力不够，没能出手"))
	t.eq(old_lines, without_short, "旧回放的战记 = 新的去掉「耐力不够」那几行（%d → %d 行）" % [new_lines.size(), old_lines.size()])
	var facts := PostBattleFacts.of(old)
	t.eq(_kinds(facts), ["block"] as Array[String], "旧回放只报格挡（没有 short 就不猜错过出手）")
	t.eq(int(facts[0]["uid"]), 0, "格挡没来源：不点名")
	var view := BattleView.new()
	view.bronze = true
	root.add_child(view)
	view.set_item_names(0, names[0])
	view.play(old, ["我", "敌"])
	view.skip_to_end()
	t.eq(view.facts_box().buttons().size(), 1, "回放画面出一行")
	t.eq(view.facts_box().buttons()[0].text, UiText.t("fact.block_plain") % 9, "只报原因：%s" % view.facts_box().buttons()[0].text)
	view.queue_free()
	RunReplays.keep_only(dir, "")
