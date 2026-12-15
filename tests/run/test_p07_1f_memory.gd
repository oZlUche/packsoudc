## P07-1F 战败后仍记得发现，由玩家选择下次是否加入（docs/collaboration/推进/发布/P07-1F.md）· 账号与开局快照：
## 旧档缺字段 = 未发现、未加入（查看不写）；坏值不当发现；没发现不能开偏好；结算记发现只一次、不动偏好；
## 开了偏好的下一趟：1B 不再走自然入口，普通选牌给「选用」，跳过同一时机不重弹，选用后按 1A 甲 0、乙 2，改信失效，存读不丢；
## 关了偏好：不给、发现留着；开局之后改账号偏好不追改在途；past_runs 取最近已结算（≤ SETTLED_MAX），
## 超出窗口、刚结束、当前局重复、另一存档同名的事件都被 1B 拒绝。预期照卡手抄。
extends RefCounted

const E := preload("res://tests/run/test_p07_earth_events.gd")
const ONE := preload("res://tests/run/test_p07_1e_share.gd")


static func _meta(discovered: bool, prefer: bool) -> MetaState:
	var m := MetaState.new()
	m.earth_share = MetaState.earth_share_of({"discovered": discovered, "prefer": prefer})
	return m


static func run_account(t: TestCase) -> void:
	t.begin("P07-1F · 账号：旧档缺字段 / 坏值 = 未发现；没发现不能开偏好；结算记发现只一次、不动偏好；存读往返")
	var raw := MetaState.new().to_dict()
	raw.erase("earth_share")
	var old := MetaState.from_dict(raw, null)
	t.eq([P07EarthMemory.discovered(old), P07EarthMemory.prefer(old)], [false, false], "旧档缺字段：未发现、未加入")
	t.eq(old.earth_share, {}, "查看不补写")
	for bad in [{"discovered": "yes"}, {"discovered": 1, "prefer": true}, {"prefer": true}, [true], "earth"]:
		t.eq(MetaState.earth_share_of(bad), {}, "坏值 %s：当未发现" % str(bad))
	t.eq(MetaState.earth_share_of({"discovered": true, "prefer": "on"}), {"discovered": true, "prefer": false}, "偏好坏值：发现留着、不加入")
	t.eq(P07EarthMemory.set_prefer(old, 1, true), P07EarthDiscovery.REASON_NOT_DISCOVERED, "没发现：开不了偏好")
	t.eq(old.earth_share, {}, "开不了：账号不变")
	# 结算记发现
	var s := E._setup(101, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	P07EarthTrial.start(run, 1, old)
	t.check(not P07EarthMemory.commit(old, run), "本局没发现：不记")
	run.earth_trial["discovered"] = true     # 等同 1B 给出首次发现后的状态（实战那条见 1E 与本卡的流程测试）
	t.check(P07EarthMemory.commit(old, run), "本局发现：记进账号")
	t.eq(old.earth_share, {"discovered": true, "prefer": false}, "记发现，默认不加入")
	t.check(not P07EarthMemory.commit(old, run), "同一局再交：不重复记")
	t.eq(P07EarthMemory.set_prefer(old, 1, true), P07EarthDiscovery.REASON_PREFER_SET, "发现后开偏好")
	t.check(not P07EarthMemory.commit(old, run), "已发现再结算：不覆盖")
	t.eq(old.earth_share, {"discovered": true, "prefer": true}, "偏好没被结算改掉")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(old.to_dict())), null)
	t.eq(back.earth_share, {"discovered": true, "prefer": true}, "存读往返")
	t.eq(P07EarthMemory.set_prefer(back, 1, false), P07EarthDiscovery.REASON_PREFER_SET, "关偏好")
	t.eq(back.earth_share, {"discovered": true, "prefer": false}, "关了：发现留着")
	run.dispose()


