## P07-L2-19 Marcus' Guard (nothing is saved, no battle, run or account is touched):
##     godot --headless --path . --script res://tools/p07/p07_marcus_guard.gd -- --table
##                                                             <- A1's sample inputs and outputs for L1-20 (markdown)
##     godot --headless --path . --script res://tools/p07/p07_marcus_guard.gd -- --a2
##                                                             <- A2's tables: the board copy, eight sample routes,
##                                                                each step's old and new block and its source
##     godot --headless --path . --script res://tools/p07/p07_marcus_guard.gd -- --replay [--lang=zh|en]
##                                                             <- auto replay through the window, one line per step
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_marcus_guard.gd -- --replay --shot=<dir> [--lang=zh|en]
##                                                             <- same replay, one screenshot per step
##     godot --path . --script res://tools/p07/p07_marcus_guard.gd  <- the practice window by hand
## Exit 0 = the tables were written, every sample and route step gave the value the card asks for, every sample
## refusal gave its reason and left the copy as it was, and the item uid counter, the global random stream and every
## file under user:// (logs and caches left out) are as before.
extends CliTool

const G := preload("res://core/run/faith/p07_marcus_guard.gd")
const B := preload("res://core/run/faith/p07_marcus_guard_board.gd")
const PR := preload("res://core/run/faith/p07_marcus_guard_practice.gd")
const W := preload("res://ui/game/p07_marcus_guard_window.gd")
const H := preload("res://tests/battle/test_effect_system.gd")

const SEED := 20261219
const ONE := 10_000

var _bad := 0


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table") and not opts.has("a2"):
		_window(opts)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	var db := ItemDatabase.new()
	db.load_dir()
	print(table(db) if opts.has("table") else table_a2(db))
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 不符 %d 处" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", _bad])
	finish(0 if same_rand and same_uid and same_files and _bad == 0 else 1)


static func sh(uid: int, v: float, extra: Dictionary = {}) -> Dictionary:
	var d := {"uid": uid, "id": &"round_shield", "value": roundi(v * ONE)}
	d.merge(extra, true)
	return d


static func pts(x: int) -> String:
	return G.shown(x)


static func shields_text(list: Array) -> String:
	var parts := PackedStringArray()
	for s in list:
		var tags := PackedStringArray()
		if not bool(s.get("active", true)):
			tags.append("失效")
		if not bool(s.get("present", true)):
			tags.append("未参战")
		if s.has("order"):
			tags.append("次序 %d" % int(s["order"]))
		parts.append("#%d %s%s" % [int(s["uid"]), pts(int(s["value"])), "（%s）" % "、".join(tags) if not tags.is_empty() else ""])
	return "、".join(parts) if not parts.is_empty() else "无"


static func others_text(list: Array) -> String:
	var parts := PackedStringArray()
	for o in list:
		parts.append("%s %s" % [G.text(String(o.get("kind", G._kind_of(int(o.get("uid", 0)))))), pts(int(o["value"]))])
	return "、".join(parts) if not parts.is_empty() else "—"


static func result_text(r: Dictionary) -> String:
	if String(r["win_from"]) == G.WIN_NONE:
		return "0"
	var who := "盾组（主盾 #%d）" % int(r["win_uid"]) if String(r["win_from"]) == G.WIN_GROUP else "%s（编号 %d）" % [G.text(String(r["other_kind"])), int(r["win_uid"])]
	return "%s · %s" % [pts(int(r["win"])), who]


func _check(got: int, want_value: float) -> String:
	var ok := got == roundi(want_value * ONE)
	if not ok:
		_bad += 1
	return "✓" if ok else "✗ 应为 %s" % str(want_value)


