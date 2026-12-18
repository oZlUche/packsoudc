## MOD-153：编译副本与原装备的消耗归属对照（真实 free_mode 开局；原入口 = RunState.compile_player / NodeEvents.fight_content / smite / RunReplays）。
##
##     godot --headless --path . --script res://tools/mod_153_compile_origin.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_153_origin.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")


func _uids(rows: Array) -> String:
	var out: Array = []
	for r in rows:
		out.append(str(int(r["uid"])) + ("×%d" % int(r["spent"]) if r.has("spent") else ""))
	return "、".join(out) if not out.is_empty() else "—"


func _init() -> void:
	var out: Array[String] = ["# MOD-153 编译副本与原装备的消耗归属（free_mode；法杖 %d + 供能晶石 %d + 同名晶石 %d + 词条短刀 %d + 军功牌 %d）" % [T.WAND, T.CRYSTAL, T.TWIN, T.DAGGER, T.PLATE],
		"", "## 调用点", ""]
	for k in Mod153Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod153Run.HOST_POINTS[k]])
	out.append_array(["", "## 真实战斗与秒杀", "", "| 开关 | 途径 | 预览只读 | 副本 | 真实消耗（来源磨损） | 同名另一颗 | 替身（只报） | 其他写点（军功） | 对账 |", "|---|---|---|---|---|---|---|---|---|"])
	var c := T.CS._content()
	var cfgs := {"全开": {}, "词条关": {K.AFFIX_EFFECTS: false}, "阶段关": {K.GROWTH_EFFECTS: false}}
	for name in cfgs:
		for way in ["战斗", "秒杀"]:
			var s := T._run(c, T._board(c.items), cfgs[name])
			var m := Mod153Run.attach(s)
			var lk := m.look()
			var full := s.board.get_item(T.TWIN).charges()
			m.begin("b", s.compile_player())
			if way == "战斗":
				T._fight(s)
			else:
				var node := T.CS._battle_node(s)
				s.events.pause_before_battle = true
				s.events._battle_at(node, &"battle", node.content, "node")
				s.events.smite_pending_battle()
			var res := m.finish("b", s.events.last_battle)
			out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [name, way, "是" if bool(lk["read_only"]) else "否",
				"是" if bool((lk["pairs"] as Dictionary)["copy"]) else "否", _uids(res["real"]),
				"不动" if s.board.get_item(T.TWIN).charges() == full else "被扣", _uids(res["proxy"]), _uids(res["other"]),
				"通过" if bool(res["ok"]) else String(res["why"])])
			s.dispose()
	var s2 := T._run(c, T._solo_board(c.items), {K.SOLO_BAGS: false})
	var lk2 := Mod153Origin.look(s2)
	var strip := "—"
	for r in (lk2["pairs"] as Dictionary)["rows"]:
		if int(r["uid"]) == T.BAG:
			strip = ",".join(r["stripped"])
	out.append("| 独行关 | 预览 | %s | %s | — | — | 行囊 %d 拿掉 %s | — | — |" % ["是" if bool(lk2["read_only"]) else "否", "是" if bool((lk2["pairs"] as Dictionary)["copy"]) else "否", T.BAG, strip])
	s2.dispose()
	out.append_array(["", "## 拒写", "", "| 情形 | 放行 | 拒写 |", "|---|---|---|"])
	var s3 := T._run(c, T._board(c.items), {})
	var spec := s3.compile_player()
	var tk := Mod153Origin.ticket(s3, spec)
	var g0 := Mod153Origin.gate(s3, tk, spec)
	out.append("| 原样 | %s | %s |" % [str(g0["allow"]), str(g0["refused"])])
	var old := s3.board.remove(T.CRYSTAL)
	var fresh := ItemInstance.create(old.def)
	s3.board.place(fresh, Vector2i(1, 0), 0)
	var g1 := Mod153Origin.gate(s3, tk, spec)
	out.append("| 同格换同名新件（旧编译） | %s | %s |" % [str(g1["allow"]), str(g1["refused"])])
	var g2 := Mod153Origin.gate(s3, tk, s3.compile_player())
	out.append("| 同格换同名新件（新编译） | %s | %s |" % [str(g2["allow"]), str(g2["refused"])])
	s3.dispose()
	var path := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	else:
		print(text)
	quit()