static func run_next_run(t: TestCase) -> void:
	t.begin("P07-1F · 开了偏好的下一趟：普通选牌给「选用」→ 跳过不重弹 → 下次选用 → 甲 0、乙 2 → 存读 → 改信失效；关了不给；开局后改偏好不追改")
	var m := _meta(true, true)
	var s := E._setup(102, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	var a: int = s["a"]
	var b: int = s["b"]
	P07EarthTrial.start(run, 1, m)
	t.eq([run.earth_trial["discovered"], run.earth_trial["prefer"]], [true, true], "1B 状态带账号的发现与偏好")
	t.eq(run.earth_pref, {"prefer": true, "offer": "", "skipped": "", "joined": false}, "开局拍下偏好快照")
	t.eq(P07EarthTrial.step(run, "pick_window", "pick", "window|pick|9", {"window_key": "pick|9"})["reason"], P07EarthDiscovery.REASON_NO_OFFER, "1B 自然入口：发现过不再给试用")
	m.earth_share = {"discovered": true, "prefer": false}
	t.check(P07EarthMemory.preferred(run), "开局后在万神院关掉：不追改在途")
	t.eq(P07EarthMemory.offer(run, "pick|1"), "pick|1", "普通选牌：给「选用」（不用先见普通传递）")
	t.eq(P07EarthTrial.answer(run, "pick|1", false), P07EarthDiscovery.REASON_SKIPPED, "跳过")
	t.eq(P07EarthMemory.offer(run, "pick|1"), "", "同一时机不重弹")
	t.check(not P07EarthTrial.active(run), "跳过：不生效")
	t.eq(ONE._grants_of(run), {a: 1, b: 1}, "编译照旧：甲 1、乙 1")
	t.eq(P07EarthMemory.offer(run, "pick|2"), "pick|2", "下次普通选牌：再给")
	t.eq(P07EarthTrial.answer(run, "pick|1", true), P07EarthDiscovery.REASON_STALE_WINDOW, "旧时机的窗口：拒绝")
	t.eq(P07EarthTrial.answer(run, "pick|2", true), P07EarthDiscovery.REASON_ACCEPTED, "选用")
	t.eq(P07EarthTrial.answer(run, "pick|2", true), P07EarthDiscovery.REASON_STALE_WINDOW, "连点：不再领")
	t.check(P07EarthTrial.active(run), "本趟生效")
	t.eq(ONE._grants_of(run), {a: 0, b: 2}, "编译：甲 0、乙 2")
	t.eq(P07EarthMemory.offer(run, "pick|3"), "", "选用了：之后不再给")
	var ev := ONE._fight(run)
	if ev.size() == 1 and ev[0] != null:
		t.eq([ev[0]["mode"], ev[0]["from_gain"], ev[0]["to_gain"]], ["trial", 0, 2], "实战：甲 0、乙 2")
	t.check(not P07EarthTrial.on_battle(run, ev), "已发现：不再算新发现")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.check(back != null and back.earth_pref == run.earth_pref, "存读往返：偏好快照逐字相同")
	if back != null:
		back.selected_faith = run.selected_faith
		t.check(P07EarthTrial.active(back), "读回来照样生效")
		back.dispose()
	run.selected_faith = &"sun"
	run._sync_faith_selection()
	t.check(not P07EarthTrial.active(run) and not P07EarthMemory.joined(run), "改信：选用失效")
	t.eq(P07EarthMemory.offer(run, "pick|4"), "", "不奉大地：不给")
	run.dispose()
	# 关了偏好的下一趟
	var off := E._setup(103, Vector2i(1, 1), Vector2i(3, 1))
	if off.is_empty():
		return
	var r2: RunState = off["run"]
	P07EarthTrial.start(r2, 1, m)
	t.eq([r2.earth_trial["discovered"], r2.earth_pref], [true, {}], "关了偏好：发现留着，没有快照")
	P07EarthTrial.on_battle(r2, ONE._fight(r2))
	t.eq(P07EarthTrial.step(r2, "pick_window", "pick", "window|pick|1", {"window_key": "pick|1"})["reason"], P07EarthDiscovery.REASON_NO_OFFER, "关了：不再推荐")
	t.check(not r2.to_dict().has("earth_pref"), "没有快照不写键")
	r2.dispose()


static func run_replay(t: TestCase) -> void:
	t.begin("P07-1F · past_runs 取最近已结算（≤ SETTLED_MAX）：超出窗口、刚结束、当前局重复、另一存档同名的事件都拒绝，历史长度有界")
	var m := MetaState.new()
	for i in MetaState.SETTLED_MAX + 6:
		var old_res := RunResult.new()
		old_res.run_id = "old%03d" % i
		m.absorb(old_res)
	t.eq(m.settled_runs.size(), MetaState.SETTLED_MAX, "已结算列表封顶 %d" % MetaState.SETTLED_MAX)
	var s := E._setup(104, Vector2i(1, 1), Vector2i(3, 1))
	if s.is_empty():
		t.check(false, "开局")
		return
	var run: RunState = s["run"]
	P07EarthTrial.start(run, 1, m)
	var past: Array = run.earth_trial["past_runs"]
	t.eq([past.size(), past[0], past[past.size() - 1]], [MetaState.SETTLED_MAX, "old006", "old%03d" % (MetaState.SETTLED_MAX + 5)], "past_runs = 最近 %d 局" % MetaState.SETTLED_MAX)
	t.check(not past.has(run.run_id), "排除本局")
	var st := run.earth_trial.duplicate(true)
	var r := P07EarthDiscovery.advance(st, {"save_key": "slot:1", "run_key": "old%03d" % (MetaState.SETTLED_MAX + 5), "event_key": "x|1", "source": "battle",
		"kind": "transfer", "mode": "normal", "faith": "earth", "settled": true, "to_other": true, "borrowed": false, "gain": 1})
	t.eq(r["reason"], P07EarthDiscovery.REASON_OTHER_RUN, "刚结束那一局的事件：拒绝")
	t.eq(r["next"], st, "状态不变")
	r = P07EarthDiscovery.advance(st, {"save_key": "slot:2", "run_key": run.run_id, "event_key": "x|2", "source": "run", "kind": "run_end", "result": "lose"})
	t.eq(r["reason"], P07EarthDiscovery.REASON_OTHER_SAVE, "另一存档同名局号：拒绝")
	t.eq(P07EarthTrial.step(run, "run_start", "run", "run|" + run.run_id)["reason"], P07EarthDiscovery.REASON_DUPLICATE, "当前局重复开局：重复")
	var ev := ONE._fight(run)
	P07EarthTrial.on_battle(run, ev)
	var once := run.earth_trial.duplicate(true)
	P07EarthTrial.on_battle(run, ev)
	t.eq(run.earth_trial, once, "当前局同一战报再交：只生效一次")
	P07EarthTrial.on_end(run, false)
	t.eq((run.earth_trial["past_runs"] as Array).size(), MetaState.SETTLED_MAX + 1, "本局结束进 past_runs（局内一份，下趟重取）")
	# 下一趟：最早那局已出窗口，开局权限仍拒绝回放
	var res := RunResult.new()
	res.run_id = run.run_id
	m.absorb(res)
	var s2 := E._setup(105, Vector2i(1, 1), Vector2i(3, 1))
	if s2.is_empty():
		return
	var r2: RunState = s2["run"]
	P07EarthTrial.start(r2, 1, m)
	t.eq((r2.earth_trial["past_runs"] as Array).size(), MetaState.SETTLED_MAX, "下一趟 past_runs 仍封顶")
	t.check((r2.earth_trial["past_runs"] as Array).has(run.run_id), "刚结束那局在窗口里")
	t.eq(P07EarthDiscovery.advance(r2.earth_trial, {"save_key": "slot:1", "run_key": "old000", "event_key": "run|old000", "source": "run", "kind": "run_start"})["reason"],
		P07EarthDiscovery.REASON_OTHER_RUN, "超出窗口最早一局：在途局占着，不能再开")
	var ended := P07EarthDiscovery.advance(r2.earth_trial, {"save_key": "slot:1", "run_key": r2.run_id, "event_key": "end|x", "source": "run", "kind": "run_end", "result": "lose"})
	t.eq(P07EarthDiscovery.advance(ended["next"], {"save_key": "slot:1", "run_key": run.run_id, "event_key": "run|again", "source": "run", "kind": "run_start"})["reason"],
		P07EarthDiscovery.REASON_STALE_RUN, "窗口内已结算的局：不能重开")
	run.dispose()
	r2.dispose()
