## 426 第二批：元素灵、软泥怪进魔法废墟以后，每局从它们身上能掉多少晶石 —— 接着 414 的供给表（[code]tools/rune_supply_survey.gd[/code]）看。
## 三档难度（A0 / A4 / A8 代表）× 魔法废墟小型、中型，每档 N 个种子照正式开局生成地图，
## 数每局有几只元素灵、几只软泥怪，再按正式掉落规则（[method DropResolver.owned_chance]，没有局内加成）算身上的东西掉落的期望：
## 魔晶石（带 crystal + part 标签）、晶石素材（替身，必掉）、毒泥。假设每只都打、都打赢 —— 是上限。
##
##     godot --headless --path . --script res://tools/elemental_supply_survey.gd -- [--n=100] [--out=路径.md]
extends CliTool

const LEVELS: Array[String] = ["normal", "ascension_4", "ascension_8"]
const CASES: Array = [["free_mode", "small"], ["free_mode", "medium"]]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var n := int(opts.get("n", "100"))
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var md := "# 元素灵与软泥怪的掉落（每档 %d 个种子，每只都打赢的上限）\n\n" % n
	md += "| 地图 | 难度 | 元素灵/局 | 软泥怪/局 | 魔晶石期望/局 | 晶石素材/局 | 毒泥期望/局 |\n|---|---|---|---|---|---|---|\n"
	for c in CASES:
		var ch := ContentPaths.load_asset("chapters", String(c[0])) as ChapterDef
		for lv in LEVELS:
			var diff := ContentPaths.load_asset("difficulties", lv) as DifficultyDef
			var t := {"maps": 0, "spirit": 0, "ooze": 0, "mc": 0.0, "raw": 0.0, "sludge": 0.0}
			for seed_ in range(1, n + 1):
				var s := RunState.start(ch, seed_, items, enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], diff, {}, StringName(c[1]))
				if s == null:
					continue
				_count(s, t, enemies)
				s.dispose()
			var m := maxf(1.0, float(t["maps"]))
			md += "| %s %s | %s | %.2f | %.2f | %.2f | %.2f | %.2f |\n" % [c[0], c[1], lv, t["spirit"] / m, t["ooze"] / m, t["mc"] / m, t["raw"] / m, t["sludge"] / m]
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 " + out)
	print(md)
	finish(0)


func _count(s: RunState, t: Dictionary, enemies: EnemyDatabase) -> void:
	t["maps"] += 1
	var rule := s.drop_rule
	for id in s.map.node_ids():
		var content: Dictionary = s.map.get_node(id).content
		if not EnemyKit.has_enemy(content):
			continue
		var def := enemies.enemy(StringName(String(content["enemy"])))
		if def == null or not (def.species == &"elemental" or def.species == &"ooze"):
			continue
		t["spirit" if def.species == &"elemental" else "ooze"] += 1
		for raw in content.get("items", []):
			var e := raw as Dictionary
			var d := s.items.get_def(StringName(String(e.get("id", ""))))
			if d == null:
				continue
			var p := 1.0 if bool(e.get("carried", false)) else DropResolver.owned_chance(rule, null, d)
			if d.tags.has(&"crystal") and d.tags.has(&"part"):
				t["mc"] += p
			elif d.id == &"ooze_sludge":
				t["sludge"] += p
			elif d.tags.has(&"magic"):
				t["raw"] += p
