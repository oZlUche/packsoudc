## 468：独立编辑器的后台入口（作者 12-07：编辑器做成独立程序；界面是 Edge 窗口里的网页，这里只管读写、导入校验、同步）。
##
##   godot --headless --path <仓库> --script res://tools/editor_app/server.gd -- --port 47800 --token <随机串>
##
## 只听 127.0.0.1；每个 /api/ 请求都要带启动时给的 token（别的网页摸不到）。
## 关掉编辑器窗口后台一定退（作者 12-07）：页面关时发 bye → 几秒后退；一直收不到心跳也退；启动脚本盯着窗口进程，窗口没了也会结束这里。
## 不写 class_name、这一层也不按类名引用全局类：类缓存过期时先重写缓存再重开自己（和 DevNav 同一招）
extends SceneTree

const DevNavScript := preload("res://ui/dev_nav.gd")
const ClassCache := preload("res://tools/class_cache.gd")
const REBUILT := "cache-rebuilt"

var _backend: Node = null


func _initialize() -> void:
	Engine.max_fps = 30
	OS.low_processor_usage_mode = true
	var args := OS.get_cmdline_user_args()
	if not DevNavScript.stale_classes().is_empty() and not args.has(REBUILT):
		ClassCache.write(ClassCache.scan())
		var again := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"--script", "res://tools/editor_app/server.gd", "--"])
		again.append_array(args)
		again.append(REBUILT)
		OS.create_process(OS.get_executable_path(), again)
		quit()
		return
	_backend = (load("res://tools/editor_app/backend.gd") as GDScript).new()
	_backend.set("port", int(_arg(args, "--port", "47800")))
	_backend.set("token", _arg(args, "--token", ""))
	root.add_child.call_deferred(_backend)


static func _arg(args: PackedStringArray, key: String, fallback: String) -> String:
	var i := args.find(key)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else fallback
