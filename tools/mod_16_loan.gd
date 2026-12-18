## MOD-16 借包出发的开关表与开局页对照（不存档，不碰真实账号）：
##     godot --headless --path . --script res://tools/mod_16_loan.gd -- --table
##                                                                               <- A1 的表（markdown）打到 stdout
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_16/mod16_loan_keys.gd")
const R := preload("res://core/run/mod_16/mod16_loan_rules.gd")
const PT := preload("res://tools/p07/p07_hunt_split.gd")

const SEED := 20261716
const IDS: Array[StringName] = [&"andreus", &"marcus", &"brutus"]


func run() -> void:
	var files := PT.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := PT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _chars() -> Array:
	var out: Array = []
	for ch in GameFlow.load_characters():
		if IDS.has(ch.id):
			out.append(ch)
	var stranger := (out[0] as CharacterDef).duplicate() as CharacterDef
	stranger.id = &"stranger"
	out.append(stranger)
	return out


static func table() -> String:
	var lines: Array[String] = ["## 有效值：原配置 × 开发覆盖 × 教程 × 角色（stranger = 不在推荐表的替身角色）", "",
		"| 原配置 | 开发覆盖 | 教程 | andreus | marcus | brutus | stranger | 原版 on 一致 |", "|---|---|---|---|---|---|---|---|"]
	var chars := _chars()
	for legacy in [true, false, null, "yes"]:
		for dev in [{}, {K.KEY: false}, {K.KEY: true}]:
			for tut in [false, true]:
				var cells: Array[String] = []
				var same := true
				for ch in chars:
					var e := K.effective(K.resolve(legacy, dev), ch, tut)
					cells.append("开" if bool(e["on"]) else "关·" + String(e["why"]))
					if (dev as Dictionary).is_empty() and legacy is bool:
						same = same and bool(e["on"]) == K.legacy_on(legacy, ch, tut)
				lines.append("| %s | %s | %s | %s | %s |" % [str(legacy), "无" if (dev as Dictionary).is_empty() else str(dev[K.KEY]),
					"是" if tut else "否", " | ".join(cells), ("是" if same else "否") if (dev as Dictionary).is_empty() and legacy is bool else "—"])
	lines.append_array(["", "## 开局页：开 / 关各摆一次（同一账号先开后关）", "",
		"| 角色 | 状态 | 借包 | 首赠 | 从包架摆上 | 可用格 |", "|---|---|---|---|---|---|"])
	var db := ItemDatabase.new()
	db.load_dir()
	var uid_keep := ItemInstance._next_uid     # 原版 shape_board 钉随身之物用 ItemInstance.create，会推进全局计数；表摆完放回
	for ch in chars.slice(0, 3):
		var c := ch as CharacterDef
		var meta := MetaState.new()
		for legacy in [true, false, false]:
			var eff := K.effective(K.resolve(legacy), c, false)
			var off: Array = []
			var b := GridInventory.new(c.board_size, RunState.BOARD_ID, true)
			c.shape_board(b, db, meta.allocate_uid, false)
			var res := R.prepare(eff, b, c, meta, db, off)
			var free := int(P07ExpeditionBags.room(b, c, meta, db, off)["free"]) if bool(eff["on"]) else -1
			lines.append("| %s | %s | %d | %d | %d | %s |" % [c.id, "开" if bool(eff["on"]) else "关", (res["loans"] as Array).size(),
				int(res["gifted"]), (res["from_rack"] as Array).size(), str(free) if free >= 0 else "—"])
			for uid in res["from_rack"]:
				meta.put_bag(b.remove(int(uid)))
	ItemInstance._next_uid = uid_keep
	return "\n".join(lines)
