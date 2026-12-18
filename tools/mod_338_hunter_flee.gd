## MOD-338：free_mode 实局、只开猎手的探针难度，定义副本改数（通用样例，不接脱身、不开求饶），逐例列遭遇屏显示、现算概率、下一把随机数、
## 实际结果、随机计数、体力与冷却；再列冷却逐步与加成变动后的复用。
##
##     godot --headless --path . --script res://tools/mod_338_hunter_flee.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_338_flee.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var lines: PackedStringArray = ["# MOD-338 猎手普通逃跑的显示概率与实际冷却", "",
		"free_mode 开局、只开猎手的探针难度（同 test_hunters），猎手定义副本改数；求饶关着。工具：`tools/mod_338_hunter_flee.gd`。", "",
		"## 逃跑", "", "| 例 | 显示 | 现算 | 下一把 | 预判 | 结果 | 计数 前→后 | 体力 前→后 | 冷却 | 战斗 | 战败信号 | 对照 |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var cases := [["禁止逃跑（0）", {"flee_chance": 0.0}, 0.0, 0], ["成功率 1", {"flee_chance": 1.0, "flee_cooldown": 3}, 0.0, 0],
		["成功率 0.5", {"flee_chance": 0.5, "flee_cooldown": 2}, 0.0, 0], ["0.9 + 加成 0.5（封顶）", {"flee_chance": 0.9}, 0.5, 0],
		["几乎 0，失败扣 1", {"flee_chance": 0.000001, "flee_fail_vitality": 1}, 0.0, 0],
		["几乎 0，失败扣 3、体力只剩 1", {"flee_chance": 0.000001, "flee_fail_vitality": 3}, 0.0, 1]]
	for k in cases:
		var bonus: FleeBonus = null
		if float(k[2]) > 0.0:
			bonus = FleeBonus.new()
			bonus.amount = float(k[2])
		var a: Dictionary = T._run(c, k[1], 1, bonus)
		var s: RunState = a["run"]
		s.player_baseline = CombatantBaseline.with_hp(10000.0)
		if int(k[3]) > 0:
			s.vitality.spend(s.vitality.current - int(k[3]))
		T._meet(s)
		var lk := Mod338Flee.look(s)
		var r := Mod338Flee.choose_flee(s)
		if r.get("why", "") == "no_flee":
			lines.append("| %s | （只有迎战） | %.2f | %.3f | — | 不能逃 | %d | %d | %d | — | — | 无差 |" % [k[0], float(lk["chance"]), float(lk["roll"]), int(lk["index"]), int(lk["vit"]), int(lk["cooldown"])])
			continue
		lines.append("| %s | %s | %.2f | %.3f | %s | %s | %d→%d | %d→%d | %d | %d | %s | %s |" % [k[0], lk["shown"], float(lk["chance"]), float(lk["roll"]),
			"逃" if lk["will_escape"] else "不逃", "逃掉" if r["escaped"] else "没逃掉", int(lk["index"]), int(r["index_after"]), int(lk["vit"]), int(r["vit_after"]),
			int(r["cooldown"]), (r["fights"] as Array).size(), "、".join(PackedStringArray(r["defeats"])) if not (r["defeats"] as Array).is_empty() else "—",
			"无差" if r["predicted_ok"] and r["others_same"] else "差"])
	# 冷却逐步
	var w: Dictionary = T._run(c, {"flee_chance": 1.0, "flee_cooldown": 3}, 2)
	var sw: RunState = w["run"]
	var hw: Hunter = T._meet(sw, 0)
	var rw := Mod338Flee.choose_flee(sw)
	var rows := Mod338Flee.cooldown_walk(sw, hw.uid, 8)
	lines.append_array(["", "## 成功后冷却逐步（两只同定义，第一只逃掉、贴着玩家走）", "", "| 步 | 冷却 | 又挂上遭遇 |", "| --- | --- | --- |",
		"| 逃掉时 | %d | 另一只冷却不变：%s |" % [int(rw["cooldown"]), "是" if rw["others_same"] else "否"]])
	for x in rows:
		lines.append("| %d | %d | %s |" % [int(x["step"]), int(x["cooldown"]), "是" if x["engaged"] else "否"])
	# 加成变动
	var later := FleeBonus.new()
	later.amount = 0.0
	var b: Dictionary = T._run(c, {"flee_chance": 0.5, "flee_cooldown": 1}, 1, later)
	var sb: RunState = b["run"]
	T._meet(sb)
	var l1 := Mod338Flee.look(sb)
	later.amount = 0.3
	sb.events.pending = {}
	T._meet(sb)
	var l2 := Mod338Flee.look(sb)
	lines.append_array(["", "## 加成变动前后重复遭遇（遭遇屏按定义 id 合成一次复用）", "", "| 时机 | 遭遇屏 id | 显示 | 现算 | 一致 |", "| --- | --- | --- | --- | --- |",
		"| 加成 0 | %s | %s | %s | %s |" % [l1["event"], l1["shown"], l1["fresh"], "是" if not l1["stale"] else "否"],
		"| 加成 0.3 再遭遇 | %s | %s | %s | %s |" % [l2["event"], l2["shown"], l2["fresh"], "是" if not l2["stale"] else "否（显示停在第一次）"]])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
