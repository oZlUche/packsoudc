## MOD-264 宝箱长按、松手回退与离开资格（[Mod264Config] [Mod264Hold] [Mod264Run]）：原 LockHold 状态机 + 本局真实宝箱点与原开箱入口
## （NodeEvents.open_chest）；低帧率、大步长跨终点、松手回退再按、回退归零、零回退、两路输入与重复按键、离开重开、提示关不跳过。
extends RefCounted


static func _near(a: float, b: float) -> bool:
	return absf(a - b) < 0.0001


static func _counter() -> Dictionary:
	return {"n": 0}


static func _opener(box: Dictionary) -> Callable:
	return func(_n: MapNode) -> bool:
		box["n"] = int(box["n"]) + 1
		return true


## 一局 free_mode 种子 7，第一个搜索点改成宝箱点（原 ChestPlacer 定稀有度）
static func _chest_run() -> Dictionary:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	run.meta = MetaState.new()
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"search" and not n.content.has("search_finds"):
			n.type = &"chest"
			ChestPlacer.roll_one(n, run.events.chest_rules(), &"")
			return {"run": run, "node": n}
	return {"run": run, "node": null}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-264 · 开关：缺省开，关 / 非布尔只停提示，未知键留着，存读")
	t.eq(Mod264Config.from({}).why(), "", "缺省开")
	t.eq(Mod264Config.from({"chest.hold_hint": false}).why(), "off", "关")
	t.eq(Mod264Config.from({"chest.hold_hint": "1"}).why(), "invalid", "非布尔")
	t.eq(Mod264Config.from({"chest.hold_hint": true, "q": 1}).unknown, {"q": 1}, "未知键留着")
	t.eq(Mod264Run.restore(Mod264Run.save(Mod264Config.from({"chest.hold_hint": false}))).why(), "off", "存读")
	t.eq(Mod264Run.restore({}).why(), "", "旧档：开")


static func run_basic(t: TestCase) -> void:
	t.begin("MOD-264 · 按住 0.5 秒 → 松手二倍速回退 0.1 秒 → 再按接着走 → 走满：信号一次、原开箱入口一次；按着不能走，回退中能走；开了之后再按再推都不理")
	var box := _counter()
	var h := Mod264Hold.new(1.0, 2.0, null, _opener(box))
	t.check(h.press(), "按下")
	h.step(0.5)
	t.eq([String(h.look()["state"]), _near(h.hold.progress, 0.5), h.can_leave()], ["holding", true, false], "按着 0.5：一半，不能走")
	t.check(not h.leave(), "按着走不了")
	h.release()
	h.step(0.1)
	t.eq([String(h.look()["state"]), _near(h.hold.progress, 0.3), h.can_leave()], ["releasing", true, true], "松手 0.1 秒回退到 0.3，能走")
	h.press()
	t.eq(h.step(0.69), false, "再按：接着走（0.3 + 0.69 还差一点）")
	t.check(h.step(0.02), "再推 0.02：走满")
	t.eq([int(h.look()["signals"]), int(h.look()["handed"]), int(box["n"]), h.look()["open_result"]], [1, 1, 1, true], "信号一次、交回一次、原入口调一次")
	t.eq([h.press(), h.step(1.0), h.release(), h.can_leave()], [false, false, false, false], "开了之后：再按、再推、松手都不理；也不能走（在开）")
	t.eq(int(box["n"]), 1, "原入口还是一次")
	t.eq(h.check(), [], "对账无错")


static func run_framerate(t: TestCase) -> void:
	t.begin("MOD-264 · 低帧率与大步长：60 帧 / 4 帧 / 一步 5 秒都只开一次；走满那一下多出来的时间被原 advance 丢掉（记 overshoot）")
	for frame in [1.0 / 60.0, 0.3, 5.0]:
		var box := _counter()
		var h := Mod264Hold.new(1.0, 2.0, null, _opener(box))
		h.press()
		var at := h.run_for(6.0, frame)
		var expect := ceili(1.0 / frame - 0.0001) - 1
		t.eq([at, int(h.look()["signals"]), int(box["n"])], [expect, 1, 1], "帧长 %.3f：第 %d 帧走满，开一次" % [frame, expect])
		t.check(_near(float(h.look()["overshoot"]), frame * (expect + 1) - 1.0), "多出 %.3f 秒" % float(h.look()["overshoot"]))
		t.eq(h.check(), [], "对账无错")