func table(db: ItemDatabase) -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-19 马库斯协防 · A1 纯计算样本（给 L1-20）")
	out.append("")
	out.append("入口 `P07MarcusGuard.compute(输入)`（`core/run/faith/p07_marcus_guard.gd`）。格挡一律是定点数（`StatMath`，1 = 10000），表里按点数显示。只算角色修正（加固 / 破绽）之前的格挡，不扣生命、护甲，不和庇护比较。")
	out.append("")
	out.append("## 卡面对照")
	out.append("|盾（实例 · 格挡）|独立来源|马库斯（协防）|核|其他角色与敌人（原规则）|核|")
	out.append("|---|---|---|---|---|---|")
	var rows := [
		[[], [], 0.0, 0.0],
		[[sh(1, 5)], [], 5.0, 5.0],
		[[sh(1, 5), sh(2, 5)], [], 7.0, 5.0],
		[[sh(1, 5), sh(2, 5), sh(3, 5)], [], 9.0, 5.0],
		[[sh(1, 10), sh(2, 5)], [{"uid": 0, "value": 11 * ONE}], 12.0, 11.0],
		[[sh(1, 10), sh(2, 5)], [{"uid": 0, "value": 14 * ONE}], 14.0, 14.0],
		[[sh(1, 5), sh(2, 5), sh(3, 5), sh(4, 5)], [], 11.0, 5.0],
	]
	for r in rows:
		var m := G.compute({"on": true, "shields": r[0], "others": r[1]})
		var o := G.compute({"on": false, "shields": r[0], "others": r[1]})
		out.append("|%s|%s|%s|%s|%s|%s|" % [shields_text(r[0]), others_text(r[1]), result_text(m), _check(int(m["win"]), r[2]),
			result_text(o), _check(int(o["win"]), r[3])])
	out.append("")
	out.append("## 补充样本（马库斯）")
	out.append("|样本|盾|主盾|副盾逐件贡献|副盾合计 × 40%|盾组|独立最高|胜出|排除|核|")
	out.append("|---|---|---|---|---|---|---|---|---|---|")
	var kit := [sh(1, 9, {"id": &"kite_shield"}), sh(2, 5), sh(3, 5)]
	var broke := kit.duplicate(true)
	broke[0]["active"] = false
	var extra := [
		["同一实例重复上报", [sh(1, 5), sh(2, 5), sh(2, 5)], [], 7.0],
		["同名异件（两面圆盾）", [sh(5, 5), sh(6, 5)], [], 7.0],
		["两面小副盾出小数（圆盾 5、反击小盾 4、铆接护板 2）", [sh(1, 5), sh(2, 4), sh(3, 2)], [], 7.4],
		["先加后乘（两面 1.0001）", [{"uid": 1, "value": 50000}, {"uid": 2, "value": 10001}, {"uid": 3, "value": 10001}], [], 5.8001],
		["同值，7 号在前", [sh(7, 5, {"order": 0}), sh(3, 5, {"order": 1})], [], 7.0],
		["同值换序，3 号在前", [sh(7, 5, {"order": 1}), sh(3, 5, {"order": 0})], [], 7.0],
		["鸢盾 9 + 两面圆盾", kit, [], 13.0],
		["鸢盾失效，副盾接替", broke, [], 7.0],
		["鸢盾恢复", kit, [], 13.0],
		["未参战、0、负值、非物品", [sh(1, 5), sh(2, 5, {"present": false}), sh(3, 0), sh(4, -2), {"uid": 0, "value": 5 * ONE}], [], 5.0],
		["临时 6、信仰 4 只与整组取高", [sh(1, 5), sh(2, 5)], [{"uid": -1, "value": 6 * ONE, "kind": G.SRC_TEMP}, {"uid": -2, "value": 4 * ONE, "kind": G.SRC_FAITH}], 7.0],
		["盾组 7 对天生 7（同值记天生）", [sh(1, 5), sh(2, 5)], [{"uid": 0, "value": 7 * ONE}], 7.0],
	]
	for e in extra:
		var r := G.compute({"on": true, "shields": e[1], "others": e[2]})
		var parts := PackedStringArray()
		for s in r["seconds"]:
			parts.append("#%d %s" % [int(s["uid"]), pts(int(s["part"]))])
		var drops := PackedStringArray()
		for d in r["dropped"]:
			drops.append("#%d %s" % [int(d["uid"]), G.text(String(d["why"]))])
		out.append("|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s|" % [e[0], shields_text(e[1]), "#%d %s" % [int(r["main"]), pts(int(r["main_value"]))] if int(r["main"]) > 0 else "—",
			"、".join(parts) if not parts.is_empty() else "—", "%s × 40%% = %s" % [pts(int(r["second_sum"])), pts(int(r["second_part"]))],
			pts(int(r["group"])), pts(int(r["other_value"])), result_text(r), "、".join(drops) if not drops.is_empty() else "—", _check(int(r["win"]), e[3])])
	out.append("")
	out.append("## 从真实单位的格挡层构造（`input_from_layers`）")
	out.append("用真实盾牌定义的格挡值编成战斗单位（`CombatantRuntime.from_spec`），取它今天的 `block_layers`（已按稳定次序排好）。哪些层是盾由调用方按物品定义给出完整身份表（裁定 2），缺失或不明的物品层不当盾。关闭协防时必须和今天的格挡、生效编号完全相同。")
	out.append("")
	out.append("|盾（定义 · 实例）|天生|今天的格挡（生效编号）|关闭协防|开启协防（马库斯）|核|")
	out.append("|---|---|---|---|---|---|")
	var real := {}
	for id in [&"round_shield", &"riposte_buckler", &"steel_round_shield", &"kite_shield", &"legion_tower_shield"]:
		var d := db.get_def(id)
		real[id] = float(d.combat.base_stats.get("block", 0)) if d != null and d.combat != null else 0.0
	var cases := [
		[[[&"round_shield", 101], [&"round_shield", 102]], 0.0],
		[[[&"kite_shield", 101], [&"round_shield", 102], [&"riposte_buckler", 103]], 0.0],
		[[[&"legion_tower_shield", 101], [&"steel_round_shield", 102]], 11.0],
		[[[&"round_shield", 101], [&"round_shield", 102], [&"round_shield", 103], [&"round_shield", 104]], 6.0],
	]
	for c in cases:
		var items: Array = []
		var names := PackedStringArray()
		var sum := 0.0
		var top := 0.0
		for pair in c[0]:
			items.append(H._compiled(int(pair[1]), String(pair[0]), {"block": real[pair[0]]}))
			var d := db.get_def(pair[0])
			names.append("%s %s · #%d" % [d.display_name if d != null else String(pair[0]), str(real[pair[0]]), int(pair[1])])
			sum += real[pair[0]]
			top = maxf(top, real[pair[0]])
		var spec := H._spec(100.0, items)
		if float(c[1]) > 0.0:
			spec.baseline = StatSet.new()
			spec.baseline.set_base(BattleStats.BLOCK, StatMath.from_float(float(c[1])))
		var rt := CombatantRuntime.from_spec(spec, 1)
		var today := rt.stat(BattleStats.BLOCK, 0)
		var map := {}
		for l in rt.block_layers:
			if int(l["uid"]) > 0:
				var ld := db.get_def(StringName(l["id"]))
				map[int(l["uid"])] = ld != null and ld.has_tag(&"shield")     # by the item definition (Codex A1 ruling 2)
		var off := G.compute(G.input_from_layers(rt.block_layers, false, map))
		var on := G.compute(G.input_from_layers(rt.block_layers, true, map))
		var same := int(off["win"]) == today and int(off["win_uid"]) == int(rt.block_layers[0]["uid"])
		if not same:
			_bad += 1
		out.append("|%s|%s|%s（#%d）|%s %s|%s|%s|" % ["、".join(names), str(c[1]) if float(c[1]) > 0.0 else "—", pts(today),
			int(rt.block_layers[0]["uid"]), result_text(off), "相同" if same else "不同", result_text(on),
			_check(int(on["win"]), maxf(top + (sum - top) * 0.4, float(c[1])))])
	out.append("")
	out.append("### 非盾物品层（裁定 2）")
	out.append("|物品层|身份表|马库斯|关闭协防（= 今天）|核|")
	out.append("|---|---|---|---|---|")
	for v in [6.0, 8.0]:
		var items: Array = [H._compiled(101, "round_shield", {"block": 5.0}), H._compiled(102, "round_shield", {"block": 5.0}),
			H._compiled(103, "shortsword", {"block": v})]
		var rt := CombatantRuntime.from_spec(H._spec(100.0, items), 1)
		var map := {101: true, 102: true, 103: false}
		var on := G.compute(G.input_from_layers(rt.block_layers, true, map))
		var off := G.compute(G.input_from_layers(rt.block_layers, false, map))
		var ok := int(on["group"]) == 7 * ONE and int(on["win"]) == maxi(7 * ONE, roundi(v * ONE)) and int(off["win"]) == rt.stat(BattleStats.BLOCK, 0)
		if not ok:
			_bad += 1
		out.append("|圆盾 5 · #101、圆盾 5 · #102、短剑 %s · #103|101、102 是盾，103 不是|%s|%s|%s|" % [str(v), result_text(on), result_text(off), "✓" if ok else "✗"])
	var bare := G.compute(G.input_from_layers([{"uid": 101, "id": &"round_shield", "value": 5 * ONE}, {"uid": 102, "id": &"round_shield", "value": 5 * ONE}], true))
	var bare_ok := int(bare["group"]) == 0 and int(bare["win"]) == 5 * ONE
	if not bare_ok:
		_bad += 1
	out.append("|圆盾 5 · #101、圆盾 5 · #102|没给|%s（不从正编号推断是盾）|—|%s|" % [result_text(bare), "✓" if bare_ok else "✗"])
	out.append("")
	out.append("## 输出字段")
	out.append("`on`、`main` / `main_id` / `main_value`（主盾）、`seconds`（副盾逐件 `{uid, id, value, part}`）、`second_sum` / `second_part`（副盾合计与其 40%，先加后乘）、`group`（盾组）、`other_value` / `other_uid` / `other_id` / `other_kind`（独立来源最高值）、`win` / `win_from`（group / other / none）/ `win_uid` / `win_id`（胜出值与编号；盾组胜出时是主盾编号）、`kept`（入组的实例，按稳定次序）、`dropped`（排除的实例和原因）。中英文原因：`P07MarcusGuard.text(键, 语言)`。")
	return "\n".join(out)


