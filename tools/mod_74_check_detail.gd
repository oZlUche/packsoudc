## MOD-74 对照表：四种预查请求 × 四组开关（持 08P2 + 08S4），每格新开一份演练：原因、扣次、看到的槽、区间、给出的选项。
## 用法：godot --headless --path . --script res://tools/mod_74_check_detail.gd [-- --out 路径]
extends SceneTree

const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const C := preload("res://core/run/mod_74/mod74_check.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var asks := [["sw_b 两槽", "sw_b", [0, 1], {}], ["sw_b 两槽 + 区间", "sw_b", [0, 1], {"slot": 1, "cat": "numeric"}],
		["sw_b 槽 1 + 区间", "sw_b", [1], {"slot": 1, "cat": "numeric"}], ["mail 槽 0 + 区间", "mail", [0], {"slot": 0, "cat": "space"}]]
	var cfgs := [["全开", {}], ["双槽关", {Mod74Keys.DOUBLE_KEY: false}], ["区间关", {Mod74Keys.RANGE_KEY: false}],
		["两项关", {Mod74Keys.DOUBLE_KEY: false, Mod74Keys.RANGE_KEY: false}]]
	var lines: Array[String] = ["| 开关 | 请求 | 原因 | 扣次 | 看到的槽 | 区间 | 选项 |", "|---|---|---|---|---|---|---|"]
	for c in cfgs:
		for a in asks:
			var p := P.open(["08P2", "08S4"])
			var u := p.uid_of(String(a[1]))
			var cfg := C.cfg({}, c[1])
			var lk := C.look(p, cfg, u, a[2], a[3])
			var why := C.check(p, cfg, u, a[2], a[3])
			var rng := "—"
			if why == "" and not (lk["s4"] as Dictionary).is_empty():
				rng = "%s %d～%d" % [String(lk["s4"]["cat"]), int(lk["s4"]["min"]), int(lk["s4"]["max"])]
			var offer: Array = []
			for o in lk["offer"]:
				offer.append("%s%s" % [str(o["slots"]), " + 区间" if not (o["s4"] as Dictionary).is_empty() else ""])
			lines.append("| %s | %s | %s | %d | %s | %s | %s |" % [c[0], a[0], "成交" if why == "" else why, 3 - p.left(),
				str(seen_of(p, u)), rng, "；".join(PackedStringArray(offer)) if not offer.is_empty() else "—"])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text + "\n")
	quit(0)


static func seen_of(p: P07AppraiserCheckPractice, u: int) -> Array:
	return Array(P07AppraiserCheck.seen_slots(p.record, u))
