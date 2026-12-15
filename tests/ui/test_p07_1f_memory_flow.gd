## P07-1F 正式流程（Godot 4.7.1，1E 的安德烈乌斯 7×6 路线，种子 38）：
## A 首次生效后战败 → 重启读盘：已发现、未加入；万神院大地页开「奉大地时在选牌处给出」→ 写盘；下一趟普通选牌给「选用」、选用生效；
##   再关掉 → 下一趟不给，发现留着；候选开关关掉：万神院不显示、出发不建状态、正常抽牌，记录不删。
## B 首次生效后撤离，结算时局外写入失败 → 盘上未发现、局内档留着 → 重启继续 → 再结算：只记一次；已结算的局内档再读被丢掉。
## C 接受了试用但没生效就战败：不解锁。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "p07_1f_memory"


## 1E 路线走到「接受了试用」：护板 (1,1)、钢圆盾 (3,1)，普通传递一场，接受。[param fight] 再打一场试用后的（首次发现）。
## 返回 {g, flow, run, found}
static func _discover(root: Window, fight: bool) -> Dictionary:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	Formal.open_temple(flow, TempLayers.EARTH)
	var run := Formal.depart(g, int(R.ROUTE["seed"]), &"", -1, TempLayers.EARTH)
	if run == null:
		return {"g": g, "flow": flow, "run": null, "found": false}
	flow.pick_spawn(int(R.ROUTE["entry"]))
	flow.step_to(int(R.ROUTE["source_node"]))
	var a: ItemInstance = R._search_for(flow, run, String(R.ROUTE["source"]))["item"]
	if a != null:
		R._place(run, a.uid, R.ROUTE["source_at"], [Vector2i(1, 1), Vector2i(2, 1)])
	Support.walk_to(flow, int(R.ROUTE["receiver_node"]), GameFlow.Screen.EVENT)
	var b: ItemInstance = R._search_for(flow, run, String(R.ROUTE["receiver"]))["item"]
	if b != null:
		var at: Vector2i = R.ROUTE["receiver_at"]
		R._place(run, b.uid, at, [at, at + Vector2i(1, 0), at + Vector2i(0, 1), at + Vector2i(1, 1)])
	R._battle(g, flow, run)
	Support.settle(flow)
	var lv := LevelModule.of(run)
	R._to_normal_pick(lv)
	var w := flow.earth_trial_offer()
	flow.earth_trial_answer(w, true)
	lv.pick(0)
	var found := false
	if fight:
		found = bool(R._battle(g, flow, run).get("earth_found", false))
		Support.settle(flow)
	return {"g": g, "flow": flow, "run": run, "found": found}


static func _fresh(f: GameFlow) -> GameFlow:
	var n := GameFlow.new(f.items, f.enemies, f.sets, MetaSave.read(f.items, f.meta_path))
	n.save_path = f.save_path
	n.meta_path = f.meta_path
	return n


static func _panel(f: GameFlow, root: Window) -> Control:
	f.faith_defs = FaithDef.load_all()
	var p = PantheonPanelScript.new()
	p.setup(f, PantheonPanelScript.VIEW)
	root.add_child(p)
	return p


static func frame_defeat_then_choose(t: TestCase, root: Window) -> void:
	t.begin("P07-1F · A 首次生效后战败 → 读盘已发现、未加入 → 万神院开 → 下一趟选牌给「选用」并生效 → 关 → 下一趟不给 → 候选开关关：照旧、记录不删")
	var d := _discover(root, true)
	var g: Node = d["g"]
	var flow: GameFlow = d["flow"]
	var run: RunState = d["run"]
	t.not_null(run, "1E 路线出发")
	if run == null:
		R._free(g)
		return
	t.check(bool(d["found"]), "试用后的实战：首次发现")
	t.eq(flow.meta.earth_share, {}, "局内发现：结算前账号不动")
	run.fail(&"test")
	flow.resume()
	t.check(flow.last_earth_found, "战败结算：记进账号")
	var disk := _fresh(flow)
	t.eq(disk.meta.earth_share, {"discovered": true, "prefer": false}, "重启读盘：已发现、默认不加入")
	t.eq(disk.meta.funds, flow.meta.funds, "盘上与内存一致（本卡不另发钱物）")
	R._free(g)
	# 万神院大地页
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	f2.settings.earth_trial = true
	var p = _panel(f2, root)
	t.check(p.memory_open(), "候选开关开、已发现：大地页给这一行")
	var chip: Button = p.find_child("Join", true, false)
	t.not_null(chip, "「奉大地时在选牌处给出」开关")
	if chip != null:
		t.check(not chip.button_pressed, "默认不加入")
		chip.pressed.emit()
	t.eq(f2.meta.earth_share, {"discovered": true, "prefer": true}, "开了")
	t.eq(_fresh(f2).meta.earth_share, {"discovered": true, "prefer": true}, "写进盘")
	chip = p.find_child("Join", true, false)
	t.check(chip != null and chip.button_pressed, "刷新后按下着")
	p.queue_free()
	# 下一趟：普通选牌给「选用」
	Formal.open_temple(f2, TempLayers.EARTH)
	var r2 := Formal.depart(g2, 52, &"", -1, TempLayers.EARTH)
	t.not_null(r2, "下一趟奉大地出发")
	if r2 != null:
		t.eq([r2.earth_trial.get("discovered", false), r2.earth_pref.get("prefer", false)], [true, true], "开局快照：已发现、开着偏好")
		var lv := LevelModule.of(r2)
		R._to_normal_pick(lv)
		var map = g2.base()
		t.check(map.show_level_pick() or map.level_pick_open(), "普通选牌打开")
		var box: EarthTrialBox = map.earth_trial_box()
		t.not_null(box, "附「选用」")
		if box != null:
			var title: Label = box.find_child("TrialTitle", true, false)
			t.eq(title.text if title != null else "", UiText.t("share.again_title"), "标题：选用【分担防护】")
			box.answer(true)
		t.check(P07EarthMemory.joined(r2) and P07EarthTrial.active(r2), "选用：本趟生效，不用再从头试一次")
		map.level_pick_panel().choose(0)
		map.close_level_pick()
		r2.force_extract()
		f2.resume()
		t.eq(_fresh(f2).meta.earth_share, {"discovered": true, "prefer": true}, "撤离：发现与偏好都留着")
	# 关掉 → 下一趟不给
	t.check(f2.earth_memory_prefer(false), "关掉")
	var r3 := Formal.depart(g2, 53, &"", -1, TempLayers.EARTH)
	if r3 != null:
		t.eq([r3.earth_trial.get("discovered", false), r3.earth_pref], [true, {}], "关了：发现留着，没有偏好快照")
		var lv3 := LevelModule.of(r3)
		R._to_normal_pick(lv3)
		t.eq(f2.earth_trial_offer(), "", "下一趟不再推荐")
		r3.force_extract()
		f2.resume()
	# 候选开关关掉
	f2.settings.earth_trial = false
	t.check(not f2.earth_memory_open(), "候选开关关：万神院不显示")
	var r4 := Formal.depart(g2, 54, &"", -1, TempLayers.EARTH)
	if r4 != null:
		t.check(r4.earth_trial.is_empty() and r4.earth_pref.is_empty(), "候选开关关：出发不建状态（正常抽牌）")
		r4.force_extract()
		f2.resume()
	t.eq(_fresh(f2).meta.earth_share, {"discovered": true, "prefer": false}, "记录不删")
	R._free(g2)
	Support.cleanup(PREFIX)