#region A2 tables
static func src_text(r: Dictionary, p: P07MarcusGuardPractice) -> String:
	return p.result_text(r, "zh").trim_prefix("格挡 ")


func _mark(ok: bool) -> String:
	if not ok:
		_bad += 1
	return "✓" if ok else "✗"


static func names_of(uids: Array, p: P07MarcusGuardPractice) -> String:
	var out := PackedStringArray()
	for uid in uids:
		out.append(p._uid_name(int(uid), "zh"))
	return "、".join(out) if not out.is_empty() else "—"


func table_a2(db: ItemDatabase) -> String:
	var out := PackedStringArray()
	out.append("# P07-L2-19 马库斯协防 · A2 装备副本演练")
	out.append("")
	out.append("入口 `P07MarcusGuardBoard`（`core/run/faith/p07_marcus_guard_board.gd`，副本与步骤）、`P07MarcusGuardPractice`（`p07_marcus_guard_practice.gd`，路线、按键、中英文行）、`P07MarcusGuardWindow.open(宿主, 路线)`（`ui/game/p07_marcus_guard_window.gd`）。每看一次副本都放到真实棋盘（`GridInventory`），用 `BattleCompiler` 编译、取 `CombatantRuntime` 的格挡层，再交给 A1 的 `P07MarcusGuard.compute`。失效与庇护只在副本里推演，不接真实受击。")
	out.append("")
	out.append("## 棋盘副本")
	var p := PR.open("pin", db)
	var four := B.fresh("marcus", B.LOAN, (B.LAYOUTS[B.LOAN]["four"] as Array).map(func(c): return [&"round_shield", c]))
	var apart := B.fresh("marcus", B.SCATTER, (B.LAYOUTS[B.SCATTER]["four"] as Array).map(func(c): return [&"round_shield", c]))
	out.append("借包 17 格重排（[#1636](https://github.com/oZlUche/packsoudc/pull/1636)，皮革包 a 居中、长条包 b 竖放、c 横放，军功牌 M 在左侧自带格；数字是四面圆盾，左下 c 是唯一空格）与构造散放（四只小背包分开放，不是借包，只为让四面盾互不相邻）：")
	out.append("")
	out.append("```text")
	var ra := B.diagram(four, db)
	var rb := B.diagram(apart, db)
	for i in ra.size():
		out.append("%s    %s" % [ra[i], rb[i]])
	out.append("```")
	out.append("")
	out.append("|摆法|真实棋盘|贴着军功牌|马库斯|安德烈乌斯|布鲁图斯|原规则 = 真实单位|核|")
	out.append("|---|---|---|---|---|---|---|---|")
	var far: Dictionary = B.move_pin(four, db, PR.FAR_PIN)["state"]
	for row in [["方阵（借包重排）", four], ["方阵，军功牌挪到右下角", far], ["散放（构造棋盘）", apart]]:
		var s: Dictionary = row[1]
		var look := B.look(s, db)
		var vals: Array = []
		for c in B.CHARS:
			var t: Dictionary = B.copy(s)
			t["ch"] = c
			vals.append(int(B.look(t, db)["guard"]["win"]))
		var ok := (look["bad"] as Array).is_empty() and vals == [110000, 50000, 50000] and bool(look["same_today"])
		out.append("|%s|%s|%s|%s|%s|%s|%s（%s）|%s|" % [row[0], "合法" if (look["bad"] as Array).is_empty() else "有放不下的",
			names_of(look["adj"], p), G.shown(vals[0]), G.shown(vals[1]), G.shown(vals[2]), G.shown(int(look["today"])),
			"一致" if bool(look["same_today"]) else "不一致", _mark(ok)])
	out.append("")
	out.append("相邻不加成：方阵里只有圆盾 1 贴着军功牌，挪远后没有盾贴牌，结果都是 11；散放时任何两面盾都不相邻，副盾仍各 2。")
	out.append("")
	out.append("## 步骤样例（被拒时副本逐项不变）")
	out.append("|副本|步骤|结果|旧值 → 新值|核|")
	out.append("|---|---|---|---|---|")
	var two := B.fresh("marcus", B.LOAN, [[&"round_shield", Vector2i(1, 1)], [&"round_shield", Vector2i(3, 1)],
		[&"steel_round_shield", null], [&"kite_shield", null]])
	var q := PR.open("add_up", db)
	q.state = two
	q.opened = B.copy(two)
	var samples := [
		["put:3:1,3", true, ""], ["put:4", true, ""], ["put:3:1,1", false, B.WHY_NO_ROOM], ["put:1", false, B.WHY_NOT_SPARE],
		["take:3", false, B.WHY_NOT_ON], ["move:2:1,3", true, ""], ["fail:1", true, ""], ["restore:1", false, B.WHY_NOT_FAILED],
		["ch:marcus", false, B.WHY_SAME], ["other:innate:7", true, ""], ["other:luck:3", false, B.WHY_BAD],
		["aegis:7.5", true, ""], ["layout:scatter", false, B.WHY_NO_ROOM], ["pin:1,1", false, B.WHY_PIN],
	]
	for smp in samples:
		var r := q.run_on(two, String(smp[0]))
		var same := B.diff(r["state"], two).is_empty()
		var ok := bool(r["ok"]) == bool(smp[1]) and String(r["why"]) == String(smp[2]) and (bool(r["ok"]) or same)
		var res := "做到了" if bool(r["ok"]) else "被拒：%s（%s）" % [PR.why_text(String(r["why"]), "zh"), "副本不变" if same else "副本变了"]
		out.append("|圆盾 1、2 在盘上，钢圆盾 3、鸢盾 4 备用|%s|%s|%s → %s|%s|" % [q.label_of(String(smp[0]), "zh"), res,
			src_text(r["before"]["guard"], q), src_text(r["after"]["guard"], q), _mark(ok)])
	out.append("")
	out.append("## 八条演练路线")
	for id in PR.ROUTE_ORDER:
		var spec: Dictionary = PR.ROUTES[id]
		var steps := PR.walk(id, db)
		var again := PR.walk(id, db)
		var rp := PR.open(id, db)
		out.append("")
		out.append("### %s · %s" % [PR.tx(id, "zh"), PR.tx(id, "en")])
		out.append("|步|操作|格挡（来源）|盾组|原规则|庇护推演|贴着军功牌|核|")
		out.append("|---|---|---|---|---|---|---|---|")
		var want: Array = [float(spec["start"])] + (spec["want"] as Array)
		for i in steps.size():
			var st: Dictionary = steps[i]
			var label := "打开" if i == 0 else rp.label_of(String(st["id"]), "zh")
			if i > 0:
				rp.do(String(st["id"]))
			var look := B.look(rp.state, db)
			var g: Dictionary = look["guard"]
			var refuse_want := String((PR.REFUSE.get(id, {}) as Dictionary).get(i - 1, ""))
			var got_refuse := "" if bool(st["ok"]) else String(st["why"])
			var ok := int(st["snap"]["win"]) == StatMath.from_float(float(want[i])) and got_refuse == refuse_want
			if spec.has("cut") and i > 0:
				ok = ok and int(look["cut"]["value"]) == StatMath.from_float(float(spec["cut"][i - 1]))
			var cut: Dictionary = look["cut"]
			var cut_text := "—" if int(cut["aegis"]) <= 0 else "格挡 %s 对庇护 %s → 用%s" % [G.shown(int(cut["block"])),
				G.shown(int(cut["aegis"])), PR.tx("use_" + String(cut["use"]), "zh")]
			out.append("|%d|%s%s|%s|%s|%s|%s|%s|%s|" % [i, label, "（被拒：%s）" % PR.why_text(got_refuse, "zh") if got_refuse != "" else "",
				src_text(g, rp), G.shown(int(g["group"])), G.shown(int(look["off"]["win"])), cut_text, names_of(look["adj"], rp),
				_mark(ok)])
		out.append("")
		out.append("重放：%d 步，%s" % [steps.size(), "每一步的值、来源、中英文行和棋盘相同" if str(steps) == str(again) else "有不同"])
		if str(steps) != str(again):
			_bad += 1
	return "\n".join(out)
