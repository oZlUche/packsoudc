## MOD-02 the bag's plan for the Sun's carry and the Hunt's split (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_bag_plan.gd -- --table
##                                                                               <- A1's table (markdown) on stdout
## Every row resolves the constructed trip's fights ([P07BagPlanPractice]) with one bag intent through [P07BagPlan].
## Exit 0 = the table was written, and the item uid counter, the global random stream and every file under user://
## (logs and caches left out) are as before.
extends CliTool

const B := preload("res://core/run/p07/p07_bag_plan.gd")
const R := preload("res://core/run/p07/p07_bag_plan_practice.gd")

const SEED := 20261228


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("--table only (A1)")
		finish(1)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	UiText.lang = "zh"
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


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


static func _cell(row: Dictionary) -> String:
	return "%s（%s）" % [B.line(row), B.text(String(row["source"]))]


static func table() -> String:
	var out: Array[String] = []
	var cases := [
		["日神 · 不指定", R.SUN, func(s): return s],
		["日神 · 指定第二把短剑", R.SUN, func(s): return R.want_sun(s, R.UID_FIRST + 2)["state"]],
		["日神 · 指定弩", R.SUN, func(s): return R.want_sun(s, R.UID_FIRST + 3)["state"]],
		["狩猎 · 不指定", R.HUNT, func(s): return s],
		["狩猎 · 副目标偏好 节奏 > 恢复", R.HUNT, func(s): return R.toggle_mark(R.toggle_mark(s, "tempo", true)["state"], "regen", true)["state"]],
		["狩猎 · 主目标偏好 恢复，副目标 护甲", R.HUNT, func(s): return R.toggle_mark(R.toggle_mark(s, "regen", false)["state"], "armor", true)["state"]],
	]
	out.append("| 预设 | 未遇敌 | 第 1 场 | 第 2 场 | 第 3 场 |")
	out.append("|---|---|---|---|---|")
	for c in cases:
		var s: Dictionary = (c[2] as Callable).call(R.fresh(String(c[1])))
		var cells: Array[String] = [_cell(B.row_of(R.resolved(s), String(c[1])))]
		for _k in R.FIGHTS.size():
			s = R.meet(s)["state"]
			cells.append(_cell(B.row_of(R.resolved(s), String(c[1]))))
			s = R.start(s)["state"]
		out.append("| %s | %s |" % [c[0], " | ".join(cells)])
	out.append("\n每场只需一次确认开战，额外必点 0；所有行花费 0。")
	return "\n".join(out)
