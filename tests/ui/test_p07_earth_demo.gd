## P07-1C · 双盾试摆与发现演示：免费试摆（借用两面盾，原规则 / 试用切换，受益盾描边，本体与额外格挡分开）、
## 模拟远征（演练档：模拟战斗结算 → 1B，选牌、接受、跳过、战败重开、下一趟偏好），两份沙盒互相隔离、关窗销毁。
## 期望按布局手写；格挡数另用正式编译核对。进出前后比对真实编号、全局随机流、存档与下一次正式抽牌。
extends RefCounted

const D := preload("res://core/run/faith/p07_earth_demo.gd")
const W := preload("res://ui/game/p07_earth_demo_window.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")
const T0 := preload("res://tests/ui/test_p07_earth_trial_ui.gd")

const PILLAR_SPOT := Vector2i(1, 2)     # A 在这里是支柱、下边贴着 B（B 在 (0,4)）


static func _items() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _extra(t, uid: int, on: bool) -> int:
	return int((D.blocks(t.board, D.guard_uid(t), on).get(uid, {"extra": -99}) as Dictionary)["extra"])


## 正式编译里这面盾的格挡（不经演示）
static func _compiled_block(board: GridInventory, uid: int, faith: StringName) -> int:
	var inp := CompileInput.new()
	inp.faith = FaithTags.tag_of(faith)
	var it := BattleCompiler.compile(board, inp).item_of(uid)
	return roundi(StatMath.to_float(it.stats.total_of(BattleStats.BLOCK))) if it != null else -999


