## QA-Action-Ledger#ten-write 界面（Codex save-feedback）：确已放回原样时就地一句「保存失败，本次操作未生效。请重试。」，
## 页面和按键都在、焦点回原来那个键、连续失败还是这一句、不自动重试，成功了这一页就换掉（中英）。
## 探头：地图整页重建，新的探头块选回原来的点数、写这一句、「确认」可按且焦点在它（probe-focus）；撤去挡写后按「确认」才付。
## 趁乱脱身：战前屏原页不动，键重新可按、写这一句、焦点在它；撤去挡写后再按才判。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const TF := preload("res://tests/ui/test_p07_andreus_ten_flow.gd")
const TT := preload("res://tests/run/test_p07_andreus_ten.gd")
const W := preload("res://tests/run/test_qa_ten_write.gd")
const Flow := preload("res://tests/ui/test_p07_encounter_actions_flow.gd")

const LINE := {"zh": "保存失败，本次操作未生效。请重试。", "en": "Save failed. The action didn't take effect. Please try again."}


## 出发时欠着的选牌先选掉（不然地图一重建就先弹选牌，探头块按裁定不抢弹窗的焦点）；选完再持一次十牌，收起这一屏的选牌
static func _settle(g: Node) -> void:
	var run: RunState = g.flow.run
	var lv := LevelModule.of(run)
	var guard := 0
	while lv != null and lv.pending() > 0 and guard < 12 and lv.pick(0) != &"":
		guard += 1
	TT._hold(run, TF.CARDS)
	var map = g.base()
	if map != null and map.has_method("_drop_level_pick"):
		map._drop_level_pick()
		map.refresh()


## 上一次跑挂在挡写之后（没撤掉）：先撤，免得出发就写不了档、连累同前缀的套件
static func _unstale() -> void:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(String(Support.paths(Flow.PREFIX)["run"])))
	if DirAccess.dir_exists_absolute(tmp):
		DirAccess.remove_absolute(tmp)


