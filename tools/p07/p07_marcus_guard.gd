## P07-L2-19 Marcus' Guard as a pure calculation (nothing is saved, no battle, run or account is touched):
##     godot --headless --path . --script res://tools/p07/p07_marcus_guard.gd -- --table
##                                                             <- A1's sample inputs and outputs for L1-20 (markdown)
## Exit 0 = the tables were written, every sample gave the value the card asks for, and the item uid counter, the
## global random stream and every file under user:// (logs and caches left out) are as before.
extends CliTool

const G := preload("res://core/run/faith/p07_marcus_guard.gd")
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
	if not opts.has("table"):
		print("usage: -- --table")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	var db := ItemDatabase.new()
	db.load_dir()
	print(table(db))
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
	out.append("用真实盾牌定义的格挡值编成战斗单位（`CombatantRuntime.from_spec`），取它今天的 `block_layers`（已按稳定次序排好）。关闭协防时必须和今天的格挡、生效编号完全相同。")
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
		var off := G.compute(G.input_from_layers(rt.block_layers, false))
		var on := G.compute(G.input_from_layers(rt.block_layers, true))
		var same := int(off["win"]) == today and int(off["win_uid"]) == int(rt.block_layers[0]["uid"])
		if not same:
			_bad += 1
		out.append("|%s|%s|%s（#%d）|%s %s|%s|%s|" % ["、".join(names), str(c[1]) if float(c[1]) > 0.0 else "—", pts(today),
			int(rt.block_layers[0]["uid"]), result_text(off), "相同" if same else "不同", result_text(on),
			_check(int(on["win"]), maxf(top + (sum - top) * 0.4, float(c[1])))])
	out.append("")
	out.append("## 输出字段")
	out.append("`on`、`main` / `main_id` / `main_value`（主盾）、`seconds`（副盾逐件 `{uid, id, value, part}`）、`second_sum` / `second_part`（副盾合计与其 40%，先加后乘）、`group`（盾组）、`other_value` / `other_uid` / `other_id` / `other_kind`（独立来源最高值）、`win` / `win_from`（group / other / none）/ `win_uid` / `win_id`（胜出值与编号；盾组胜出时是主盾编号）、`kept`（入组的实例，按稳定次序）、`dropped`（排除的实例和原因）。中英文原因：`P07MarcusGuard.text(键, 语言)`。")
	return "\n".join(out)
