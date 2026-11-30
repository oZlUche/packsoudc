## 作者 11-30（A）：栏下那行侵蚀字删了，刻进日晷 —— 每次还没发生、落在倒计时之内的推进刻一道红刻痕（角度和指针同一把尺），
## 推进过的不再刻；快推进时下一道闪；全图了不刻、整块蒙雾；悬浮窗最后一行写精确步数。没有侵蚀什么都不画、不写
extends RefCounted

const Top := preload("res://tests/ui/test_topbar_235.gd")
const Ero := preload("res://tests/run/test_erosion.gd")


static func frame_erosion_dial(t: TestCase, root: Window) -> void:
	t.begin("11-30 · 侵蚀刻进日晷：红刻痕的角度、推进后消失、预警闪、全图、悬浮窗一句")
	var screen := Top.FakeScreen.new()
	screen.size = Top.HOST_SIZE
	root.add_child(screen)
	screen._tip = HoverTip.new()
	screen.add_child(screen._tip)
	var got := Top._host(root, screen)
	if got.is_empty():
		t.check(false, "开不了局")
		screen.queue_free()
		return
	var host: HudHost = got[0]
	var run: RunState = got[1]
	var cd = host.widget(&"countdown")
	var cdm := CountdownModule.of(run)
	if cdm == null or not cdm.has_countdown():
		t.check(false, "这一局得有倒计时")
		host.queue_free()
		screen.queue_free()
		return
	t.eq(host.widget(&"erosion"), null, "栏下没有侵蚀那行字了")
	t.eq(cd.erosion_marks().size(), 0, "这一局没有侵蚀：不刻")
	t.check(not String(cd.tip_plain()).contains("侵蚀"), "没有侵蚀：悬浮窗不提")
	# 装一个侵蚀场：第 4 点开始、每 5 点一层、提前 2 点预警
	var diff := Ero._difficulty(4, 5, 2, [])
	var m: ErosionMechanic = diff.mechanics[0]
	var f := ErosionField.new()
	f.setup(run, m)
	f.max_band = 3
	run.travel.erosion = f
	run.travel.clock.total = 0
	cd.refresh()
	var lim := cdm.limit()
	var marks: Array[float] = cd.erosion_marks()
	var want: Array[float] = []
	var at := 4
	for i in 4:
		if at <= lim:     # 难度不多扣：钟数 = 倒计时扣的数
			want.append(180.0 - 180.0 * float(at) / float(lim))
		at += 5
	t.eq(marks.size(), want.size(), "还没开始：每次推进一道（四层、落在倒计时 %d 之内的）" % lim)
	if marks.size() == want.size():
		for i in marks.size():
			t.check(absf(marks[i] - want[i]) < 0.01, "第 %d 道刻痕在 %.1f°（%.1f°）" % [i + 1, want[i], marks[i]])
	t.check(String(cd.tip_plain()).contains("侵蚀：4 步后开始，之后每 5 步再进一层"), "悬浮窗：还没开始（%s）" % cd.tip_plain())
	t.check(not cd.erosion_warning(), "离第一次还有 4 步：不闪")
	run.travel.clock.total = 2
	cd.refresh()
	t.check(cd.erosion_warning() and cd.is_processing(), "只剩 2 步：下一道刻痕闪（一直重画）")
	run.travel.clock.total = 4
	f.on_action(run.travel.clock, run.map)
	cd.refresh()
	t.eq(cd.erosion_marks().size(), maxi(0, want.size() - 1), "推进过的那道不再刻")
	t.check(String(cd.tip_plain()).contains("侵蚀第 1 层，下一层还有 5 步"), "悬浮窗：已经开始（%s）" % cd.tip_plain())
	t.check(not cd.erosion_warning() and not cd.is_processing(), "离下一层还有 5 步：不闪")
	f.eroded_bands = f.max_band
	cd.refresh()
	t.eq(cd.erosion_marks().size(), 0, "全图了：不刻")
	t.check(String(cd.tip_plain()).contains("侵蚀：全图"), "悬浮窗：全图")
	run.travel.erosion = null
	host.queue_free()
	screen.queue_free()