static func run_free_route(t: TestCase) -> void:
	t.begin("P07-1C · 免费试摆：借来两面盾（A 带大地守护），起手都在大地不传；A 移到 B 旁成支柱：原规则 A+1 B+1，试用 A+0 B+2；移开、停到暂存、穹顶都不传；撤销、重置；全程不碰演练档")
	var uid0 := ItemInstance._next_uid
	var d := P07EarthDemo.new(_items(), "t1")
	var f = d.free
	var a := D.guard_uid(f)
	var b := D.other_uid(f)
	t.eq([a, b, ItemInstance._next_uid], [D.UID_BASE, D.UID_BASE + 1, uid0], "借用编号从 UID_BASE 起，真实计数拨回")
	t.check(TempLayers.held(f.item(a)) and not TempLayers.held(f.item(b)), "只有 A 挂着大地守护")
	var save0 := JSON.stringify(d.save)
	var log0 := d.events.size()
	var start := d.free_blocks()
	t.eq([start[a], start[b]], [{"body": 7, "extra": 2, "total": 9}, {"body": 7, "extra": 0, "total": 7}], "起手：A 大地 +2，B 没有守护")
	t.eq(String(d.free_share()["reason"]), P07EarthShare.REASON_GROUND, "起手 A 在大地：不传")
	t.check(f.move(a, PILLAR_SPOT, 0), "A 移到 (1,2)")
	t.eq(EarthHeaven.roles(f.board, true), {a: EarthHeaven.PILLAR, b: EarthHeaven.GROUND}, "A 支柱、B 大地")
	var rule := d.free_blocks()
	t.eq([rule[a]["extra"], rule[b]["extra"], rule[a]["total"], rule[b]["total"]], [1, 1, 8, 8], "原规则：A +1，B +1")
	t.eq([rule[a]["total"], rule[b]["total"]], [_compiled_block(f.board, a, &"earth"), _compiled_block(f.board, b, &"earth")], "原规则合计 = 正式编译（奉大地）")
	t.eq([rule[a]["body"], rule[b]["body"]], [_compiled_block(f.board, a, &""), _compiled_block(f.board, b, &"")], "本体 = 正式编译（不奉神）")
	var s := d.free_share()
	t.eq([s["reason"], s["target_uid"]], [P07EarthShare.REASON_DISABLED, b], "原规则下目标是 B（试用关着）")
	d.set_shared(true)
	var tri := d.free_blocks()
	t.eq([tri[a]["extra"], tri[b]["extra"]], [0, 2], "试用：A +0，B +2（一面少 1、一面多 1）")
	t.eq(tri[a]["total"] + tri[b]["total"], rule[a]["total"] + rule[b]["total"], "总数不变")
	t.eq(String(d.free_share()["reason"]), P07EarthShare.REASON_SHARED, "试用开着：shared")
	# B 移开：A 仍是支柱但没有邻盾
	t.check(f.move(b, Vector2i(4, 4), 0), "B 移到 (4,4)")
	t.eq([String(d.free_share()["reason"]), _extra(f, a, true), _extra(f, b, true)], [P07EarthShare.REASON_NO_NEIGHBOUR, 1, 0], "移开：没有邻盾，A 只给自己 +1")
	t.check(f.undo(), "撤销")
	t.eq([f.board.get_item(b).origin, _extra(f, b, true)], [Vector2i(0, 4), 2], "撤销后 B 回来，又拿 +2")
	# B 停到暂存（出了棋盘）
	t.check(f.move(b, Vector2i.ZERO, 0, [] as Array[int], true), "B 拖进暂存")
	t.eq([String(d.free_share()["reason"]), f.bench()], [P07EarthShare.REASON_NO_NEIGHBOUR, [b]], "B 在暂存：不参战，A 没有邻盾")
	f.undo()
	# A 停到暂存：没有来源
	t.check(f.move(a, Vector2i.ZERO, 0, [] as Array[int], true), "A 拖进暂存")
	t.eq(String(d.free_share()["reason"]), P07EarthShare.REASON_UNKNOWN_SOURCE, "A 不在棋盘：没有可分的")
	f.undo()
	t.check(f.move(a, Vector2i(2, 2), 0), "A 移到 (2,2)")
	t.eq([String(d.free_share()["reason"]), _extra(f, a, true), _extra(f, b, true)], [P07EarthShare.REASON_DOME, 0, 0], "穹顶：大地守护不起作用")
	D.reset_trial(f)
	t.check(D.at_start(f) and f._history.is_empty(), "重置：回到起手、撤销清空")
	t.eq([JSON.stringify(d.save) == save0, d.events.size()], [true, log0], "免费试摆怎么摆都不碰演练档、不发事件")
	# 1B 对借用 / 演示 / 预览的拒绝原样（演示不改 1B）
	var demo_ev := {"save_key": d.save["save_key"], "run_key": d.save["run_key"], "event_key": "probe:1", "source": "demo", "kind": "transfer",
		"mode": "trial", "faith": "earth", "settled": true, "to_other": true, "borrowed": true, "gain": 1}
	t.eq(String(P07EarthDiscovery.advance(d.save, demo_ev)["reason"]), P07EarthDiscovery.REASON_NOT_BATTLE, "1B 照旧拒绝演示来源")
	demo_ev["source"] = "preview"
	t.eq(String(P07EarthDiscovery.advance(d.save, demo_ev)["reason"]), P07EarthDiscovery.REASON_NOT_BATTLE, "1B 照旧拒绝预览来源")
	demo_ev["source"] = "battle"
	t.eq(String(P07EarthDiscovery.advance(d.save, demo_ev)["reason"]), P07EarthDiscovery.REASON_BORROWED, "1B 照旧拒绝借用品")
	t.eq(ItemInstance._next_uid, uid0, "真实编号计数没动")


