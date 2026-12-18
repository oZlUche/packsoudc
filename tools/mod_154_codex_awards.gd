## MOD-154：图鉴 × 成就四组合的真实撤离对照 + 各成就资格闸门（只读输出）。
##
##     godot --headless --path . --script res://tools/mod_154_codex_awards.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_154_codex_awards.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const A := preload("res://core/run/mod_154/mod154_awards.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func table() -> String:
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var combos := [["图鉴开 成就开", true, true], ["图鉴关 成就开", false, true], ["图鉴开 成就关", true, false], ["图鉴关 成就关", false, false]]
	var lines: Array[String] = ["| 组合 | 图鉴条数 | 本局点亮 | 纱布计数 | 成就 | 新解锁 | 资格闸门（结算后） |", "|---|---|---|---|---|---|---|"]
	var t := TestCase.new()
	var n := 0
	for cb in combos:
		n += 1
		var f := T._flow(c, "tool%d" % n, {M.KEY_CODEX: cb[1], M.KEY_ACHIEVEMENTS: cb[2]})
		for i in 8:
			f.meta.codex["old_%d" % i] = 1
		f.meta.codex["bandage"] = 1
		var un0 := f.meta.unlocks.size()
		var out := {}
		T._extract(t, c, f, seed_, out)
		var gates: Array = []
		for r in A.view(f)["rows"]:
			gates.append("%s=%s" % [r["id"], r["gate"]])
		var ach: Array = f.meta.achievements.keys()
		ach.sort()
		lines.append("| %s | %d | %d | %d | %s | %d | %s |" % [cb[0], f.meta.codex.size(), int(f.last_absorbed.get("lit", 0)),
			int(f.meta.codex.get("bandage", 0)), ", ".join(ach) if not ach.is_empty() else "—", f.meta.unlocks.size() - un0, " ".join(gates)])
		S.cleanup(T.PREFIX + "tool%d" % n)
	return "\n".join(lines) + "\n"
