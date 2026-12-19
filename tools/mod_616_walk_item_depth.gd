## MOD-616 工具：连走毁物按逐步深度判 —— 真实游戏屏，自由模式、进阶九、种子 7、出生点 1（一条链 1 → 9 → 16 → 26 → 22，侵蚀带 0 / 1 / 2 / 3 / 3）。
## 每个场景：布置路与侵蚀档、背包道具层数，地图屏真实悬停（中英、逐步）与点击连走；对照本卡逐步判毁与前缀最高档估算，
## 并列多报的最小路径（搜表）与小例枚举（合法分配的可能 / 不可能）。
## godot --headless --path . --script res://tools/mod_616_walk_item_depth.gd -- --out <md>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const CHAIN := [9, 16, 26, 22]

const SCENES := ["deep_shallow", "shallow_deep", "back", "stop_vit", "empty", "pinned", "single", "split2", "split3", "gone"]
const ABOUT := {
	"deep_shallow": "交深转浅：1 → 9 → 16，侵蚀档 3（深度 2 / 1），一件差 2 层（多报的最小路径）",
	"shallow_deep": "浅转深：先走到 26（不侵蚀），再 26 → 16 → 9 → 1，侵蚀档 3（深度 1 / 2 / 3），一件差 2 层",
	"back": "折返：1 → 9 → 16（侵蚀档 3，9 上侵蚀一次），再折回 16 → 9 → 1（深度 2 / 3），按更新后的层数判",
	"stop_vit": "中途停下：1 → 9 → 16 → 26，侵蚀档 4（深度 3 / 2 / 1），一件差 2 层，体力摆到第 1 步扣光",
	"empty": "空背包：1 → 9 → 16，侵蚀档 3，背包没有能被侵蚀的道具",
	"pinned": "不可侵蚀：同一条路，背包只有一件钉住的道具",
	"single": "单件临界：同一条路，一件差 1 层（一次就毁）",
	"split2": "多件分摊与集中：1 → 9 → 16，侵蚀档 4（两次），两件各差 2 层",
	"split3": "多件三次：先走到 16（不侵蚀），再 16 → 9 → 1 → 7，侵蚀档 4（三次），两件各差 2 层",
	"gone": "毁后移出：1 → 9 → 16，侵蚀档 4（两次），一件差 1 层、一件差 3 层",
}

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


static func make_game(r: Window) -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		var dir := DirAccess.open(CoachOverlay.DIR)
		if dir != null:
			for f in dir.get_files():
				if f.ends_with(".json") and not game.flow.meta.coach_seen.has(f.get_basename()):
					game.flow.meta.coach_seen.append(f.get_basename())
		return game


#region 场景（测试与工具共用）
static func _p(a: Array) -> Array[int]:
	var o: Array[int] = []
	for x in a:
		o.append(int(x))
	return o


## 逐步可见信息：悬停路上每个点（前缀）的原浮窗与本卡一行
static func steps_seen(r: Mod616Run) -> Array:
	var out: Array = []
	var keep := r.line.duplicate()
	for i in keep.size():
		var pre := _p(keep.slice(0, i + 1))
		var q := Mod616Loss.plan(r.run, pre)
		out.append({"k": i + 1, "id": keep[i], "band": r.band_of(keep[i]), "host_zh": r.hover(keep[i], "zh"), "host_en": r.hover(keep[i], "en"),
			"zh": Mod616Loss.line(q, "zh"), "en": Mod616Loss.line(q, "en"), "sure": q["sure"], "prefix_steps": q["prefix_steps"]})
	r.line = _p(keep)
	return out


