## P07-1E 在普通选牌时试用「分担防护」（docs/collaboration/推进/发布/P07-1E.md）· 核心接线：
## 1A 样例（7×7 无缺格草稿，两面钢圆盾，只有甲挂大地守护，甲 (1,1)、乙 (3,1)）真实战斗 → 普通传递交 1B 记「可试用」→
## 普通选牌附试用 → 跳过（同一时机不重弹）→ 下次接受 → 存读 → 真实战斗按 1A 只替换一次（甲 0、乙 2）→ 1B 首次发现 → 再打不重复 →
## 乙移开不转给空气 → 改信停用 → 结束清本趟、留发现。另测：接受未触发就战败、重复点击、过期窗口、旧局没有状态、同种子随机流不变。
## 预期照卡手抄（甲、乙各自的实际额外格挡），不从被测代码生成。
extends RefCounted

const E := preload("res://tests/run/test_p07_earth_events.gd")


static func _grants_of(run: RunState) -> Dictionary:
	var out := {}
	for g in run.compile_player(true).earth_grants:
		out[int(g["to"])] = int(out.get(int(g["to"]), 0)) + int(g["amount"])
	return out


static func _fight(run: RunState) -> Array:
	return E._fight(run)


static func run_sequence(t: TestCase) -> void:
	t.begin("P07-1E · 普通传递 → 附试用 → 跳过不重弹 → 下次接受 → 存读 → 实战甲 0、乙 2 → 首次发现一次 → 乙移开不给空气 → 改信停用 → 结束留发现")
	var s := E._setup(91, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局、摆两面盾")
		return
	var run: RunState = s["run"]
	var a: int = s["a"]
	var b: int = s["b"]
	P07EarthTrial.start(run, 1)
	t.eq([run.earth_trial["save_key"], run.earth_trial["run_key"], run.earth_trial["faith"]], ["slot:1", run.run_id, "earth"], "出发建状态：档、远征、信仰")
	t.check(not P07EarthTrial.active(run), "还没接受：不生效")
	t.eq(P07EarthTrial.step(run, "pick_window", "pick", "window|pick|0", {"window_key": "pick|0"})["reason"], P07EarthDiscovery.REASON_NO_OFFER, "没见过普通传递：选牌不附试用")
	var ev := _fight(run)
	t.eq(ev.size(), 1, "实战：一条普通传递")
	if ev.size() == 1 and ev[0] != null:
		t.eq([ev[0]["mode"], ev[0]["from_gain"], ev[0]["to_gain"]], ["normal", 1, 1], "普通：甲 1、乙 1")
	t.check(not P07EarthTrial.on_battle(run, ev), "交 1B：不是发现")
	t.check(bool(run.earth_trial["offerable"]), "记可试用")
	# 第一次普通选牌：附试用，跳过
	t.eq(P07EarthTrial.step(run, "pick_window", "pick", "window|pick|1", {"window_key": "pick|1"})["reason"], P07EarthDiscovery.REASON_OFFER, "普通选牌：附试用")
	var rows := P07EarthTrial.preview_rows(run)
	t.eq(rows.size(), 1, "预览一条")
	if rows.size() == 1:
		t.eq([rows[0]["from"], rows[0]["to"], rows[0]["self_before"], rows[0]["self_after"], rows[0]["to_before"], rows[0]["to_after"]], [a, b, 1, 0, 1, 2], "预览：甲 1 → 0，乙 1 → 2")
	t.eq(P07EarthTrial.answer(run, "pick|1", false), P07EarthDiscovery.REASON_SKIPPED, "跳过")
	t.eq(P07EarthTrial.step(run, "pick_window", "pick", "window2|pick|1", {"window_key": "pick|1"})["reason"], P07EarthDiscovery.REASON_NO_OFFER, "同一时机不重弹")
	t.check(not P07EarthTrial.active(run), "跳过：不生效")
	t.eq(_grants_of(run), {a: 1, b: 1}, "编译照旧：甲 1、乙 1")
	# 下一次：接受
	t.eq(P07EarthTrial.step(run, "pick_window", "pick", "window|pick|2", {"window_key": "pick|2"})["reason"], P07EarthDiscovery.REASON_OFFER, "下次普通选牌：再附")
	t.eq(P07EarthTrial.answer(run, "pick|1", true), P07EarthDiscovery.REASON_STALE_WINDOW, "拿旧时机的窗口接受：拒绝")
	t.eq(P07EarthTrial.answer(run, "pick|2", true), P07EarthDiscovery.REASON_ACCEPTED, "接受")
	var before := run.earth_trial.duplicate(true)
	t.check([P07EarthDiscovery.REASON_DUPLICATE, P07EarthDiscovery.REASON_ALREADY_ACCEPTED].has(P07EarthTrial.answer(run, "pick|2", true)), "连点：认作重复")
	t.eq(run.earth_trial, before, "连点：状态不变、不多领")
	t.check(P07EarthTrial.active(run), "本趟生效")
	t.eq(_grants_of(run), {a: 0, b: 2}, "编译：甲 0、乙 2（只挪一次，不叠）")
	# 存读
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.check(back != null and back.earth_trial == run.earth_trial, "存读往返：状态逐字相同")
	if back != null:
		back.selected_faith = run.selected_faith
		t.check(P07EarthTrial.active(back), "读回来照样生效")
		back.dispose()
	# 实战：试用后传递
	ev = _fight(run)
	t.eq(ev.size(), 1, "实战：一条传递")
	if ev.size() == 1 and ev[0] != null:
		t.eq([ev[0]["mode"], ev[0]["from_gain"], ev[0]["to_gain"], ev[0]["extra"]], ["trial", 0, 2, 1], "试用后：甲 0、乙 2，乙多得 1")
		t.eq(PostBattleFacts.earth_text(ev[0], {a: "A", b: "B"}), UiText.t("fact.earth") % ["A", 0, "B", 2], "战后反馈按实际：甲 0、乙 2")
	t.check(P07EarthTrial.on_battle(run, ev), "交 1B：首次发现")
	t.check(bool(run.earth_trial["discovered"]), "记发现")
	t.check(not P07EarthTrial.on_battle(run, ev), "同一结果再交：不重复")
	t.check(not P07EarthTrial.on_battle(run, _fight(run)), "再打一场：不再算新发现")
	# 乙移开：甲只给自己，不给空气
	var ib := run.board.get_item(b)
	run.board.remove(b)
	t.check(run.board.place(ib, Vector2i(4, 1)), "乙移到 (4,1)")
	t.eq(_grants_of(run), {a: 1}, "移开后：甲自得 1，没有转给空气")
	run.board.remove(b)
	run.board.place(ib, Vector2i(3, 1))
	t.eq(_grants_of(run), {a: 0, b: 2}, "放回来：重新判断，照样挪")
	# 改信
	run.selected_faith = &"sun"     # 祭坛改信最后走的同一处（改信锁在选牌框外，这里直接换）
	run._sync_faith_selection()
	t.check(not P07EarthTrial.active(run), "改信：停用")
	t.eq(String(run.earth_trial["trial_run"]), "", "旧确认失效")
	# 结束
	P07EarthTrial.on_end(run, false)
	t.eq([run.earth_trial["run_key"], run.earth_trial["trial_run"], run.earth_trial["discovered"]], ["", "", true], "战败结束：清本趟，留发现")
	run.dispose()


static func run_edges(t: TestCase) -> void:
	t.begin("P07-1E · 接受未触发就战败不算发现；旧局没有状态 = 旧路径；不是普通选牌不附；附试用、预览不动随机流和候选")
	var s := E._setup(92, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	t.check(not P07EarthTrial.active(run) and P07EarthTrial.offer(run) == "", "旧局（没建状态）：不附、不生效")
	t.eq(P07EarthTrial.preview_rows(run).size(), 1, "预览只读照样能看")
	t.check(not run.to_dict().has("earth_trial"), "没有状态不写键")
	P07EarthTrial.start(run, 2)
	P07EarthTrial.on_battle(run, _fight(run))
	P07EarthTrial.step(run, "pick_window", "pick", "window|pick|0", {"window_key": "pick|0"})
	P07EarthTrial.answer(run, "pick|0", true)
	t.check(P07EarthTrial.active(run), "接受了")
	P07EarthTrial.on_end(run, false)
	t.eq([run.earth_trial["discovered"], run.earth_trial["trial_run"]], [false, ""], "接受未触发就战败：没有发现，试用清掉")
	run.dispose()
	# 不是普通选牌：开局质变位
	var q := E._setup(93, Vector2i(1, 1), Vector2i(3, 1))
	if q.is_empty():
		return
	var rq: RunState = q["run"]
	var lv := LevelModule.of(rq)
	if lv != null and not lv.current_pick().is_empty() and bool(lv.current_pick().get("qual", false)):
		t.eq(P07EarthTrial.window_of(lv), "", "质变位：不附试用（不挤占质变）")
	rq.dispose()
	# 同种子：附试用和预览不动随机流、候选
	var x := E._setup(94, Vector2i(1, 1), Vector2i(3, 1))
	var y := E._setup(94, Vector2i(1, 1), Vector2i(3, 1))
	if x.is_empty() or y.is_empty():
		return
	var rx: RunState = x["run"]
	var ry: RunState = y["run"]
	P07EarthTrial.start(rx, 1)
	P07EarthTrial.on_battle(rx, _fight(rx))
	_fight(ry)
	P07EarthTrial.step(rx, "pick_window", "pick", "window|pick|0", {"window_key": "pick|0"})
	P07EarthTrial.preview_rows(rx)
	P07EarthTrial.answer(rx, "pick|0", false)
	t.eq(rx.rng.to_dict(), ry.rng.to_dict(), "随机流一样")
	var lx := LevelModule.of(rx)
	var ly := LevelModule.of(ry)
	if lx != null and ly != null:
		t.eq(lx.offer(), ly.offer(), "下一次抽牌一样")
	rx.dispose()
	ry.dispose()
