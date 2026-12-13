## 测试报告 2026-12-02（v10.46 云测）两处会丢进度的中断窗口：
##
## - P1 存档位：主文件在两次改名之间断电不见了、只剩上一份（`.prev`，可能还有没改名的 `.tmp`）——
##   存档位列表、读档、「新的游戏」挑空位都和读档同一套判断，这一位不算空位、读得回来，新游戏不会把它删掉；
## - P1 出发：带金币出征、第一次移动前退出 —— 出发成功这一刻就写局内档；局内档写了、局外还没写时断掉，
##   这一局作废、局外照旧（不会两边都有这笔钱）
extends RefCounted

const FlowSupport := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const SLOT_ROOT := "user://test_1202_slots"


static func _wipe(slots: SaveSlots) -> void:
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)


static func run_slot_prev_only(t: TestCase) -> void:
	t.begin("12-02 P1 · 只剩上一份的存档位：不算空位、摘要有档、读得回 731 金币；「新的游戏」挑真正的空位，不删它")
	var c = NodeScreens._content()
	var slots := SaveSlots.new(SLOT_ROOT)
	_wipe(slots)
	slots.ensure_dir(1)
	var m := MetaState.new()
	m.funds = 731
	MetaSave.write(m, slots.meta_path(1))
	MetaSave.write(m, slots.meta_path(1))     # 存过两次：有上一份
	# 两次改名之间断电：主文件改名成了 .prev，新的那份还是没改名的 .tmp
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AtomicFile.prev_path(slots.meta_path(1))))
	DirAccess.rename_absolute(ProjectSettings.globalize_path(slots.meta_path(1)), ProjectSettings.globalize_path(AtomicFile.prev_path(slots.meta_path(1))))
	var tmp := FileAccess.open(AtomicFile.tmp_path(slots.meta_path(1)), FileAccess.WRITE)
	tmp.store_string(MetaSave.to_text(m))
	tmp.close()
	t.check(not FileAccess.file_exists(slots.meta_path(1)), "前提：主文件不在")
	t.check(slots.exists(1), "只剩上一份也算有档")
	t.eq(slots.first_empty(), 2, "空位从第 2 位起")
	t.check(bool(slots.summary(1, c.items)["exists"]), "读取存档屏那一行：有档")
	var f := FlowSupport.flow(c, "s1202")
	f.slots = slots
	f.use_slot(2)
	t.check(f.load_slot(1), "读第 1 位：读得回来")
	t.eq(f.meta.funds, 731, "是上一份的 731 金币")
	f.use_slot(2)
	f.start_new_game()
	t.check(f.slot != 1, "「新的游戏」开在别的空位（第 %d 位）" % f.slot)
	t.check(AtomicFile.exists(slots.meta_path(1)), "第 1 位的上一份还在")
	_wipe(slots)
	FlowSupport.cleanup("s1202")


