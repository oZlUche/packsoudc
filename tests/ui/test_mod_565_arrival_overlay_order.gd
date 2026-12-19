## MOD-565：走进有事件的点，屏幕请求在抵达动画与这一步的选牌之后才开；后到的请求覆盖旧的
extends RefCounted

const X := preload("res://core/run/mod_565/mod565_order.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod565"


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod565Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod565Config.from({"map.arrival_order_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod565Config.from({"map.arrival_order_detail": 2})).get("why", "")), "invalid", "非布尔")
	var c := Mod565Config.from({"map.arrival_order_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod565Run.restore(JSON.parse_string(JSON.stringify(Mod565Run.save(c)))).why(), "off", "存读回")


static func frame_scenes(t: TestCase, root: Window) -> void:
	t.begin("情形：挂起、落地、选牌、释放与真正打开的顺序")
	var c := X.content()
	var info := X.find_seed(c, &"event")
	t.check(not info.is_empty(), "找到出生点旁边有事件点的种子")
	if info.is_empty():
		return
	var make := func() -> Object:
		var p := Support.paths(PREFIX)
		Support.cleanup(PREFIX)
		var g = load(GAME).instantiate()
		g.save_path = p["run"]
		g.meta_path = p["meta"]
		g.settings_path = p["settings"]
		root.add_child(g)
		return g
	var anim := func(want: bool) -> void: GameDirector.fades_allowed = want
	var rows := {}
	for sc: Dictionary in X.scenes():
		rows[sc["name"]] = X.run_scene(sc, make, anim, c, info)
	Support.cleanup(PREFIX)
	var node := int(info["next"])
	var off: Dictionary = rows["动画关·普通抵达"]
	t.eq([off["req_held"], off["settled"], off["opened"]], [[false], 0, [[0, "事件", node]]], "动画关：不挂起、没有落地信号、当帧打开")
	var on: Dictionary = rows["动画开·普通抵达"]
	t.eq(on["req_held"], [true], "动画开：请求挂起")
	t.eq(on["settled"], 1, "落地信号一次")
	t.check(int(on["released"]) > 0, "落地后才开（第 %d 帧）" % int(on["released"]))
	t.eq(on["opened"], [[on["released"], "事件", node]], "开的就是走进的点，只开一次")
	t.eq(on["max_links"], 1, "落地信号上只挂一条释放回调")
	for name in ["同时欠选牌·选完", "同时欠选牌·收起"]:
		var r: Dictionary = rows[name]
		t.check(int(r["released"]) > int(on["released"]), "%s：落地后选牌还开着，接着等" % name)
		t.eq((r["opened"] as Array).size(), 1, "%s：选完 / 收起后只开一次" % name)
		var pick_seen := false
		for f: Dictionary in r["frames"]:
			if bool(f["pick"]) and not (f["held"] as Array).is_empty():
				pick_seen = true
		t.check(pick_seen, "%s：选牌开着时事件还挂着" % name)
	t.eq(rows["动画关·同时欠选牌"]["opened"], [[0, "事件", node]], "动画关：欠着选牌也当帧开事件")
	var sw: Dictionary = rows["等待中换屏"]
	t.eq(sw["req_held"], [true, false], "换回地图屏：清掉挂起，不挂起")
	t.eq(sw["opened"], [], "落地后什么都不开")
	t.check(bool(sw["pending_event"]), "事件还挂在流程里")
	var same: Dictionary = rows["连续两次请求·同一请求"]
	t.eq([same["opened"].size(), same["max_links"]], [1, 1], "同一请求再发：只开一次，回调不重复挂")
	var other: Dictionary = rows["连续两次请求·换一个点"]
	t.eq(other["opened"], [[other["released"], "事件", int(info["entry"])]], "后到的请求覆盖旧的：开的是后来那个点")