static func run_practice_route(t: TestCase) -> void:
	t.begin("P07-1C · 模拟远征：演练档按当前布局经 1A 算传递，点结算才发给 1B；只给自己不算；普通传递记可出现；选牌出现、跳过、再出现、接受；接受后没增益仍未发现；试用传递才发现；战败保留发现；偏好只影响下一趟；发现后不再出现")
	var d := P07EarthDemo.new(_items(), "t2")
	var p = d.practice
	var a := D.guard_uid(p)
	var b := D.other_uid(p)
	t.eq([a, b], [D.PRACTICE_BASE, D.PRACTICE_BASE + 1], "演练档自己的两面盾")
	t.eq([d.save["save_key"], d.save["run_key"], d.run_no, d.events.size(), d.events[0]["reason"]], ["practice:t2", "sim:run:1", 1, 1, P07EarthDiscovery.REASON_RUN_STARTED], "开出演练档、第 1 趟")
	var bp := d.battle_preview()
	t.eq([bp["mode"], bp["to_other"], bp["gain"]], ["normal", false, 0], "起手：预览只给自己")
	t.eq(d.events.size(), 1, "预览不发事件")
	t.eq(String(d.settle()["reason"]), P07EarthDiscovery.REASON_SELF_ONLY, "结算：只给自己，不算")
	t.check(not d.save["offerable"] and not d.discovered(), "还没可出现、没发现")
	var w0 := d.next_pick()
	t.eq([w0["reason"], d.offer_open()], [P07EarthDiscovery.REASON_NO_OFFER, false], "没有邻盾受益过：选牌不出现")
	t.eq(String(d.accept()["reason"]), P07EarthDiscovery.REASON_STALE_WINDOW, "没出现就接受：过期，什么都不变")
	t.check(p.move(a, PILLAR_SPOT, 0), "演练档 A 移到 B 旁")
	bp = d.battle_preview()
	t.eq([bp["mode"], bp["to_other"], bp["gain"]], ["normal", true, 1], "预览：普通传递，B 实得 +1")
	var ev := d.settle()
	var sent: Dictionary = ev["event"]
	t.eq([sent["source"], sent["mode"], sent["settled"], sent["to_other"], sent["borrowed"], sent["gain"], sent["faith"]], ["battle", "normal", true, true, false, 1, "earth"], "发出的是演练档自己的战斗结算")
	t.eq([ev["reason"], d.save["offerable"], d.discovered()], [P07EarthDiscovery.REASON_OFFERABLE, true, false], "普通传递：记下可出现，仍未发现")
	t.eq(String(d.settle()["reason"]), P07EarthDiscovery.REASON_OFFERABLE, "再结算一次：照旧")
	t.eq([String(d.next_pick()["reason"]), d.offer_open()], [P07EarthDiscovery.REASON_OFFER, true], "下一次选牌出现试用")
	t.eq([String(d.skip()["reason"]), d.offer_open(), d.trial_on()], [P07EarthDiscovery.REASON_SKIPPED, false, false], "跳过")
	t.eq(String(d.next_pick()["reason"]), P07EarthDiscovery.REASON_OFFER, "之后的选牌再出现")
	t.eq([String(d.accept()["reason"]), d.trial_on(), d.discovered()], [P07EarthDiscovery.REASON_ACCEPTED, true, false], "接受：这一趟按试用")
	# 接受了但没增益：A 移到穹顶
	t.check(p.move(a, Vector2i(2, 2), 0), "A 移到穹顶")
	bp = d.battle_preview()
	t.eq([bp["mode"], bp["to_other"], bp["gain"]], ["trial", false, 0], "预览：试用但只给自己")
	t.eq([String(d.settle()["reason"]), d.discovered()], [P07EarthDiscovery.REASON_SELF_ONLY, false], "接受但没有实际增益：仍未发现")
	p.undo()
	bp = d.battle_preview()
	t.eq([bp["mode"], bp["to_other"], bp["gain"]], ["trial", true, 1], "预览：试用传递，B 比原规则多 +1（只算正增量）")
	var found := d.settle()
	t.eq([found["reason"], found["new"], d.discovered(), d.prefer()], [P07EarthDiscovery.REASON_DISCOVERED, true, true, false], "试用传递：发现（偏好默认关）")
	t.eq([String(d.settle()["reason"]), d.events.back()["new"]], [P07EarthDiscovery.REASON_ALREADY_DISCOVERED, false], "再结算：已发现过，不重复")
	var lost := d.defeat_restart()
	t.eq([lost[0]["reason"], lost[1]["reason"], d.run_no, d.save["run_key"]], [P07EarthDiscovery.REASON_RUN_ENDED, P07EarthDiscovery.REASON_RUN_STARTED, 2, "sim:run:2"], "战败重开：第 2 趟")
	t.eq([d.discovered(), d.trial_on(), d.save["past_runs"], d.run_extra], [true, false, ["sim:run:1"], false], "战败后发现还在，本趟试用作废，附加选项按开趟时的偏好（关）")
	t.eq([String(d.set_prefer(true)["reason"]), d.prefer(), d.run_extra], [P07EarthDiscovery.REASON_PREFER_SET, true, false], "加入：只记偏好，这一趟快照不变")
	d.defeat_restart()
	t.eq([d.run_no, d.run_extra, d.discovered()], [3, true, true], "下一趟带上附加选项")
	t.eq([String(d.next_pick()["reason"]), d.offer_open()], [P07EarthDiscovery.REASON_NO_OFFER, false], "发现后不再出现首次试用")
	t.eq([String(d.set_prefer(false)["reason"]), d.prefer(), d.discovered()], [P07EarthDiscovery.REASON_PREFER_SET, false, true], "关闭不删发现")
	var keys_ok := true
	var no_found_key := true
	for row in d.events:
		var e: Dictionary = row["event"]
		keys_ok = keys_ok and String(e["event_key"]).begins_with(D.SIM) and String(e["save_key"]) == "practice:t2" \
				and (String(e["run_key"]) == "" or String(e["run_key"]).begins_with(D.SIM))
		no_found_key = no_found_key and not e.has("discovered")
	t.check(keys_ok, "演练档事件键、趟键都以 sim: 开头，存档键 practice:")
	t.check(no_found_key, "没有任何事件直接写「已发现」")
	t.eq([d.free.board.get_item(D.guard_uid(d.free)).origin, d.shared], [D.START[0], false], "免费试摆那份没被模拟远征动过")