static func run_departure_checkpoint(t: TestCase) -> void:
	t.begin("12-02 P1 · 带 30 金币出发：出发这一刻就有局内档，退出重进「继续」接回这一局（局外 701、钱包 30）；局内档写了局外没写时作废，局外还是 731")
	var c = NodeScreens._content()
	var f := FlowSupport.flow(c, "d1202")
	f.meta.funds = 731
	var legacy := f.meta.to_dict()
	legacy.erase("departed_run")
	var before := JSON.stringify(legacy)
	t.eq(AtomicFile.write(f.meta_path, before), OK, "写入升级前的局外档")
	f.meta = MetaSave.read(c.items, f.meta_path)
	var run := f.begin(c.chapter, NodeScreens._kit(c), 1202, [] as Array[int], null, [], null, &"", 0, -1, 30)
	t.not_null(run, "开得了局")
	if run == null:
		FlowSupport.cleanup("d1202")
		return
	t.check(RunSave.exists(f.save_path), "出发这一刻就有局内档（不用等第一次进点）")
	t.eq(f.meta.departed_run, run.run_id, "局外记下了出发的这一局")
	# 第一次移动前直接结束进程：换一个持有方从硬盘读回来
	var g := FlowSupport.flow(c, "d1202", 10000.0, null, true)
	g.meta = MetaSave.read(c.items, g.meta_path)
	t.eq(g.meta.funds, 701, "局外已扣到 701")
	t.check(g.continue_game(), "「继续」接回这一局")
	if g.run != null:
		t.eq(g.run.wallet.balance, 30, "钱包里 30")
		t.eq(g.run.run_id, run.run_id, "是原来那一局")
	# 局内档写了、局外还没写就断掉：局外是出发前那份（731，记的是别的局）
	var h := FlowSupport.flow(c, "d1202", 10000.0, null, true)
	var raw := FileAccess.open(h.meta_path, FileAccess.WRITE)
	raw.store_string(before)
	raw.close()
	h.meta = MetaSave.read(c.items, h.meta_path)
	t.eq(h.meta.funds, 731, "前提：局外还没扣")
	t.check(not h.continue_game(), "这一局作废，不接回")
	t.check(not RunSave.exists(h.save_path), "作废的局内档删了")
	t.eq(h.meta.funds, 731, "局外还是 731（不会两边都有这 30）")
	# 旧版进行中的局，两份都没有新标记，钱包已经扣过。
	legacy["funds"] = 701
	var old_run := run.to_dict()
	old_run.erase("departed")
	t.eq(AtomicFile.write(h.meta_path, JSON.stringify(legacy)), OK, "旧版局外")
	t.eq(AtomicFile.write(h.save_path, JSON.stringify(old_run)), OK, "旧版局内")
	h.meta = MetaSave.read(c.items, h.meta_path)
	t.check(h.continue_game(), "旧版局仍可继续")
	if h.run != null:
		t.eq(h.run.run_id, run.run_id, "旧局标识保持")
		t.eq(h.run.wallet.balance, 30, "旧局钱包保持")
	for flow in [f, g, h]:
		if flow.run != null:
			flow.run.dispose()
	t.eq(h.meta.funds, 701, "旧局不重复扣款")
	FlowSupport.cleanup("d1202")


static func run_stamina_sub_lines(t: TestCase) -> void:
	t.begin("12-02 P2 · 配装页耐力纸签：「耗 · 回」一行放不下就拆两行，每行都放得下，签跟着变高；放得下的不拆")
	var strip := StatsStrip.new()
	strip.set_kinds([StatsStrip.STAMINA] as Array[StringName])
	var base_h := strip.strip_height()
	for text in ["耗 6.7 · 回 12.0", "−6.7 · +12.0", "耗 16.7 · 回 112.0"]:
		strip._blocks[StatsStrip.STAMINA]["sub"] = text
		strip._relayout()
		var lines := strip.sub_lines(StatsStrip.STAMINA)
		var bold := bool(strip._blocks[StatsStrip.STAMINA]["sub_bold"])
		var size := UiTheme.sz(StatsStrip.PAPER_SUB_SIZE)
		var width := StatsStrip.text_font(text, bold).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		t.eq(lines.size(), 1 if width <= strip._paper_room() else 2, "按实际绘制字体判断是否拆行")
		for line in lines:
			var font := StatsStrip.text_font(line, bold)
			t.check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= strip._paper_room(),
				"「%s」每行都放得下：%s" % [text, line])
		t.eq(" · ".join(lines), text, "「%s」数字、符号和顺序不变" % text)
		if lines.size() > 1:
			t.check(strip.strip_height() > base_h and strip.tag_rect(StatsStrip.STAMINA).size.y > 70.0, "拆行后签变高")
	strip._blocks[StatsStrip.STAMINA]["sub"] = "DPS"
	strip._relayout()
	t.eq(strip.sub_lines(StatsStrip.STAMINA).size(), 1, "放得下的不拆")
	t.eq(strip.strip_height(), base_h, "高度不变")
	strip.free()


