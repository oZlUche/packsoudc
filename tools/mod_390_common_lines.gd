## MOD-390 证据表：自造句子在不同池大小下逐掷的历史、放开句数、可挑集合与掷中，及与原 next_line 的对照。
## godot --headless --path . --script res://tools/mod_390_common_lines.gd
extends SceneTree

const T := preload("res://tests/run/test_mod_390_chatter.gd")
const X := preload("res://core/run/mod_390/mod390_chatter.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-390 通用闲话逐掷明细（自造句子，只有 id）", ""]
	for n in [1, 4, 10, 13]:
		var m := MetaState.new()
		var steps := X.run(T._def(NpcDef.SHOPKEEPER, T._ids("l", n)), T._common([]), m, T._rng(390 + n), n + 8)
		out.append("## 池 %d 句（种子 %d）" % [n, 390 + n])
		out.append("")
		out.append("| 次 | 放开 | 可挑 | 掷中 | 原入口 | 一致 |")
		out.append("| --- | --- | --- | --- | --- | --- |")
		for i in steps.size():
			var s: Dictionary = steps[i]
			out.append("| %d | %d | %s | %s | %s | %s |" % [i + 1, int(s["relaxed"]), ",".join(s["allowed"]), s["want"], s["got"], "是" if bool(s["same"]) and bool(s["rng_same"]) else "否"])
		out.append("")
	var hit := 0
	var d := T._def(NpcDef.SHOPKEEPER, ["same", "own"])
	var c := T._common(["same", "cx"])
	for i in 400:
		if String(X.step(d, c, MetaState.new(), T._rng(1000 + i))["got"]) == "same":
			hit += 1
	out.append("## 同 id（本人 same、own + 通用 same、cx）")
	out.append("")
	out.append("空历史头一句掷中 same：%d / 400" % hit)
	print("\n".join(out))
	quit(0)
