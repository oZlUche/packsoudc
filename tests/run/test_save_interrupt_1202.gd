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
	f.meta.departed_run = MetaState.NO_RUN     # 和「新的游戏」开出来的新档一样
	f.save_meta()
	var before := FileAccess.get_file_as_string(f.meta_path)     # 出发前的局外（扣款前）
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
	t.check(g.continue_run(), "「继续」接回这一局")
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
	t.check(not h.continue_run(), "这一局作废，不接回")
	t.check(not RunSave.exists(h.save_path), "作废的局内档删了")
	t.eq(h.meta.funds, 731, "局外还是 731（不会两边都有这 30）")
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
		var font := UiPalette.cjk_font()
		for line in lines:
			t.check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.sz(StatsStrip.PAPER_SUB_SIZE)).x <= strip._paper_room(),
				"「%s」每行都放得下：%s" % [text, line])
		t.eq("".join(lines).replace(" ", ""), text.replace(" · ", "").replace(" ", ""), "「%s」数字一个不少" % text)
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
