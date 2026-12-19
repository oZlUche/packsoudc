## MOD-571：猎手在地图标记与悬停文字间的可见性。真实通用局（自由模式 A3）里猎手移动、感知与视野变化，
## 逐帧对照本卡独立复算的可见集合与视图标记、新悬停浮窗；自然出现与注入样例分开，不以空集合通过
extends RefCounted

const X := preload("res://core/run/mod_571/mod571_presence.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const SEED := 7


static func make_game(root: Window) -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		root.add_child(game)
		Support.pass_tutorials(game.flow)
		return game


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod571Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod571Config.from({"map.hunter_presence_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod571Config.from({"map.hunter_presence_detail": 1})).get("why", "")), "invalid", "非布尔")
	var c := Mod571Config.from({"map.hunter_presence_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod571Run.restore(JSON.parse_string(JSON.stringify(Mod571Run.save(c)))).why(), "off", "存读回")
	t.check(Mod571Run.HOST_POINTS.size() >= 8, "宿主接点列全")


static func _rows(r: Dictionary, part: String) -> Array:
	return (r["rows"] as Array).filter(func(x: Dictionary) -> bool: return String(x["tag"]).contains(part))


static func _cleanup() -> void:
	for n in X.scenes():
		Support.cleanup("m571_" + String(n))


static func frame_scenes(t: TestCase, root: Window) -> void:
	t.begin("情形：逐帧标记 = 独立复算；浮窗名字次数 = 该点看得见的个数；无外泄；自然与注入分开")
	var all := {}
	for n in X.scenes():
		var r := X.run_scene(String(n), make_game(root), SEED)
		all[n] = r
		t.check(bool(r["ok"]), "%s：开局成功" % n)
		var s := X.summary(r)
		t.check(int(s["rows"]) > 0, "%s：有记录行" % n)
		t.eq(s["leaks"], [], "%s：无外泄" % n)
		t.eq(s["tip_bad"], [], "%s：新浮窗名字一致（钉住、旧字单列）" % n)
		t.eq(int(s["sensed_named_hidden"]), 0, "%s：感知日志不点看不见的名字" % n)
		if n != "removal":
			t.eq(s["mark_bad"], [], "%s：标记逐帧一致" % n)
			t.eq(s["stale"], [], "%s：无残留" % n)
	_cleanup()
	_natural(t, all["natural"])
	_in_out(t, all["in_out"])
	_cross(t, all["cross"])
	_stack(t, all["stack"])
	_removal(t, all["removal"])
	_service(t, all["service"])
	_new_map(t, all["new_map"])


static func _natural(t: TestCase, r: Dictionary) -> void:
	var rows: Array = r["rows"]
	var natural_hunters := false
	for x: Dictionary in rows:
		for h: Dictionary in x["hunters"]:
			if not bool(h["injected"]):
				natural_hunters = true
	t.check(natural_hunters, "自然：真实局里有猎手（非注入）")
	var sm := X.summary(r)
	t.check(not (sm["closed"] as Array).is_empty(), "自然：走一步浮窗收起（没重新悬停的不算新浮窗，单列）")
	t.eq(sm["old_text"], [], "自然：走完没有留着旧字的开窗")
	t.check(X.summary(r)["seen_any"], "自然：至少有一帧看得见（不以空集合通过）")


static func _in_out(t: TestCase, r: Dictionary) -> void:
	var want := [false, false, true, true, false, false, true, true]
	var got: Array = (r["rows"] as Array).map(func(x: Dictionary) -> bool: return not (x["want"] as Array).is_empty())
	t.eq(got, want, "往返：3 步外看不见、2 步看得见、回 3 步看不见、1 步看得见（同帧与下一帧一样）")


static func _cross(t: TestCase, r: Dictionary) -> void:
	var pin: Array = _rows(r, "钉住 A")
	t.check(not pin.is_empty() and bool(pin[0]["pinned"]), "钉住了")
	var moved: Array = _rows(r, "挪到 B")
	t.check(not moved.is_empty() and bool(moved[0]["marks_ok"]) and bool(moved[0]["pinned"]), "挪到 B：标记同帧跟上，A 的浮窗钉着")
	var after: Array = _rows(r, "放开后悬停 A")
	t.check(not after.is_empty() and (after[0]["tip_want"] as Dictionary).is_empty() and bool(after[0]["tip_ok"]), "放开后 A 不再写它")
	var b: Array = _rows(r, "放开后悬停 B")
	t.check(not b.is_empty() and not (b[0]["tip_want"] as Dictionary).is_empty() and bool(b[0]["tip_ok"]), "放开后 B 写它")


static func _stack(t: TestCase, r: Dictionary) -> void:
	var a: Dictionary = r["rows"][0]
	t.eq((a["want"] as Array).size(), 2, "同点三只：看得见两只（隐藏的不算）")
	t.eq((a["marks"] as Array).size(), 2, "视图两个标记")
	var b: Array = _rows(r, "NEAR 那只挪到")
	t.eq((b[0]["want"] as Array).size(), 1, "NEAR 挪远后只剩一只")


static func _removal(t: TestCase, r: Dictionary) -> void:
	var rm: Array = _rows(r, "remove() 第一只")
	t.check(not rm.is_empty(), "remove 行在")
	var fixed: Array = _rows(r, "宿主刷新标记")
	t.check(not fixed.is_empty() and bool(fixed[0]["marks_ok"]), "宿主刷新后标记一致")
	var won: Array = _rows(r, "打赢那样")
	t.check(won.size() == 2 and bool(won[0]["marks_ok"]) and bool(won[1]["marks_ok"]), "发 changed 的移除：同帧就一致")
	t.check(not (rm[0]["stale"] as Array).is_empty() and (rm[0]["leaks"] as Array).is_empty(), "remove() 不发信号：标记残留（观察项，不是外泄）；宿主唯一调用处 fight 之后会发 changed")
	var re: Array = _rows(r, "remove 后重新悬停")
	t.check(not re.is_empty() and bool(re[0]["tip_ok"]), "remove 后浮窗现算，不写它")


static func _service(t: TestCase, r: Dictionary) -> void:
	var off: Array = _rows(r, "关掉猎手")
	t.check(not off.is_empty() and bool(off[0]["paused"]) and (off[0]["marks"] as Array).is_empty(), "关掉：同帧标记清空")
	var on: Array = _rows(r, "再打开")
	t.check(not on.is_empty() and not (on[0]["marks"] as Array).is_empty(), "再打开：标记回来")


static func _new_map(t: TestCase, r: Dictionary) -> void:
	var first: Array = _rows(r, "新图第一帧")
	t.check(not first.is_empty(), "新图第一帧在")
	if first.is_empty():
		return
	t.check(not (first[0]["old_marks"] as Array).is_empty(), "旧图有标记")
	var put: Array = _rows(r, "新图放一只")
	t.check(put.size() == 2 and (put[0]["marks"] as Array).size() == 1 and bool(put[0]["marks_ok"]) and bool(put[0]["tip_ok"]), "新图：标记与浮窗接上新局的猎手系统")
	t.check(not bool(first[0]["same_screen"]), "真实换局：底屏是新的地图屏")
	t.check(bool(first[0]["marks_ok"]) and (first[0]["stale"] as Array).is_empty(), "新图第一帧：标记 = 新局的可见集合（不留旧的）")