static func run_scene(mk: Callable, scene: String) -> Dictionary:
	var r := Mod616Run.open(mk, "mod616_%s" % scene, 1)
	var res := {"name": scene, "pre": []}
	match scene:
		"deep_shallow":
			r.lay(_p([9, 16]), 3)
			r.arm([1])
		"shallow_deep":
			r.lay(_p([9, 16, 26]), 0)
			res["pre"].append(r.go("setup"))
			r.lay(_p([16, 9, 1]), 3)
			r.arm([1])
		"back":
			r.lay(_p([9, 16]), 3)
			r.arm([1])
			res["pre"].append(r.go("out"))
			r.lay(_p([9, 1]), 3)
		"stop_vit":
			r.lay(_p([9, 16, 26]), 4)
			r.arm([1])
			res["nostop"] = Mod616Loss.plan(r.run, r.line)
			r.vit_at(1)
		"empty":
			r.lay(_p([9, 16]), 3)
		"pinned":
			r.lay(_p([9, 16]), 3)
			r.arm_pinned()
		"single":
			r.lay(_p([9, 16]), 3)
			r.arm([2])
		"split2":
			r.lay(_p([9, 16]), 4)
			r.arm([1, 1])
		"split3":
			r.lay(_p([9, 16]), 1)
			res["pre"].append(r.go("setup"))
			r.lay(_p([9, 1, 7]), 4)
			r.arm([1, 1])
		"gone":
			r.lay(_p([9, 16]), 4)
			r.arm([2, 0])
	res["seen"] = steps_seen(r)
	var before := r.snap()
	res["look_off"] = Mod616Run.look(Mod616Config.from({Mod616Config.KEY: false}), r.run, r.line)
	res["look_on"] = Mod616Run.look(Mod616Config.from({}), r.run, r.line)
	res["look_same"] = r.snap()["save"] == before["save"] and r.snap()["rng"] == before["rng"]
	res["op"] = r.go(scene)
	res["phase"] = Mod616Run.phase_name(int(r.run.phase))
	res["notes"] = r.notes.duplicate()
	r.close()
	return res


## 多报搜表：链上前 n 步 × 侵蚀档 0..4（只布置不走），对几组剩余层数比较逐步判与前缀估算
static func search(mk: Callable) -> Dictionary:
	var r := Mod616Run.open(mk, "mod616_search", 1)
	var rows: Array = []
	var best := {}
	for n in range(1, CHAIN.size() + 1):
		for e in range(0, 5):
			r.lay(_p(CHAIN.slice(0, n)), e)
			var q := Mod616Loss.plan(r.run, r.line)
			var k := int(q["sure"])
			var ps := int(q["prefix_steps"])
			for lefts in [[1], [2], [3], [2, 2], [3, 3]]:
				var v := Mod616Loss.verdict(lefts, k, int(q["maybe"]))
				var low := 99
				for l in lefts:
					low = mini(low, int(l))
				var pv := Mod616Loss.NONE if ps == 0 else (Mod616Loss.MAYBE if low <= ps else Mod616Loss.SAFE)
				var over := pv == Mod616Loss.MAYBE and v == Mod616Loss.SAFE
				rows.append({"n": n, "eroded": e, "depths": (q["rows"] as Array).map(func(x: Dictionary) -> int: return int((x["stops"] as Array)[0]["depth"]) if not (x["stops"] as Array).is_empty() else -9),
					"k": k, "prefix": ps, "lefts": lefts, "exact": v, "pre": pv, "over": over})
				if over and (best.is_empty() or n < int(best["n"]) or (n == int(best["n"]) and lefts.size() < (best["lefts"] as Array).size())):
					best = rows[rows.size() - 1]
	r.close()
	return {"rows": rows, "best": best}


## 小例枚举：剩余层数 1..3、一到三件，侵蚀 0..4 次；逐步判与合法分配枚举对得上
static func enum_table() -> Array:
	var out: Array = []
	var sets: Array = []
	for a in range(1, 4):
		sets.append([a])
		for b in range(a, 4):
			sets.append([a, b])
			for c in range(b, 4):
				sets.append([a, b, c])
	for lefts in sets:
		for k in range(0, 5):
			var v := Mod616Loss.verdict(lefts, k)
			var en := Mod616Loss.enumerate(lefts, k)
			var p := float(en["p_any"])
			var want := Mod616Loss.NONE if k == 0 else (Mod616Loss.SAFE if p < 0.000001 else (Mod616Loss.SURE if p > 0.999999 else Mod616Loss.MAYBE))
			out.append({"lefts": lefts, "k": k, "verdict": v, "seqs": en["seqs"], "min": en["min"], "max": en["max"], "p_any": p, "ok": v == want})
	return out
#endregion


