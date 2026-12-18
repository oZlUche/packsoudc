## MOD-77 喘息减损与硬撑跨场结算的对照表（L2-10 原规则与原战斗真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_77_breather_endure.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const S := preload("res://core/run/mod_77/mod77_settle.gd")
const R := preload("res://core/run/faith/p07_brutus_load.gd")
const SEED := 20261777
const BOTH := ["03P3", "03S3"]


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func table() -> String:
	var on := Mod77Config.from({})
	var lines: Array[String] = ["## 损失与减免（打输一场，持 03P3·03S3）", "", "| 原损失 | 不屈科技 | 预约喘息 | 减免 | 来源 | 实损 |", "|---|---|---|---|---|---|"]
	for cost in [0, 1, 4]:
		for tech in [0, 1, 2]:
			for s3 in [false, true]:
				var st := S.fresh()
				S.preset(st, s3)
				S.begin(st, on, BOTH, "f", "battle", cost, tech)
				var r := S.settle(st, "f", true)
				lines.append("| %d | %d | %s | %d | %s | %d |" % [cost, tech, "是" if s3 else "否", int(r["cut"]), String(r["by"]), int(r["lost"])])
	lines.append_array(["", "## 跨场：资格锁定、层数、存活（耐力 8 起）", "", "| 场 | 种类 | 配置 | 喘息 | 带层 | 胜负 | 实损 | 耐力 | 战后层 | 重复结算 |",
		"|---|---|---|---|---|---|---|---|---|---|"])
	var st2 := S.fresh()
	S.preset(st2, true)
	var steps := [["1", "elite", 3, {}, true], ["2", "core", 3, {}, true], ["3", "battle", 1, {"loss.endure": false}, true],
		["4", "battle", 1, {}, false], ["5", "elite", 2, {"loss.breather": false}, true], ["6", "battle", 1, {}, true]]
	for s in steps:
		var c := Mod77Config.from(s[3])
		var lk := S.begin(st2, c, BOTH, String(s[0]), String(s[1]), int(s[2]))
		if not lk.has("id"):
			lines.append("| %s | %s | %s | 开不了：%s | | | | %d | %d | |" % [s[0], s[1], JSON.stringify(s[3]), String(lk["why"]), int(st2["vit"]),
				int(st2["layers"])])
			continue
		var r := S.settle(st2, String(s[0]), bool(s[4]))
		var again := S.settle(st2, String(s[0]), bool(s[4]))
		lines.append("| %s | %s | %s | %s | %d | %s | %d | %d | %d | %s |" % [s[0], s[1], JSON.stringify(s[3]),
			"用" if bool(lk["booked"]) else String(lk["why"]), int(lk["layers_in"]), "输" if bool(s[4]) else "赢", int(r["lost"]),
			int(r["vit"]), int(r["layers_out"]), "回原" if bool(again["replay"]) else "?"])
	lines.append_array(["", "## 硬撑回复（原场景）", "", "| 场景 | 层 | 配置 | 回复行 | 要回 |", "|---|---|---|---|---|"])
	for c2 in [["a2_endure_40", 2, {}], ["a2_endure_below", 2, {}], ["a2_endure_lethal", 5, {}], ["a2_endure_below", 2, {"loss.endure": false}]]:
		var st3 := S.fresh()
		st3["layers"] = int(c2[1])
		S.begin(st3, Mod77Config.from(c2[2]), ["03P3"], "f", "battle")
		var e: Dictionary = S.play(st3, "f", String(c2[0]))["endure"]
		lines.append("| %s | %d | %s | %s | %d |" % [c2[0], int(c2[1]), JSON.stringify(c2[2]), String(e.get("act", "无")),
			int(float(e.get("want", 0)) / StatMath.ONE)])
	return "\n".join(lines)