static func frame_probe_save(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger · L1-18 探头写档失败：地图重建，探头块选回原点数、写一句、焦点在「确认」；再失败同一句；撤去后确认才付（中英）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		_unstale()
		var got := TF._beside(root, true)
		t.check(not got.is_empty(), "%s：出发、站到目标旁边" % lang)
		if got.is_empty():
			continue
		UiText.lang = lang
		var g: Node = got[0]
		var flow: GameFlow = g.flow
		var tid := (got[3] as MapNode).id
		_settle(g)
		var map = g.base()
		map.refresh()
		var box: P07AndreusTenProbe = map.probe_box()
		if box == null or box.row_of(tid).is_empty():
			t.check(false, "%s：底部有探头块和目标一行" % lang)
			R._free(g)
			continue
		t.check(flow.save(), "%s：先存一次" % lang)
		var clock0 := flow.run.travel.clock.total
		var row := box.row_of(tid)
		t.eq((row["note"] as Label).visible, false, "%s：平时没有这一句" % lang)
		(row["keys"][1] as Button).pressed.emit()
		var tmp := W._block(t, flow)
		(row["ok"] as Button).pressed.emit()
		var map2 = g.base()
		t.check(map2 != map, "%s：地图整页重建" % lang)
		box = map2.probe_box() if map2 != null else null
		row = box.row_of(tid) if box != null else {}
		t.check(not row.is_empty(), "%s：新地图上探头块还在" % lang)
		if row.is_empty():
			W._unblock(t, tmp)
			R._free(g)
			continue
		var note := row["note"] as Label
		var ok := row["ok"] as Button
		t.eq([note.visible, note.text], [true, LINE[lang]], "%s：就地一句" % lang)
		t.eq([PickKey.is_on(row["keys"][1]), ok.disabled, ok.has_focus()], [true, false, true], "%s：选回「付 2」、确认可按、焦点在确认（probe-focus）" % lang)
		t.eq([flow.run.travel.clock.total, P07AndreusTen.probe_paid(flow.run, flow.run.map.get_node(tid))], [clock0, 0], "%s：没付" % lang)
		ok.pressed.emit()
		var map3 = g.base()
		box = map3.probe_box() if map3 != null else null
		row = box.row_of(tid) if box != null else {}
		t.eq([map3 != map2, (row["note"] as Label).text if not row.is_empty() else "", (row["ok"] as Button).disabled if not row.is_empty() else true,
			(row["ok"] as Button).has_focus() if not row.is_empty() else false], [true, LINE[lang], false, true], "%s：再失败：同一句、确认仍可按、焦点仍在它" % lang)
		t.eq(flow.run.travel.clock.total, clock0, "%s：仍没付" % lang)
		W._unblock(t, tmp)
		if not row.is_empty():
			(row["ok"] as Button).pressed.emit()
		t.eq([flow.run.travel.clock.total - clock0, P07AndreusTen.probe_paid(flow.run, flow.run.map.get_node(tid))], [2, 2], "%s：撤去后确认：付了 2" % lang)
		g.base().refresh()
		box = g.base().probe_box()
		var done := box.find_child("Done", true, false) as Label if box != null else null
		var left_note := box.find_child("SaveNote", true, false) as Label if box != null else null
		t.eq([done.text if done != null else "", left_note.visible if left_note != null else false],
			[("已探 2" if lang == "zh" else "Peeked 2"), false], "%s：付成了只写「已探」，那一句不在" % lang)
		R._free(g)
	UiText.lang = was


static func frame_chaos_save(t: TestCase, root: Window) -> void:
	t.begin("QA-Action-Ledger · L1-18 趁乱脱身写档失败：原页不动，键重新可按、写一句、焦点在它；再失败同一句；撤去后再按才判（中英）")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		_unstale()
		var got := TF._beside(root, true)
		t.check(not got.is_empty(), "%s：出发、站到目标旁边" % lang)
		if got.is_empty():
			continue
		UiText.lang = lang
		var g: Node = got[0]
		var flow: GameFlow = g.flow
		var tgt: MapNode = got[3]
		t.check(Support.walk_to(flow, tgt.id, GameFlow.Screen.PREBATTLE), "%s：走进目标" % lang)
		var pre = g.overlay()
		var res: Dictionary = pre.steal_try() if pre != null else {}
		var pick: P07TheftSettlementPick = pre.steal_pick() if pre != null else null
		if not bool(res.get("hit", false)) or pick == null or pick.tiles().is_empty():
			t.check(false, "%s：偷中、弹选物" % lang)
			R._free(g)
			continue
		pick.tiles()[0].pressed.emit()
		flow.take_all_loot()
		pre = g.overlay()
		var key: Button = pre.chaos_button() if pre != null else null
		if key == null or key.disabled:
			t.check(false, "%s：回原页、「趁乱脱身」可按" % lang)
			R._free(g)
			continue
		var note: Label = pre.save_note()
		t.eq(note.is_visible_in_tree(), false, "%s：平时没有这一句" % lang)
		t.check(flow.save(), "%s：先存一次" % lang)
		var before := W._chaos_state(flow)
		var tmp := W._block(t, flow)
		var r: Dictionary = pre.chaos_try()
		t.eq([bool(r.get("ok", false)), String(r.get("why", ""))], [false, P07AndreusTen.X_SAVE], "%s：没判" % lang)
		t.eq([g.overlay() == pre, W._chaos_state(flow) == before], [true, true], "%s：原页、原样" % lang)
		t.eq([note.is_visible_in_tree(), note.text, key.disabled, key.has_focus()], [true, LINE[lang], false, true], "%s：便条上一句、键可按、焦点在它" % lang)
		var r2: Dictionary = pre.chaos_try()
		t.eq([String(r2.get("why", "")), note.text, key.disabled, key.has_focus(), W._chaos_state(flow) == before],
			[P07AndreusTen.X_SAVE, LINE[lang], false, true, true], "%s：再失败：同一句、仍可按、仍原样" % lang)
		W._unblock(t, tmp)
		var r3: Dictionary = pre.chaos_try()
		t.eq([bool(r3.get("ok", false)), int(r3.get("roll", -1)), bool(r3.get("replay", false))], [true, int(r.get("roll", -2)), false], "%s：撤去后再按：同一掷，判了一次" % lang)
		t.check(flow.screen != GameFlow.Screen.PREBATTLE, "%s：这一页换掉了（留点回地图或开战）" % lang)
		R._free(g)
	UiText.lang = was
