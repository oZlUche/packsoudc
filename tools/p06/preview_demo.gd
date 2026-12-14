## P06-0 演示：只读结算去向预览的首演（甲从匣中托付、乙留匣、丙遗失行囊候选），写可重放样本并截图。原型，不进正式界面。
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p06/preview_demo.gd -- <输出目录（绝对路径）>
## 输出：preview.json（输入：种子、章节、各件编号、模拟输入；输出：战败 / 撤离 / 裸败 / 丙取回后撤离 / 丙取回后再败五份预览），
## p06_preview_<场景>.png（每份一张：已保住 / 已带出 / 可追索 / 已损失 / 不结算 五栏，模拟的行标出来）
extends CliTool

const T := preload("res://tests/run/test_p06_preview.gd")
const COLS: Array[String] = [SettlePreview.KEPT, SettlePreview.CARRIED, SettlePreview.RECOVERABLE, SettlePreview.LOST, SettlePreview.SKIPPED]

var _out := ""
var _shots: Array = []     # [名, 预览]
var _i := 0
var _frames := 0
var _panel: Control = null


func run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir()
	DirAccess.make_dir_recursive_absolute(_out)
	UiText.lang = "zh"
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	var s := T._start()
	var st := T._stage(s) if s != null else {}
	if st.is_empty():
		printerr("摆不出首演")
		finish(1)
		return
	var sim := T._sim(st)
	var before := RunSave.to_text(s)
	var lose := SettlePreview.preview(s, &"defeated", sim)
	var win := SettlePreview.preview(s, &"extracted", sim)
	var bare := SettlePreview.preview(s, &"defeated")
	var same := RunSave.to_text(s) == before
	var kept := s.board.get_item(st["c"]).to_dict()
	var names := {"a": "甲", "b": "乙", "c": "丙", "box": "匣"}
	var cast := {}
	for k in names:
		var it := s.board.get_item(st[k]) if s.board.has_item(st[k]) else SafeModule.of(s).inventory.get_item(st[k])
		cast[names[k]] = {"uid": int(st[k]), "def": String(it.def.id)}
	var seed_value := s.run_seed
	s.dispose()
	# QA-P06-Preview：零保护对照 —— 同一组物品停在交出前（不托付、不开匣、不设候选），逐件对照真实战败结算
	var z := T._start()
	var zst := T._stage(z, false) if z != null else {}
	var zero := SettlePreview.preview(z, &"defeated") if not zst.is_empty() else {}
	var zero_save := RunSave.to_text(z) if z != null else ""
	var zero_real := {}
	if z != null and not zst.is_empty():
		var est := RunResult.estimate(z, false)
		for uid in est.destinations:
			zero_real[str(uid)] = est.destinations[uid]
	if z != null:
		z.dispose()
	var zf := FileAccess.open(_out.path_join("zero_save.json"), FileAccess.WRITE)
	zf.store_string(zero_save)
	zf.close()
	var s2 := T._start(T.SEED + 1)
	var back := ItemInstance.from_dict(kept, s2.items)
	s2.board.try_add(back, true)
	var sim2 := {"lost_pool": sim["lost_pool"], "old_record": {"uid": int(lose["lost_bag"]), "state": "retrieved"}}
	var win2 := SettlePreview.preview(s2, &"extracted", sim2)
	var lose2 := SettlePreview.preview(s2, &"defeated", sim2)
	s2.dispose()
	_shots = [["defeated", "战败 · 托付 + 匣 + 遗失行囊", lose], ["extracted", "成功撤离（同一组物品）", win], ["entrust_only", "仅托付（不设匣、不给遗失名单）", bare], ["zero", "零保护（不托付、不开匣、不设候选）", zero],
		["second_extracted", "丙取回后 · 撤离", win2], ["second_defeated", "丙取回后 · 再败", lose2]]
	var sample := {"version": Engine.get_version_info().get("string", ""), "chapter": "free_mode", "seed": seed_value, "second_seed": T.SEED + 1,
		"cast": cast, "sim": sim, "sim_second": sim2, "unchanged_after_preview": same, "previews": {},
		"zero_real_destinations": zero_real, "zero_save": "zero_save.json"}
	for sh in _shots:
		sample["previews"][sh[0]] = sh[2]
	var f := FileAccess.open(_out.path_join("preview.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(sample, "  ", true))
	f.close()
	print("SAMPLE unchanged=%s defeated=%s" % [same, str(lose["totals"])])


func tick(_delta: float) -> bool:
	_frames += 1
	if _shots.is_empty():
		return false
	if _frames % 6 == 1:
		if _i >= _shots.size():
			finish(0)
			return true
		if _panel != null:
			_panel.queue_free()
		_panel = _build(String(_shots[_i][1]), _shots[_i][2])
		root.add_child(_panel)
	elif _frames % 6 == 5:
		var path := _out.path_join("p06_preview_%s.png" % _shots[_i][0])
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _build(title: String, p: Dictionary) -> Control:
	var bg := PanelContainer.new()
	bg.size = Vector2(root.size)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	bg.add_child(box)
	var head := Label.new()
	head.text = "P06-0 结算去向预览（原型，只读）· %s" % title
	head.add_theme_font_size_override("font_size", 30)
	box.add_child(head)
	for note in p["sim"]:
		var l := Label.new()
		l.text = "模拟输入：" + String(note)
		l.modulate = Color(1.0, 0.85, 0.5)
		box.add_child(l)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 24)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(cols)
	for cat in COLS:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var h := Label.new()
		h.text = "%s（%d）" % [SettlePreview.cat_text(cat), int(p["totals"].get(cat, 0))]
		h.add_theme_font_size_override("font_size", 24)
		col.add_child(h)
		for r in p["rows"]:
			if String(r["cat"]) != cat:
				continue
			var l := Label.new()
			l.text = "#%d %s ×%d · %s%s" % [int(r["uid"]), r["name"], int(r["n"]), SettlePreview.why_text(String(r["why"])), "（模拟）" if bool(r["sim"]) else ""]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(l)
		cols.add_child(col)
	return bg