static func run_buttons_never_discover(t: TestCase) -> void:
	t.begin("P07-1C · 发现不是按键效果：起手布局（只给自己）下把模拟远征的每个键按各种顺序按一遍，演练档始终未发现；免费试摆的切换、撤销、重置同样不发现")
	var d := P07EarthDemo.new(_items(), "t3")
	var steps: Array[Callable] = [d.settle, d.next_pick, d.accept, d.skip, func(): return d.set_prefer(true), func(): return d.defeat_restart().back(),
		func(): d.set_shared(not d.shared); return {}, func(): D.reset_trial(d.free); return {}]
	var ok := true
	for round_ in 3:
		for i in steps.size():
			steps[(i * (round_ + 1)) % steps.size()].call()
			ok = ok and not d.discovered()
	t.check(ok, "按了 %d 次键，始终未发现" % (3 * steps.size()))
	t.check(not d.prefer(), "未发现时加入偏好被拒")


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1C · 隔离：真实编号计数、全局随机流、存档与下一次正式抽牌在演示前后一样；两份沙盒、两份演示互不相干；关掉即销毁")
	W178._cleanup()     # 同一份里别的套件可能留下这个存档名：先清掉再看演示写没写
	var f := W178._flow()
	var meta0 := JSON.stringify(f.meta.to_dict())
	var run1 := G._start(71, &"earth")
	var lv1 := LevelModule.of(run1)
	lv1.gain(500.0, &"test")
	var offer1 := lv1.offer()
	var draws1 := lv1.draws
	run1.dispose()
	var run2 := G._start(71, &"earth")
	var uid_mid := ItemInstance._next_uid
	seed(4242)
	var rand0 := randi()
	seed(4242)
	var d := P07EarthDemo.new(f.items, "t4")
	var e := P07EarthDemo.new(f.items, "t5")
	d.free.move(D.guard_uid(d.free), PILLAR_SPOT, 0)
	d.set_shared(true)
	d.practice.move(D.guard_uid(d.practice), PILLAR_SPOT, 0)
	d.settle()
	d.next_pick()
	d.accept()
	d.settle()
	d.defeat_restart()
	t.check(d.discovered() and not e.discovered(), "两份演示各有各的演练档")
	t.eq([e.free.board.get_item(D.guard_uid(e.free)).origin, e.practice.board.get_item(D.guard_uid(e.practice)).origin, e.shared], [D.START[0], D.START[0], false], "另一份演示的两块棋盘都没动")
	t.check(d.free.board != d.practice.board and d.free._run != d.practice._run, "免费试摆与演练档是两份")
	d.close()
	e.close()
	t.eq([d.is_closed(), d.free, d.practice, d.save, d.events.size(), d.discovered()], [true, null, null, {}, 0, false], "关掉：两块棋盘、演练档、记录都没了")
	t.eq([String(d.settle()["reason"]), String(d.next_pick()["reason"]), d.events.size()], [P07EarthDiscovery.REASON_INVALID, P07EarthDiscovery.REASON_INVALID, 0], "关掉后按键不再发事件")
	t.eq(randi(), rand0, "全局随机流没被演示消耗")
	t.eq(ItemInstance._next_uid, uid_mid, "演示前后真实编号计数一样")
	var lv2 := LevelModule.of(run2)
	lv2.gain(500.0, &"test")
	t.eq([lv2.offer(), lv2.draws], [offer1, draws1], "下一次正式抽牌一样（%s）" % [offer1])
	run2.dispose()
	t.eq(JSON.stringify(f.meta.to_dict()), meta0, "存档（真实物品、钱包）没动")
	t.check(not FileAccess.file_exists(W178.META), "没写存档文件")
	W178._cleanup()


