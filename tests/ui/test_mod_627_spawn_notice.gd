## MOD-627：告示卷读数与「成功后只撤出生提示」副本（告示层用真的 NoticeLayer，关动效、不走 _process）。
## 整条开局到首步的走查在 tools/mod_627_spawn_notice.gd（要真开一局、跨帧），这里只钉读数与副本本身。
extends RefCounted

const OTHER := "MOD627 另一句"


static func _layer(root: Window) -> NoticeLayer:
	var l := NoticeLayer.new()
	l.motion = false
	root.add_child(l)
	l.set_process(false)
	return l


static func frame_sources(t: TestCase, root: Window) -> void:
	var l := _layer(root)
	l.push(UiText.t("setup.pick_spawn_flag"), true)
	l.push(UiText.t("map.pick_spawn"))
	l.push(OTHER)
	var snap := Mod627Notices.snapshot(l)
	t.eq(snap.size(), 3, "三句都在（两句挂着、一句排队）")
	t.eq(String(snap[0]["source"]), "开局屏·出发不了的原因", "开局屏那句认得出处")
	t.check(bool(snap[0]["urgent"]), "开局屏那句是要紧的")
	t.check(float(snap[0]["left"]) <= 1.0, "卷满又有排队的：最老那卷被催到一秒内收（%s）" % snap[0]["left"])
	t.eq(String(snap[1]["source"]), "地图屏·挑出生点阶段", "地图屏那句认得出处")
	t.eq(String(snap[2]["state"]), "排队", "卷满了第三句排队")
	t.eq(String(snap[2]["source"]), "其他", "别的告示不算出生提示")
	t.check(Mod627Notices.text_of(snap).contains("秒）"), "读数写剩几秒")
	t.eq(Mod627Notices.text_of([]), "—", "没告示写横线")
	l.free()


static func frame_retract_only_spawn(t: TestCase, root: Window) -> void:
	var l := _layer(root)
	l.push(OTHER, true)
	l.push(UiText.t("setup.pick_spawn_flag"), true)
	l.push(UiText.t("notice.pick_spawn"))     # 卷满，排队
	t.eq(l.pending().size(), 1, "出生提示有一句在排队")
	var n := Mod627Notices.retract(l)
	t.eq(n, 2, "挂着的、排队的出生提示都撤了")
	t.eq(l.lines(), [OTHER] as Array[String], "另一句还挂着")
	t.eq(l.pending().size(), 0, "队里没剩出生提示")
	t.eq(Mod627Notices.retract(l), 0, "再撤一次什么也不动")
	t.eq(l.lines(), [OTHER] as Array[String], "另一句没被误清")
	l.free()


static func frame_retract_lets_queue_move(t: TestCase, root: Window) -> void:
	var l := _layer(root)
	l.push(UiText.t("setup.pick_spawn_flag"), true)
	l.push(UiText.t("map.pick_spawn"))
	l.push(OTHER)
	t.eq(Mod627Notices.retract(l), 2, "两句出生提示撤掉")
	l.step(0.0)
	t.eq(l.lines(), [OTHER] as Array[String], "排着的另一句随后上卷")
	l.free()


static func frame_english(t: TestCase, root: Window) -> void:
	var was := UiText.lang
	UiText.lang = "en"
	var l := _layer(root)
	l.push(UiText.t("setup.pick_spawn_flag"), true)
	l.push(OTHER)
	t.check(Mod627Notices.is_spawn(UiText.t("setup.pick_spawn_flag")), "英文原文也认得")
	t.eq(Mod627Notices.retract(l), 1, "英文下撤一句")
	t.eq(l.lines(), [OTHER] as Array[String], "另一句还在")
	l.free()
	UiText.lang = was


static func frame_none(t: TestCase, _root: Window) -> void:
	t.eq(Mod627Notices.snapshot(null), [], "没有告示层读成空")
	t.eq(Mod627Notices.retract(null), 0, "没有告示层什么也不撤")
