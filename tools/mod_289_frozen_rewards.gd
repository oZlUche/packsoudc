## MOD-289：真实一局（free_mode，出生点旁事件点）挂起真实药摊与多键演示事件，逐键列冻结内容、文字里的价、扣款依据，买下后核交付与扣款。
##
##     godot --headless --path . --script res://tools/mod_289_frozen_rewards.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_289_reward.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-289 事件奖励冻结、显示和实际定价", "",
		"free_mode 开局，出生点旁的事件点挂起（原 set_pending 冻结）。演示事件：A 付 med ×1 + 给 med 1 件 + 付 loot ×0.37 + 给 loot 3 件；B 空池；C 付 cheap ×0.0001 + 给 cheap。工具：`tools/mod_289_frozen_rewards.gd`。", "",
		"| 事件 | 选项 | 键 | 状态 | 冻结件 | 每件定价 | 倍率 | 原始 × 倍率 | 文字里的价 | price_of | 交付 | 实扣 | 对账 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	for pair in [[c.events[&"event_herbalist"], [0]], [T._multi(), [0, 2]]]:
		var def: EventDef = pair[0]
		for i in pair[1]:
			var st := T._at(c, def)
			if st.is_empty():
				continue
			var s: RunState = st["run"]
			var lk := Mod289Reward.look(s.events)
			var m0 := s.wallet.balance
			var r := Mod289Reward.choose(s.events, i, String(lk["stamp"]))
			for row in lk["options"][i]["rows"]:
				if String(row["kind"]) != "pay":
					continue
				lines.append("| %s | %d | %s | %s | %s | %s | %s | %.4f | %s | %d | %s | %d | %s |" % [String(def.id), i, String(row["key"]), String(row["state"]), ",".join(row["items"]),
					str(row["values"]), str(row["mult"]), float(row["scaled"]), str(lk["options"][i]["params"].get("reward_price", "—")), int(row["price"]),
					",".join(r.get("delivered", [])), s.wallet.balance - m0, "无差" if bool(r["ok"]) else str(r.get("diff", r["why"]))])
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
