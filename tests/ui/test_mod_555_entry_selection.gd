## MOD-555：编辑器入口标记与实际可选出生点；编辑器改图 → 校验 → 按预设开局 → 每个候选新开一局 pick_spawn
extends RefCounted

const X := preload("res://core/run/mod_555/mod555_entry.gd")
const EDITOR := "res://ui/map_editor/map_editor.tscn"


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod555Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod555Config.from({"map.entry_pick_detail": false})).get("why", "")), "off", "关")
	t.eq(String(X.look(Mod555Config.from({"map.entry_pick_detail": 2})).get("why", "")), "invalid", "非布尔")
	var c := Mod555Config.from({"map.entry_pick_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod555Run.restore(JSON.parse_string(JSON.stringify(Mod555Run.save(c)))).why(), "off", "存读回")


static func run_expect(t: TestCase) -> void:
	t.begin("预期：只看选前的图")
	var g := X.base_map(5301)
	t.eq(Array(g.entry_ids), [3, 5, 7], "基图三个入口")
	var w := X.expect(g, 5)
	t.check(bool(w["ok"]), "入口选得上")
	t.eq(w["demoted"], [3, 7], "别的入口降级")
	t.eq(int(w["bold"]), 0, "挑定后加粗 0")
	t.eq(int(w["hover"]), 1, "挑选时悬停下标 1")
	t.check(not bool(X.expect(g, 1)["ok"]), "非入口选不上")


static func _picks(r: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in r["picks"]:
		out[int(p["id"])] = p["got"]
	return out


static func frame_scenes(t: TestCase, root: Window) -> void:
	t.begin("情形：编辑器动作、校验与实际选点一致")
	var ed = load(EDITOR).instantiate()
	root.add_child(ed)
	var c := X.content()
	var base := X.base_map(5301)
	var rows := {}
	for sc: Dictionary in X.scenes(base):
		var r: Dictionary = c.run_scene(ed, base, sc, 5301)
		rows[r["name"]] = r
		t.eq(r["bad"], [], String(r["name"]) + " 一致")
		t.check(bool(r["same_graph"]), String(r["name"]) + " 编辑器改的就是这份副本")
	ed.queue_free()
	t.eq(rows.size(), 13, "13 个情形")
	t.eq(rows["正常生成图"]["advisory"], [], "正常图无建议")
	var a: Dictionary = rows["只改类型·入口改走"]
	t.eq(a["advisory"], ["spawn"], "入口改走：建议 spawn")
	t.check(bool(_picks(a)[3]["ok"]), "类型不是 spawn 的入口照样选得上")
	t.check(not bool(_picks(a)[3]["pending_battle"]), "站上去不开打")
	var b: Dictionary = rows["只改类型·普通点改 spawn"]
	t.eq(b["advisory"], ["spawn"], "普通点改 spawn：建议 spawn")
	t.check(not bool(_picks(b)[1]["ok"]), "spawn 类型但不是入口：选不上")
	t.check(bool(_picks(rows["只切标记·加入口"])[1]["ok"]), "切成入口就选得上")
	t.eq(int(_picks(rows["只切标记·加入口"])[1]["bold"]), -1, "新入口没有路线：加粗 -1")
	t.eq(rows["反复切换·普通点"]["changed"], {1: "search>battle"}, "切两次回不到原类型")
	t.eq(rows["反复切换·入口"]["changed"], {}, "入口切两次类型还是 spawn")
	t.check(bool(_picks(rows["标为入口后改型"])[2]["ok"]), "入口改 shop 仍选得上")
	t.check(not bool(_picks(rows["引用非入口的旧路线"])[1]["ok"]), "路线指向的非入口选不上")
	t.eq(_picks(rows["引用非入口的旧路线"])[3]["kept"], [], "原入口的路线没了")
	t.eq(_picks(rows["重复路线"])[3]["kept"], [3, 3], "重复路线两条都留")
	t.eq(int(_picks(rows["缺失路线"])[3]["bold"]), -1, "缺路线：加粗 -1")
	t.eq(rows["撤掉全部入口"]["blocking"], ["entries"], "没有入口：阻断")
	t.check(not bool(rows["撤掉全部入口"]["started"]), "阻断不开局")