func _go() -> void:
	var mk := make_game(root)
	md.append("# MOD-616 连走毁物按逐步深度判（真实地图屏）")
	md.append("")
	md.append("自由模式、进阶九、种子 7、出生点 1；关猎手。悬停 = 地图屏 `_on_node_hovered` 的原浮窗；走 = `walk_to` + `_walk_next`。")
	md.append("")
	for scene in SCENES:
		var h := run_scene(mk, scene)
		await process_frame
		_scene_md(h)
	var s := search(mk)
	await process_frame
	md.append("## 多报搜表（链 1 → 9 → 16 → 26 → 22）")
	md.append("")
	md.append("最小多报：%s" % JSON.stringify(s["best"]))
	md.append("")
	md.append("| 步数 | 侵蚀档 | 各步深度 | 逐步确定次数 | 前缀估算次数 | 剩余层数 | 逐步判 | 前缀判 | 多报 |")
	md.append("|---|---|---|---|---|---|---|---|---|")
	for x: Dictionary in s["rows"]:
		md.append("| %d | %d | %s | %d | %d | %s | %s | %s | %s |" % [x["n"], x["eroded"], str(x["depths"]), x["k"], x["prefix"], str(x["lefts"]), x["exact"], x["pre"], "是" if x["over"] else ""])
	md.append("")
	md.append("## 小例枚举")
	md.append("")
	md.append("| 剩余层数 | 次数 | 逐步判 | 合法序列 | 最少毁 | 最多毁 | 至少毁一件的概率 | 对得上 |")
	md.append("|---|---|---|---|---|---|---|---|")
	var bad := 0
	for x: Dictionary in enum_table():
		if not bool(x["ok"]):
			bad += 1
		md.append("| %s | %d | %s | %d | %d | %d | %.4f | %s |" % [str(x["lefts"]), x["k"], x["verdict"], x["seqs"], x["min"], x["max"], x["p_any"], "是" if x["ok"] else "否"])
	md.append("")
	md.append("枚举不一致：%d" % bad)
	var text := "\n".join(md) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()


func _scene_md(h: Dictionary) -> void:
	var op: Dictionary = h["op"]
	var q: Dictionary = op["plan"]
	md.append("## %s" % h["name"])
	md.append("")
	md.append(String(ABOUT[h["name"]]))
	md.append("")
	for n in h["notes"]:
		md.append("- %s" % n)
	for p: Dictionary in h["pre"]:
		md.append("- 先走 %s：侵蚀 %d 次、毁 %d 件，停在 %d" % [str(p["path"]), p["hits"], p["lost"], p["after"]["at"]])
	md.append("")
	md.append("| 步 | 点 | 侵蚀带 | 原浮窗（中） | 原浮窗（英） | 本卡（中） | 本卡（英） | 确定次数 | 前缀估算 |")
	md.append("|---|---|---|---|---|---|---|---|---|")
	for x: Dictionary in h["seen"]:
		md.append("| %d | %d | %d | %s | %s | %s | %s | %d | %d |" % [x["k"], x["id"], x["band"], _flat(x["host_zh"]), _flat(x["host_en"]), x["zh"], x["en"], x["sure"], x["prefix_steps"]])
	md.append("")
	var rows: Array = q["rows"]
	md.append("逐步：%s" % ", ".join(rows.map(func(x: Dictionary) -> String: return "%d@%s" % [x["id"], str((x["stops"] as Array).map(func(s: Dictionary) -> String: return "深%d·%d" % [s["depth"], s["hit"]]))])))
	md.append("")
	md.append("- 判：剩余层数 %s，停在第 %d 步（%s），确定侵蚀 %d、可能再多 %d → **%s**；前缀估算 %d 次 → %s；多报 %s" % [str(q["lefts"]), q["stop"], q["why"], q["sure"], q["maybe"], q["verdict"], q["prefix_steps"], q["prefix_verdict"], str(q["over"])])
	if h.has("nostop"):
		var ns: Dictionary = h["nostop"]
		md.append("- 不停时：确定侵蚀 %d → %s" % [ns["sure"], ns["verdict"]])
	md.append("- 一行：%s / %s" % [op["zh"], op["en"]])
	md.append("- 开关关：%s；判两次相同 %s，悬停两次相同 %s，存档不变 %s，随机流不变 %s，look 不动局面 %s" % [JSON.stringify(h["look_off"]), op["plan_same"], op["hover_same"], op["save_same"], op["rng_same"], h["look_same"]])
	md.append("- 实走：走了 %s，%d 步，侵蚀 %d 次，存活件加层 %d，毁 %d 件；停在 %d；阶段 %s；随机流 %s" % [op["went"], op["steps"], op["hits"], op["layers"], op["lost"], op["after"]["at"], h["phase"], op["after"]["rng"]])
	md.append("- 对得上：次数 %s、判 %s、停点 %s" % [op["hits_ok"], op["verdict_ok"], op["stop_ok"]])
	md.append("- 记录：%s" % JSON.stringify(op["log"]))
	md.append("")


static func _flat(s: String) -> String:
	var r := RegEx.create_from_string("\\[/?[^\\]]*\\]")
	return r.sub(s, "", true).replace("\n", " / ").replace("|", "/")
