## MOD-513 子进程：在给定的隔离目录里跑一个预设文件样例，结果以「MOD513:<十六进制 UTF-8 JSON>」一行打出，
## 引擎错误照常打到输出里由父进程收。只读写参数给的目录，用完删掉。由 [method Mod513PresetFile.run_case] 调：
##     godot --headless --path . --script res://tools/mod_513_probe.gd -- <样例> <隔离目录>
extends CliTool

const M := preload("res://core/run/mod_513/mod513_preset_file.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2 or not String(args[1]).begins_with(OS.get_temp_dir()):
		print(M.MARK + JSON.stringify({"error": "bad args"}).to_utf8_buffer().hex_encode())
		finish(1)
		return
	print(M.MARK + JSON.stringify(M.probe(String(args[0]), String(args[1]))).to_utf8_buffer().hex_encode())
	finish(0)