## 第 (x, y) 格中心在窗口里的位置
static func _at(w, c: Vector2i) -> Vector2:
	return w.grid.global_position + (Vector2(c) + Vector2(0.5, 0.5)) * w.grid.cell_px


static func frame_demo_flow(t: TestCase, root: Window) -> void:
	t.begin("P07-1C · 演示窗（中、英）：标明借用与演示；悬停标出受益盾、只看不动；放下才记一步；切试用 A 少 1、B 多 1；移开、撤销、重置能解释；模拟远征按键状态；关窗销毁、重开从头；存档与编号不动")
	var keep_lang := UiText.lang
	var f := W178._flow()
	var meta0 := JSON.stringify(f.meta.to_dict())
	var uid0 := ItemInstance._next_uid
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var w: P07EarthDemoWindow = W.open(root, f.items)
		t.check(w != null and w.is_inside_tree() and w.title == W.tx("title"), "%s：开出演示窗，标题写借用与演示" % lang)
		if w == null:
			continue
		var tb = w.current()
		var a := D.guard_uid(tb)
		var b := D.other_uid(tb)
		t.eq([w.route, w.grid.badges.get(a), w.grid.badges.get(b)], [W.FREE, W.tx("badge_free"), W.tx("badge_free")], "%s：免费试摆，两面盾都挂「借」" % lang)
		t.check(w._report.text.begins_with(W.tx("lead_free")), "%s：右栏先写借用演示" % lang)
		t.check(w._report.text.contains(W.tx("why_ground") % w._name(a)), "%s：起手写 A 在大地不传" % lang)
		t.eq(w.benefit_uid, GridInventory.EMPTY_UID, "%s：起手没有受益盾" % lang)
		# 拖着悬停：标出 B、只看不动
		w._begin(a, Vector2i.ZERO, [] as Array[int])
		w._hover(_at(w, PILLAR_SPOT))
		t.eq([w.benefit_uid, tb.board.get_item(a).origin, tb._history.size()], [b, D.START[0], 0], "%s：悬停标出受益盾 B，A 没动、没记步" % lang)
		t.check(w._report.text.contains(W.tx("benefit") % [w._name(b), "+1"]), "%s：悬停写受益 B +1" % lang)
		t.check(w._report.text.contains(W.tx("block") % ["7", "+2 ↓ +1", "9 ↓ 8"]), "%s：悬停写 A 额外 +2 ↓ +1（本体 7 分开）" % lang)
		w._drop(_at(w, PILLAR_SPOT))
		t.eq([tb.board.get_item(a).origin, tb._history.size()], [PILLAR_SPOT, 1], "%s：放下才移、记一步" % lang)
		var block_rule := W.tx("block") % ["7", "+1", "8"]
		t.check(w._report.text.contains(W.tx("rule_orig")) and w._report.text.count(block_rule) == 2, "%s：原规则 A、B 都是 本体 7 额外 +1" % lang)
		t.check(w._report.text.contains(W.tx("compare") % [w._extras(D.blocks(tb.board, a, false), [a, b]), w._extras(D.blocks(tb.board, a, true), [a, b])]), "%s：写原规则与试用对照" % lang)
		w.rule_key.pressed.emit()
		t.check(w.core.shared and w.rule_key.button_pressed, "%s：切到试用" % lang)
		t.check(w._report.text.contains(W.tx("rule_trial")) and w._report.text.contains(W.tx("block") % ["7", "+0", "7"]) and w._report.text.contains(W.tx("block") % ["7", "+2", "9"]), "%s：试用 A +0 合计 7、B +2 合计 9" % lang)
		t.check(w._report.text.contains(W.tx("benefit") % [w._name(b), "+2"]) and w.benefit_uid == b, "%s：受益 B +2，棋盘上描 B" % lang)
		# 移开 B → 没有邻盾；撤销回来
		w._begin(b, Vector2i.ZERO, [] as Array[int])
		w._hover(_at(w, Vector2i(4, 4)))
		w._drop(_at(w, Vector2i(4, 4)))
		t.check(w.benefit_uid == GridInventory.EMPTY_UID and w._report.text.contains(W.tx("why_no_neighbour") % w._name(a)), "%s：移开写 A 没有贴着的盾" % lang)
		w._undo()
		t.eq([tb.board.get_item(b).origin, w.benefit_uid], [D.START[1], b], "%s：撤销 B 回来、又受益" % lang)
		w.reset_key.pressed.emit()
		t.eq([D.at_start(tb), tb._history.size(), w.reset_key.disabled, w.benefit_uid], [true, 0, true, GridInventory.EMPTY_UID], "%s：重置回起手、撤销清空、重置键灰" % lang)
		t.eq([w.core.events.size(), w.core.discovered()], [1, false], "%s：免费试摆没发出任何事件" % lang)
		# 模拟远征
		w.tab_keys[W.SIM].pressed.emit()
		var pr = w.current()
		var pa := D.guard_uid(pr)
		t.eq([w.route, w.tab_keys[W.SIM].button_pressed, w.tab_keys[W.FREE].button_pressed, w.grid.badges.get(pa)], [W.SIM, true, false, W.tx("badge_sim")], "%s：切到模拟远征，盾挂「模」" % lang)
		t.check(w._report.text.begins_with(W.tx("lead_sim")) and w._report.text.contains(W.tx("found_no")), "%s：写演练档模拟、未发现" % lang)
		t.eq([w.sim_keys["accept"].disabled, w.sim_keys["skip"].disabled, w.sim_keys["prefer"].disabled, w.sim_keys["pick"].disabled], [true, true, true, false], "%s：没出现试用时接受、跳过、偏好都灰" % lang)
		t.check(not w._free_row.visible and w._sim_row.visible, "%s：只显示模拟远征的键" % lang)
		w.sim_keys["settle"].pressed.emit()
		t.eq([w._hint.text, w.core.discovered()], [W.tx("row") % [W.tx("k_transfer"), W.tx("r_self_only")], false], "%s：起手结算只给自己，提示写模拟" % lang)
		w._begin(pa, Vector2i.ZERO, [] as Array[int])
		w._hover(_at(w, PILLAR_SPOT))
		t.check(w._report.text.contains(W.tx("next_send") % (W.tx("send_normal") % [w._name(D.other_uid(pr)), 1])), "%s：悬停预告下一次结算是普通传递" % lang)
		w._drop(_at(w, PILLAR_SPOT))
		w.sim_keys["settle"].pressed.emit()
		w.sim_keys["pick"].pressed.emit()
		t.eq([w.sim_keys["accept"].disabled, w.sim_keys["skip"].disabled, w.sim_keys["pick"].disabled], [false, false, true], "%s：出现试用：接受、跳过亮，选牌灰" % lang)
		w.sim_keys["accept"].pressed.emit()
		t.check(w._report.text.contains(W.tx("st_trial")) and not w.core.discovered(), "%s：接受后未发现，写本趟按试用" % lang)
		w.sim_keys["settle"].pressed.emit()
		t.check(w.core.discovered() and w._hint.text == W.tx("row") % [W.tx("k_transfer"), W.tx("r_discovered")], "%s：试用结算才发现" % lang)
		t.check(not w.sim_keys["prefer"].disabled and not w.sim_keys["prefer"].button_pressed, "%s：发现后偏好可开关（默认关）" % lang)
		w.sim_keys["defeat"].pressed.emit()
		t.check(w.core.discovered() and w.core.run_no == 2 and w._report.text.contains(W.tx("found_yes") % W.tx("pref_off")), "%s：战败重开仍已发现" % lang)
		w.sim_keys["prefer"].pressed.emit()
		t.check(w.core.prefer() and w.sim_keys["prefer"].button_pressed and w._report.text.contains(W.tx("found_yes") % W.tx("pref_on")), "%s：下一趟加入" % lang)
		w.sim_keys["prefer"].pressed.emit()
		t.check(not w.core.prefer() and w.core.discovered(), "%s：关闭不删发现" % lang)
		w._toggle()
		var listed := 0
		for line in w._report.text.split("\n"):
			if line.begins_with(W.tx("row").get_slice("%", 0)):
				listed += 1
		t.eq(listed, w.core.events.size(), "%s：展开列出全部模拟事件" % lang)
		w.tab_keys[W.FREE].pressed.emit()
		t.eq([w.route, D.at_start(w.core.free), w.core.shared], [W.FREE, true, true], "%s：切回免费试摆，借用布局还是重置后的样子（试用开关保持）" % lang)
		var core := w.core
		var back := _key(w, UiText.t("earth_trial.back"))
		t.check(back != null, "%s：有【返回】" % lang)
		if back != null:
			back.pressed.emit()
		t.check(core.is_closed() and core.save.is_empty() and (w.is_queued_for_deletion() or not w.is_inside_tree()), "%s：返回关窗，演示销毁" % lang)
		_close(w)
		# 重开从头
		var again: P07EarthDemoWindow = W.open(root, f.items)
		t.eq([again.route, again.core.shared, again.core.discovered(), again.core.events.size(), D.at_start(again.core.free), D.at_start(again.core.practice)],
			[W.FREE, false, false, 1, true, true], "%s：重开是全新的一份" % lang)
		_close(again)
	t.eq([JSON.stringify(f.meta.to_dict()) == meta0, ItemInstance._next_uid], [true, uid0], "存档、真实编号都没动")
	W178._cleanup()
	UiText.lang = keep_lang


