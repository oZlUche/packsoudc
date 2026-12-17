## P07-1N 神坛改信前先看取舍 · 规则层：
## 何时换成「查看改信」（开关、改信开放、来源或目标是大地、目标合法、已改过、无信者、同神）；
## 摘要只在隔离副本上改：本局状态、物品编号计数、局内随机流、存档都不动；反复看结果一样；
## 摘要说的和真的改完一致（拿掉、保留、补选次数、原欠普通选择、停掉的临时效果）；
## 先看三次再改 与 直接改 的后续抽牌、扣次、物品、读档一致；核对串随状态变化而变。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const PREFIX := "p07_1n_rule"


## 奉 [param god] 的一局：改信开放，开了大地、蛮神、日神三座；先升两级拿几张牌（含神的牌）
static func _flow(god: StringName, seed_: int = 7) -> GameFlow:
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX)
	if f.faith_defs.is_empty():
		f.faith_defs = FaithDef.load_all()
	f.settings.earth_trial = true
	f.begin(c.chapter, NodeScreens._kit(c), seed_)
	f.pick_spawn(f.run.map.entry_ids[0])
	Support.follow(f.run, god)
	f.run.faith_convert = true
	f.run.faith_temples = [&"earth", &"brute", &"sun"] as Array[StringName]
	var lv := LevelModule.of(f.run)
	var guard := 0
	while lv.picks_done < 3 and guard < 400:
		guard += 1
		if lv.pending() > 0:
			lv.pick(0)
		else:
			lv.gain(5.0, &"test")
	return f


static func run_applies(t: TestCase) -> void:
	t.begin("P07-1N · 何时换成「查看改信」：开关、改信开放、来源或目标是大地、目标合法；其余照旧")
	var f := _flow(&"earth")
	t.check(P07AltarPreview.applies(f, &"brute"), "奉大地 → 蛮神：要先看")
	t.check(P07AltarPreview.applies(f, &"sun"), "奉大地 → 日神：要先看")
	t.check(not P07AltarPreview.applies(f, &"earth"), "同神：不是目标")
	t.check(not P07AltarPreview.applies(f, &"nature"), "没开的神殿：不是目标")
	f.run.faith_switches[P07FaithSwitches.EARTH_TRIAL] = false     # MOD-03：按这一局出发快照（构造：出发时大地试用关着）
	t.check(not P07AltarPreview.applies(f, &"brute"), "开关关：原操作一步完成")
	f.run.faith_switches[P07FaithSwitches.EARTH_TRIAL] = true
	f.run.faith_convert = false
	t.check(not P07AltarPreview.applies(f, &"brute"), "本局没开放改信：不给")
	f.run.faith_convert = true
	f.run.dispose()
	var g := _flow(&"brute")
	t.check(P07AltarPreview.applies(g, &"earth"), "奉蛮神 → 大地：要先看")
	t.check(not P07AltarPreview.applies(g, &"sun"), "蛮神 → 日神（都不是大地）：照旧")
	g.run.faith_converted = true
	t.check(not P07AltarPreview.applies(g, &"earth"), "已改过：不给")
	g.run.faith_converted = false
	Support.follow(g.run, &"")
	t.check(not P07AltarPreview.applies(g, &"earth"), "无信者：不给")
	g.run.dispose()
	Support.cleanup(PREFIX)


static func run_summary_isolated(t: TestCase) -> void:
	t.begin("P07-1N · 摘要只在副本上改：本局、编号、随机流、存档不动；反复看一样；说的和真改完一致")
	var f := _flow(&"earth")
	var run := f.run
	var before := P07EarthConvert.state_of(run)
	var rng := run.rng.to_dict()
	var uid := ItemInstance._next_uid
	var saved_before := FileAccess.file_exists(f.save_path)
	var s1 := P07AltarPreview.summary(run, &"brute")
	t.eq(s1["reason"], "", "看得到")
	t.eq(P07EarthConvert.state_of(run), before, "本局状态不动")
	t.eq(run.rng.to_dict(), rng, "局内随机流不动")
	t.eq(ItemInstance._next_uid, uid, "物品编号计数还回去了")
	t.eq(FileAccess.file_exists(f.save_path), saved_before, "不写存档")
	t.eq(run.selected_faith, &"earth", "还奉大地")
	var s2 := P07AltarPreview.summary(run, &"brute")
	t.eq(s2["info"], s1["info"], "再看一次：一样")
	var info: Dictionary = s1["info"]
	t.check(not (info["lost"] as Dictionary).is_empty(), "要拿掉大地的牌（%s）" % str(info["lost"]))
	# 真改
	var line := AltarModule.of(run).convert_faith(&"brute")
	t.check(line != "", "真改奉蛮神")
	var real := P07EarthConvert.compare(before, P07EarthConvert.state_of(run), run)
	for k in ["old", "new", "lost", "kept", "gained", "repick_qual", "repick_base", "regular", "old_offer", "old_state", "items_kept", "items_gone", "temp_stopped"]:
		t.eq(info[k], real[k], "预览与真改一致：%s" % k)
	t.check(not P07AltarPreview.applies(f, &"sun"), "改过了：不再给")
	t.eq(P07AltarPreview.summary(run, &"sun")["reason"], UiText.t("altar.convert_used"), "改过了：摘要带回神坛自己的话")
	run.dispose()
	Support.cleanup(PREFIX)


