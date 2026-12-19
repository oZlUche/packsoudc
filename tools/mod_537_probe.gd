## MOD-537 子进程：拿本卡第 N 套配置、种子 S 只试一次，在真正的类型分配之前先用 Mod537TypeSteps 重放一遍，
## 结果以「MOD537:<十六进制 UTF-8 JSON>」一行打出。配额下限凑不齐会让配额那一步原地打转：那时先打一行卡住的现场，
## 进程由父进程限时收掉。不写文件。由 [method Mod537TypeSurvey.child] 调：
##     timeout 20 godot --headless --path . --script res://tools/mod_537_probe.gd -- <配置下标> <种子>
extends CliTool

const S := preload("res://core/run/mod_537/mod537_type_survey.gd")
const STEPS := preload("res://core/run/mod_537/mod537_type_steps.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var cfgs := S.configs()
	if args.size() < 2 or int(args[0]) < 0 or int(args[0]) >= cfgs.size():
		print(STEPS.MARK + JSON.stringify({"error": "bad args"}).to_utf8_buffer().hex_encode())
		finish(1)
		return
	var cfg: RingMapConfig = cfgs[int(args[0])][1]
	var gen = S.GEN.new()
	gen.on_capture = func(t: Dictionary) -> void:
		var res := S.replay(cfg, gen, t.pre, t.seed, t.state, false, true)
		print(STEPS.MARK + JSON.stringify(S.brief(res)).to_utf8_buffer().hex_encode())
	var rng := RandomNumberGenerator.new()
	rng.seed = MapGenerator.derive_seed(int(args[1]), 0)
	gen.build(cfg, rng)
	finish(0)