static func frame_extract_write_fail(t: TestCase, root: Window) -> void:
	t.begin("P07-1F · B 首次生效后撤离，局外写入失败 → 盘上未发现、局内档留着 → 重启继续再结算：只记一次；已结算的局内档再读被丢掉")
	var d := _discover(root, true)
	var g: Node = d["g"]
	var flow: GameFlow = d["flow"]
	var run: RunState = d["run"]
	if run == null:
		t.check(false, "1E 路线出发")
		R._free(g)
		return
	t.check(bool(d["found"]), "首次发现")
	t.check(flow.save(), "局内存档")
	var run_id := run.run_id
	var stale := FileAccess.get_file_as_string(flow.save_path)
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(flow.meta_path))
	t.eq(DirAccess.make_dir_absolute(tmp), OK, "用同名目录挡住局外写入")
	run.force_extract()
	flow.resume()
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	var disk := _fresh(flow)
	t.eq(disk.meta.earth_share, {}, "写失败：盘上未发现")
	t.check(not disk.meta.settled_runs.has(run_id), "盘上没结算这一局")
	t.check(disk.has_save(), "局内档留着，可重试")
	R._free(g)
	var g2 := Formal.game(root, PREFIX, true)
	var f2: GameFlow = g2.flow
	f2.settings.earth_trial = true
	t.check(f2.continue_run(), "重启继续同一局")
	if f2.run != null:
		t.eq([f2.run.run_id, f2.run.earth_trial.get("discovered", false)], [run_id, true], "快照还记着本局发现")
		f2.run.force_extract()
		f2.resume()
		t.check(f2.last_earth_found, "再结算：记进账号")
	var after := _fresh(f2)
	t.eq(after.meta.earth_share, {"discovered": true, "prefer": false}, "盘上：已发现一次")
	t.check(after.meta.settled_runs.has(run_id), "这一局记为已结算")
	# 过期的局内档放回去：继续时按已结算丢掉，账号不变
	var fw := FileAccess.open(f2.save_path, FileAccess.WRITE)
	fw.store_string(stale)
	fw.close()
	var g3 := Formal.game(root, PREFIX, true)
	var f3: GameFlow = g3.flow
	f3.settings.earth_trial = true
	t.check(not f3.continue_run(), "过期的局内档：不能继续")
	t.eq(_fresh(f3).meta.earth_share, {"discovered": true, "prefer": false}, "账号不变")
	R._free(g2)
	R._free(g3)
	Support.cleanup(PREFIX)


static func frame_accept_unused_defeat(t: TestCase, root: Window) -> void:
	t.begin("P07-1F · C 接受了试用但没生效就战败：不解锁，读盘照旧未发现")
	var d := _discover(root, false)
	var g: Node = d["g"]
	var flow: GameFlow = d["flow"]
	var run: RunState = d["run"]
	if run == null:
		t.check(false, "1E 路线出发")
		R._free(g)
		return
	t.check(P07EarthTrial.active(run), "接受了试用")
	run.fail(&"test")
	flow.resume()
	t.check(not flow.last_earth_found, "结算：不记")
	t.eq(_fresh(flow).meta.earth_share, {}, "读盘：未发现")
	R._free(g)
	Support.cleanup(PREFIX)