## 改信后把补选一路选第一张，返回每一批的牌和最后的状态
static func _redraw(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run)
	var batches: Array = []
	var guard := 0
	while lv.pending() > 0 and guard < 20:
		guard += 1
		batches.append(lv.offer().duplicate())
		lv.pick(0)
	return {"batches": batches, "state": P07EarthConvert.state_of(run), "rng": run.rng.to_dict(), "pending": lv.pending()}


static func run_look_then_convert(t: TestCase) -> void:
	t.begin("P07-1N · 先看三次（含换目标）再改 与 直接改：后续抽牌、扣次、物品、随机、读档都一样")
	var a := _flow(&"earth", 11)
	var b := _flow(&"earth", 11)
	t.eq(P07EarthConvert.state_of(a.run), P07EarthConvert.state_of(b.run), "两局开头一样")
	P07AltarPreview.summary(a.run, &"sun")
	P07AltarPreview.summary(a.run, &"brute")
	P07AltarPreview.summary(a.run, &"brute")
	t.check(AltarModule.of(a.run).convert_faith(&"brute") != "", "看过再改")
	t.check(AltarModule.of(b.run).convert_faith(&"brute") != "", "直接改")
	var ra := _redraw(a.run)
	var rb := _redraw(b.run)
	t.check(not (ra["batches"] as Array).is_empty(), "有补选")
	t.eq(ra["batches"], rb["batches"], "补选每一批一样")
	t.eq(ra["state"], rb["state"], "牌、等级、物品、神坛、钱一样")
	t.eq(ra["rng"], rb["rng"], "随机流一样")
	t.eq(ra["pending"], rb["pending"], "还欠的一样")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(a.run.to_dict())), a.run.chapter, a.run.items, a.run.enemies, a.run.sets)
	t.check(back != null and P07EarthConvert.state_of(back)["taken"] == (ra["state"] as Dictionary)["taken"], "读档：牌一样")
	if back != null:
		back.dispose()
	a.run.dispose()
	b.run.dispose()
	Support.cleanup(PREFIX)


static func run_signature(t: TestCase) -> void:
	t.begin("P07-1N · 核对串：同一刻不变；目标、所在点、经验、物品、改信开放、信仰变了就变")
	var f := _flow(&"earth")
	var run := f.run
	var node := run.current_node().id
	var s := P07AltarPreview.signature(run, node, &"brute")
	t.eq(P07AltarPreview.signature(run, node, &"brute"), s, "同一刻：一样")
	t.check(P07AltarPreview.signature(run, node, &"sun") != s, "换目标：变")
	t.check(P07AltarPreview.signature(run, node + 1, &"brute") != s, "换了神坛：变")
	LevelModule.of(run).gain(1.0, &"test")
	var s_xp := P07AltarPreview.signature(run, node, &"brute")
	t.check(s_xp != s, "经验变了：变")
	var first: ItemInstance = null
	for it in run.board.items():
		if first == null and not run.board.acts_as_bag((it as ItemInstance).def):
			first = it
	t.not_null(first, "背包里有一件不是包的东西")
	if first != null:
		t.not_null(run.board.remove(first.uid), "拿出去")
		t.check(P07AltarPreview.signature(run, node, &"brute") != s_xp, "背包里少了一件：变")
		s_xp = P07AltarPreview.signature(run, node, &"brute")
	run.faith_convert = false
	t.check(P07AltarPreview.signature(run, node, &"brute") != s_xp, "改信开放变了：变")
	run.faith_convert = true
	run.dispose()
	Support.cleanup(PREFIX)
