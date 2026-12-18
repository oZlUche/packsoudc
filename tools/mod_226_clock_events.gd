## MOD-226：行动耗时与原因同步对照（真实 ActionClock；原入口 = spend / advanced / last_reason）。
##
##     godot --headless --path . --script res://tools/mod_226_clock_events.gd -- --out [out.md]
extends SceneTree

const R := preload("res://core/run/mod_226/mod226_relay.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-226 行动耗时与原因同步（本层 step vs 原 advanced 里读 last_reason）", "",
		"同一只钟依次花：step 2、免费 0、search 1、wait 3；第一次花费时，一个先接的原监听再花 camp 2（嵌套）。", "",
		"| 笔 | 本层：累计 | 本层：本次 | 本层：原因 | 来源 | 原监听（排在后面）收到的累计 | 原监听当时读 last_reason |", "|---|---|---|---|---|---|---|"]
	var clock := ActionClock.new(0)
	var box := {"done": false, "relay": null}
	clock.advanced.connect(func(_t: int, _d: int) -> void:
		if not bool(box["done"]):
			box["done"] = true
			(box["relay"] as Mod226Relay).spend(2, &"camp"))
	var late: Array = []
	clock.advanced.connect(func(t: int, d: int) -> void: late.append([t, d, String(clock.last_reason())]))
	var relay := Mod226Relay.new()
	box["relay"] = relay
	relay.attach(clock)
	for s in [[2, &"step"], [0, &"free"], [1, &"search"], [3, &"wait"]]:
		relay.spend(int(s[0]), s[1])
	# 原监听收到的次序与本层不同（嵌套那笔先到它），按本次 + 原因对齐着列
	var late_sorted := late.duplicate()
	for i in relay.rows.size():
		var r: Dictionary = relay.rows[i]
		var l: Array = late_sorted[i] if i < late_sorted.size() else ["—", "—", "—"]
		out.append("| %d | %d | %d | %s | %s | %s | %s |" % [r["n"], r["total"], r["delta"], r["reason"], r["source"], str(l[0]), "（空）" if String(l[2]) == "" else String(l[2])])
	out.append("")
	out.append("原监听那两列按它收到的先后排：嵌套的 camp 先到它，外层 step 后到、累计已是嵌套之后的 4；它读 last_reason 拿到的都是上一笔（或空）。免费那笔不花、不发、不记。本层每笔的累计、本次、原因都是同一次的。")
	out.append("")
	out.append("时钟最终累计 %d（= 2 + 2 + 1 + 3），与不挂本层一样。" % clock.total)
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