static func _key(w: P07EarthDemoWindow, text: String) -> Button:
	for c in w.controls.get_children():
		if c is Button and (c as Button).text == text:
			return c as Button
	return null


## 立刻关掉并释放演示窗（独占窗口不能同时有两扇；QA-Earth-Window 的做法）
static func _close(w) -> void:
	if not is_instance_valid(w):
		return
	if w.core != null and not w.core.is_closed():
		w.core.close()
	if w.get_parent() != null:
		w.get_parent().remove_child(w)
	w.free()


static func frame_demo_fit(t: TestCase, root: Window) -> void:
	t.begin("P07-1C · 演示窗中英 × 小中大：两条路线的按键都不截字、都在窗口里；右栏、按键行互不重叠")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	var items := _items()
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			UiTheme.refresh()     # 主题也按这一档重填（和游戏里换字号一样），按键默认字号才跟着变
			var tag := "%s %s" % [lang, tier]
			var w: P07EarthDemoWindow = W.open(root, items)
			if w == null:
				t.check(false, "%s：开出演示窗" % tag)
				continue
			var stone := w.get_child(0) as Control
			for route in [W.FREE, W.SIM]:
				w.show_route(route)
				# frame_ 用例在一帧里跑完：行高变了的 minimum_size_changed 是延后发的，这里照它的做法手动摆一次
				for _i in 6:
					T0._lay_out(stone)
					w._place_rows()
				var keys: Array = []
				for c in w.controls.get_children():
					keys.append(c)
				keys.append_array(w.tab_keys)
				var row: Control = w._free_row if route == W.FREE else w._sim_row
				for c in row.get_children():
					keys.append(c)
				T0._fit(t, keys, "%s %s" % [tag, "free" if route == W.FREE else "sim"])
				var frame := stone.get_global_rect()
				for k in keys:
					t.check(frame.encloses((k as Control).get_global_rect()), "%s：「%s」在窗口里" % [tag, (k as Button).text])
				var scroll := (w._report.get_parent() as Control).get_global_rect()
				t.check(frame.encloses(scroll), "%s：右栏在窗口里" % tag)
				t.check(not scroll.intersects(row.get_global_rect()), "%s：右栏和按键行不重叠" % tag)
				var floor_y := w.controls.get_global_rect().end.y
				for k in keys:
					t.check((k as Control).get_global_rect().end.y <= floor_y + 1.0, "%s：「%s」不低于撤销、返回那一行（不压边框）" % [tag, (k as Button).text])
			_close(w)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)
	UiTheme.refresh()