static func run_boot_slice_settings(t: TestCase) -> void:
	t.begin("12-02 P3 · 启动屏按这一档读设置：切片读切片自己的设置文件（和进游戏后同一份），正式版读正式版的")
	var boot = load("res://ui/boot.gd")
	t.eq(boot.settings_file(true), SliceProfile.SETTINGS, "切片：user://slice/settings.json")
	t.eq(boot.settings_file(false), GameSettings.DEFAULT_PATH, "正式版：user://settings.json")
	t.eq(SliceProfile.settings_path(SliceProfile.SLICE, GameSettings.DEFAULT_PATH), boot.settings_file(true), "和进游戏后读的同一份")
	var path := "user://test_1202_boot_settings.json"
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify({"language": "en"}))
	f.close()
	t.eq(boot.read_lang(path), "en", "读出这一份的语言")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func frame_departure_write_failure(t: TestCase, root: Window) -> void:
	t.begin("12-02 出征页：局内或局外写入失败可重试，重启后余额与可继续局一致")
	var game = load("res://ui/game/game.tscn").instantiate()
	var paths := FlowSupport.paths("departure_ui")
	FlowSupport.cleanup("departure_ui")
	game.save_path = paths.run
	game.meta_path = paths.meta
	root.add_child(game)
	var flow: GameFlow = game.flow
	for chapter in flow.chapters:
		if chapter.grants_unlock != &"":
			flow.meta.grant_unlock(chapter.grants_unlock)
	flow.meta.funds = 731
	flow.new_run()
	var setup = game.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.choose_scale(&"")
	setup.set_run_seed(1)
	setup.set_carry_funds(30)
	for path in [flow.save_path, flow.meta_path]:
		var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(path))
		t.eq(DirAccess.make_dir_absolute(tmp), OK, "用同名目录阻止临时文件写入")
		t.check(not FlowSupport.depart(setup), "写入失败留在出征页")
		t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
		t.is_null(flow.run, "未发布这一局")
		t.eq(flow.meta.funds, 731, "当前仓库可重试")
		var fresh := GameFlow.new(flow.items, flow.enemies, flow.sets, MetaSave.read(flow.items, flow.meta_path))
		fresh.save_path = flow.save_path
		t.eq(fresh.meta.funds, 731, "重启仓库仍有 731")
		t.eq(fresh.has_save(), path == flow.meta_path, "只有第二次写入失败留下待核对的局内档")
		t.check(not fresh.continue_game(), "没有可继续的新局")
	t.check(FlowSupport.depart(setup), "修复写入后原页重试成功")
	if flow.run != null:
		var fresh := GameFlow.new(flow.items, flow.enemies, flow.sets, MetaSave.read(flow.items, flow.meta_path))
		fresh.save_path = flow.save_path
		t.eq(fresh.meta.funds, 701, "重启仓库 701")
		t.check(fresh.continue_game(), "主菜单继续")
		if fresh.run != null:
			t.eq(fresh.run.run_id, flow.run.run_id, "继续同一局")
			t.eq(fresh.run.wallet.balance, 30, "随身 30")
			fresh.run.dispose()
	game.queue_free()
	FlowSupport.cleanup("departure_ui")


static func run_paper_main_fits(t: TestCase) -> void:
	t.begin("12-02 复测 · 纸签大字（英文「Very high」）放不下就缩字号，不裁字；放得下的照设置字号")
	var font := UiPalette.cjk_font_bold()
	var room := 94.0
	for text in ["Very high", "极高", "Medium"]:
		var n := StatsStrip.paper_size(font, text, 30, room)
		t.check(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x <= room, "「%s」%d 号放得下" % [text, n])
	t.eq(StatsStrip.paper_size(font, "中", 20, room), UiTheme.sz(20), "短字照设置字号")
