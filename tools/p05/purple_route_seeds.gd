## P05-3 紫档同批（Codex 验证方式.md「每种规则组合一条代表路线」）：给紫档产物找实走种子。
## 走法同 tests/run/test_p05_purple.gd run_route：GameFlow 开局（构筑小样 + 标准套装）→ 首个普通搜索点关遇敌搜三次 →
## 翻出目标就放进背包 → 走到付得起、没关的最近撤离点 → 真实撤离 → 看结算认证里有没有它。
## 用法：godot --headless --path . -s res://tools/p05/purple_route_seeds.gd -- <输出 tsv 绝对路径> <起始种子> <终止种子> <定义 id>...
extends SceneTree

const F := preload("res://tests/run/test_p04_flow.gd")
const P := preload("res://tests/run/test_p05_purple.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_purple_seeds"


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 4:
		push_error("用法：<输出 tsv> <起始种子> <终止种子> <定义 id>...")
		quit(2)
		return
	var out_path := args[0]
	var lo := int(args[1])
	var hi := int(args[2])
	var wanted: Array[StringName] = []
	for i in range(3, args.size()):
		wanted.append(StringName(args[i]))
	var c := P00._content()
	var lines: Array[String] = ["种子\t翻出\t结果"]
	for seed_value in range(lo, hi + 1):
		var f := S.flow(c, SLOT, 0.0)
		f.smith_recipes = SmithRecipeDef.load_all()
		f.chapters = GameFlow.load_chapters()
		f.skip_prologue()
		var ch := c.chapter.duplicate() as ChapterDef
		ch.build_sample = true
		var s := f.begin(ch, load(P.KIT) as LoadoutDef, seed_value)
		if s == null:
			S.cleanup(SLOT)
			continue
		if s.phase == RunState.Phase.PICK_SPAWN:
			f.pick_spawn(s.map.entry_ids[0])
		var hit: ItemInstance = null
		for inst in F._dig(s):
			if wanted.has((inst as ItemInstance).def.id):
				hit = inst
		if hit == null:
			s.dispose()
			S.cleanup(SLOT)
			continue
		s.events.current_search.leave()
		S.settle(f)
		P._take(s, hit)
		var why := ""
		if not P._put(s, hit):
			why = "放不进背包"
		else:
			var target := P._reachable_extract(s)
			if target < 0:
				why = "没有付得起的撤离点"
			elif not S.walk_to(f, target, GameFlow.Screen.EVENT) or s.is_over():
				why = "路上没走到（%s）" % s.end_reason if s.is_over() else "路上没走到"
			elif not s.board.has_item(hit.uid):
				why = "到了撤离点，背包里没它了"
			elif not f.extract():
				why = "撤离失败"
			else:
				var r: RunResult = f.result
				why = "认证 %s" % ",".join(r.extracted_found) if r != null else "没有结算"
		lines.append("%d\t%s\t%s" % [seed_value, hit.def.id, why])
		print("%d %s %s" % [seed_value, hit.def.id, why])
		S.cleanup(SLOT)
	var fh := FileAccess.open(out_path, FileAccess.WRITE)
	fh.store_string("\n".join(lines) + "\n")
	fh.close()
	quit(0)