static func run_decay(t: TestCase) -> void:
	t.begin("MOD-264 · 回退归零与零回退：松手回退到 0 回到没按；回退倍速 0 一松手立刻归零；回 0 后再按从头走满要整 1 秒")
	var h := Mod264Hold.new(1.0, 2.0)
	h.press()
	h.step(0.4)
	h.release()
	h.step(0.25)
	t.eq([String(h.look()["state"]), _near(h.hold.progress, 0.0)], ["idle", true], "0.4 按二倍速 0.2 秒就回完（多推的不算）")
	h.press()
	t.eq(h.run_for(0.99, 0.01), -1, "从头：0.99 秒不够")
	t.check(h.step(0.02), "再推一下（过 1 秒）走满")
	var z := Mod264Hold.new(1.0, 0.0)
	z.press()
	z.step(0.9)
	z.release()
	t.eq([String(z.look()["state"]), _near(z.hold.progress, 0.0), z.can_leave()], ["idle", true, true], "零回退：一松手归零")


static func run_inputs(t: TestCase) -> void:
	t.begin("MOD-264 · 两路输入与重复按键：鼠标、确认键都按，连按几下 —— 还是一次按住；只松一路不算松；两路都松了才回退")
	var h := Mod264Hold.new(1.0, 2.0)
	t.eq([h.press(false), h.press(false), h.press(true)], [true, false, false], "第一下改状态，重复按不再改")
	h.step(0.3)
	t.eq([h.release(false), String(h.look()["state"])], [false, "holding"], "松开鼠标：确认键还按着，照走")
	h.step(0.3)
	t.check(_near(h.hold.progress, 0.6), "继续走到 0.6")
	t.eq([h.release(true), String(h.look()["state"])], [true, "releasing"], "确认键也松了：回退")
	t.eq(h.release(true), false, "再松一次：不理")


static func run_leave(t: TestCase) -> void:
	t.begin("MOD-264 · 离开重开：按着不能走；松手后能走，走了这个服务就停；再进来新建一个从零开始（不存离屏进度），原入口一次没调")
	var box := _counter()
	var h := Mod264Hold.new(1.0, 2.0, null, _opener(box))
	h.press()
	h.step(0.8)
	t.check(not h.leave(), "按着：不能走")
	h.release()
	t.check(h.leave(), "回退中：能走")
	t.eq([h.press(), h.step(1.0), int(box["n"])], [false, false, 0], "走了以后：按、推都不理，原入口没调")
	var again := Mod264Hold.new(1.0, 2.0, null, _opener(box))
	t.check(_near(again.hold.progress, 0.0), "再进来：从零")
	t.eq(again.check(), [], "对账无错")
	t.eq(h.check(), [], "离开那个也无错")


static func run_real_chest(t: TestCase) -> void:
	t.begin("MOD-264 · 真宝箱：本局规则给的时长与回退倍速；走满把原开箱入口调一次（开了搜索会话）；原入口再调一次不再开；提示关 / 非布尔照样要按满、只开一次")
	for raw in [{}, {"chest.hold_hint": false}, {"chest.hold_hint": 2}]:
		var made := _chest_run()
		var run: RunState = made["run"]
		var node: MapNode = made["node"]
		t.not_null(node, "有宝箱点")
		if node == null:
			continue
		var cfg := Mod264Config.from(raw)
		var h := Mod264Hold.for_node(run, node, func(n: MapNode) -> bool: return run.events.open_chest(n), cfg)
		t.check(_near(h.hold.hold_seconds, maxf(0.05, run.events.chest_hold_seconds(node))) and _near(h.hold.release_decay, run.events.chest_rules().release_decay),
			"时长 %.2f 秒、回退 %.1f 倍（本局规则）" % [h.hold.hold_seconds, h.hold.release_decay])
		t.eq(h.hint() == "", cfg.why() != "", "%s：提示%s" % [str(raw), "停了" if cfg.why() != "" else "在"])
		h.press()
		t.eq(h.run_for(h.hold.hold_seconds * 0.9, 0.05), -1, "%s：没按满不开" % str(raw))
		t.check(run.events.current_search == null, "还没开搜索")
		h.run_for(h.hold.hold_seconds, 0.05)
		t.eq([int(h.look()["handed"]), h.look()["open_result"], run.events.current_search != null], [1, true, true], "%s：走满开一次，原入口开了搜索" % str(raw))
		t.check(not run.events.open_chest(node), "原入口再调：不再开（不重复出奖）")
		t.eq(h.check(), [], "对账无错")