#endregion


#region window and replay
var _shot := ""
var _lang := "zh"
var _tier := "medium"
var _replay := false
var _w: P07MarcusGuardWindow = null
var _opened := false
var _host: Control = null
var _uid0 := 0
var _frames := 0
var _i := 0
var _rand0 := 0
var _files0 := {}
## [label, what]: route:<id> / step / restart / close_window
var _plan: Array = []


func _window(opts: Dictionary) -> void:
	_shot = String(opts.get("shot", ""))
	_replay = opts.has("replay") or _shot != ""
	_lang = String(opts.get("lang", "zh"))
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(_host)
	if _shot != "":
		DirAccess.make_dir_recursive_absolute(_shot)
	for id in PR.ROUTE_ORDER:
		_plan.append(["%s_route" % id, "route:" + id])
		var acts: Array = PR.ROUTES[id]["acts"]
		for k in acts.size():
			_plan.append(["%s_%02d_%s" % [id, k + 1, String(acts[k]).replace(":", "_").replace(",", "-")], "step"])
	_plan.append(["restart", "restart"])
	_plan.append(["close_window", "close_window"])


func _open() -> void:
	_uid0 = ItemInstance._next_uid
	_files0 = user_files()
	if _replay:
		_mute(true)
	seed(SEED)
	_rand0 = randi()
	seed(SEED)
	_w = P07MarcusGuardWindow.open(_host)
	if not _replay:
		_w.tree_exited.connect(func(): finish(0))


