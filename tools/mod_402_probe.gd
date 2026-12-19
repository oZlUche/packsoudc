## MOD-402 子进程：按参数里的顺序切界面语言取样，结果以「MOD402:<十六进制 UTF-8 JSON>」一行打出。只在这个进程里改 UiText.lang，
## 不读不写用户设置，不改共享表。由 [method Mod402CountForms.run_isolated] 调：
##     godot --headless --path . --script res://tools/mod_402_probe.gd -- zh,en,zh
extends CliTool

const M := preload("res://core/run/mod_402/mod402_count_forms.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var langs: Array = []
	if not args.is_empty():
		for l in String(args[0]).split(",", false):
			langs.append(l)
	if langs.is_empty():
		langs = ["zh", "en", "zh"]
	print(M.MARK + JSON.stringify(M.probe(langs)).to_utf8_buffer().hex_encode())
	finish(0)
