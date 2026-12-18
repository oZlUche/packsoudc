## MOD-138：资源点 7 号（free_mode 种子 7）连搜三次的选项与本次搜索：手选开 / 手选关 / 合并关只剩一种 / 搜索关。
## 每行与同样操作的原 choose 对照（种类、标签、混入比例、序号、随机状态、找到的）。
##
##     godot --headless --path . --script res://tools/mod_138_resource_kind.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_138_resource_kind.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_138/mod138_kind.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func table() -> String:
	var c := T06._content()
	var lines: Array[String] = ["## resource point 7, three searches", "",
		"| case | # | mode | options | pick | expect | kind | tags | share | draws | rng after | same as original |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	# [名字, 宿主手选, 本卡配置, 地图配置, 原版宿主手选, 每次选第几项]
	var cases := [
		["pick on", true, {}, {}, true, [1, 0, 2]],
		["pick off", true, {"map.resource_pick": false}, {}, false, [0, 0, 0]],
		["host lean off", false, {}, {}, false, [0, 0, 0]],
		["single (merge off)", true, {"map.resource_merge": false}, {"map.resource_merge": false}, true, [0, 0, 0]],
		["search off", true, {"map.search": false}, {}, true, [0]],
	]
	for cs in cases:
		var a := T._run(c, bool(cs[4]), cs[3])
		var b := T._run(c, bool(cs[1]), cs[3])
		T._open(a)
		T._open(b)
		var desk := T._desk(b, cs[2])
		var n := 0
		for i in cs[5]:
			n += 1
			var v := desk.look()
			var opts := (v["options"] as Array).map(func(o: Dictionary) -> String:
				return (String(o["kind"]) if String(o["kind"]) != "" else ("search" if bool(o["opens"]) else "leave")) + ("" if bool(o["ok"]) else "×"))
			var r := desk.go(desk.pick(v, int(i)), "t%d" % n)
			if not bool(r["ok"]):
				lines.append("| %s | %d | %s | %s | %d | — | refused %s | — | — | 0 | — | nothing moved |" % [cs[0], n, v["mode"], " ".join(opts), i, r["why"]])
				break
			a.events.choose(int(i))
			var rc: Dictionary = r["receipt"]
			var same := T._same(rc, {}) == T._same({}, T._facts(a))
			lines.append("| %s | %d | %s | %s | %d | %s | %s | %s | %s | %d | %s | %s |" % [cs[0], n, v["mode"], " ".join(opts), i,
				v["expect"] if String(v["expect"]) != "" else "—", rc["kind"], "/".join(rc["tags"]), rc["other_share"], rc["draws"],
				String(rc["rng_after"]).right(6), same])
			a.events.pause_search()
			b.events.pause_search()
	return "\n".join(lines) + "\n"