## Click sounds off / back on (they draw from the global random stream)
func _mute(quiet: bool) -> void:
	var audio := root.get_node_or_null("Audio")
	if audio != null and "enabled" in audio:
		audio.set("enabled", not quiet)


func tick(_delta: float) -> bool:
	if _host == null:
		return false
	if not _opened:
		_opened = true
		_open()
		return false
	if not _replay:
		return false
	_frames += 1
	var gap := 10 if _shot != "" else 2
	if _frames % gap == 1:
		if _i >= _plan.size():
			_end()
			return true
		_do(_i)
		if _shot == "" or String(_plan[_i][1]) == "close_window":
			_i += 1
	elif _shot != "" and _frames % gap == 8 and _i < _plan.size():
		var path := "%s/p07_l219_%s_%s_%02d_%s.png" % [_shot, _lang, _tier, _i + 1, String(_plan[_i][0])]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false


func _end() -> void:
	_expect("item uid counter untouched", ItemInstance._next_uid == _uid0)
	_expect("global random stream untouched", randi() == _rand0)
	_expect("files under user:// untouched (%d before, nothing written or added)" % _files0.size(), user_files() == _files0)
	_mute(false)
	print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", _plan.size(), _bad])
	finish(0 if _bad == 0 else 1)


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])


func _do(i: int) -> void:
	var w := _w
	var step := String(_plan[i][0])
	var what := String(_plan[i][1])
	print("%02d %s" % [i + 1, step])
	if what == "close_window":
		w.close_window()
		_expect("closed", w.is_closed())
		return
	var lg := W.lang()
	var p := w.practice
	var at := p.at
	var nid := p.next_id()
	var state0: Dictionary = p.state.duplicate(true)
	if what.begins_with("route:"):
		(w.route_keys[what.trim_prefix("route:")] as Button).pressed.emit()
		var rid := what.trim_prefix("route:")
		_expect("the route is chosen and starts at its first step", w.practice.route == rid and w.practice.at == 0)
		_expect("opening block %s" % PR.ROUTES[rid]["start"], int(B.look(w.practice.state, w.practice.db)["guard"]["win"]) ==
			StatMath.from_float(float(PR.ROUTES[rid]["start"])))
	elif what == "restart":
		w.restart_key.pressed.emit()
		_expect("start over: first step, the copy as opened", w.practice.at == 0 and B.diff(w.practice.state, w.practice.opened).is_empty())
	else:
		var b: Variant = w.act_keys.get(nid, null)
		_expect("the next step's key is shown and pressable", b != null and is_instance_valid(b) and not (b as Button).disabled)
		if b != null and is_instance_valid(b):
			(b as Button).pressed.emit()
		p = w.practice
		var want_why := String((PR.REFUSE.get(p.route, {}) as Dictionary).get(at, ""))
		var got := "" if bool(p.last["ok"]) else String(p.last["why"])
		_expect("step %d %s: %s" % [at + 1, nid, "done" if want_why == "" else "refused " + want_why], got == want_why and p.at == at + 1)
		var want := StatMath.from_float(float(PR.ROUTES[p.route]["want"][at]))
		_expect("block %s" % PR.ROUTES[p.route]["want"][at], int(B.look(p.state, p.db)["guard"]["win"]) == want)
		if want_why != "":
			_expect("a refusal changes nothing", B.diff(p.state, state0).is_empty())
			var hl := w.hist_lines()
			_expect("the history gives the reason", not hl.is_empty() and String(hl.back()).contains(PR.why_text(want_why, lg)))
	p = w.practice
	var rt := w.report_text()
	var shown := true
	for line in p.lines(lg) + p.last_lines(lg):
		shown = shown and rt.contains(String(line))
	_expect("the report shows every line", shown)
	_expect("the board copy is drawn", w.grid != null)
	_expect("keys: %d" % w.keys().size(), not w.list_text().is_empty())
#endregion
