## 468：独立编辑器后台 —— 路由、静态文件、心跳、同步。各编辑器的接口在 codex_api.gd 等里。
## 由 server.gd 在类缓存确认好之后按路径 load，这里可以放心用全局类
extends Node

const HttpServer := preload("res://tools/editor_app/http_server.gd")
## 每个编辑器一份接口（`/api/<名>/...`），用到才建（读道具库、事件这些要一两秒，只开百科时不用等事件的）
const API_SCRIPTS := {
	"codex": "res://tools/editor_app/codex_api.gd",
	"events": "res://tools/editor_app/events_api.gd",
	"items": "res://tools/editor_app/items_api.gd",
}
const WEB_DIR := "res://tools/editor_app/web/"
## 启动脚本读它找端口和 token（.godot/ 不进仓库）
const LOCK_FILE := "res://.godot/editor_app.json"
## 页面每 5 秒一次心跳；这么久都没有 = 窗口没了（Edge 把后台窗口的计时器压到一分钟一次，留足余量）
const HEARTBEAT_TIMEOUT := 180.0
## 起来之后这么久都没有页面来 = 窗口没开成
const FIRST_CONTACT_TIMEOUT := 120.0
## 页面说 bye 之后再等这么久（刷新页面会马上又来；同时开着别的编辑器窗口的话，它的心跳 5 秒一次会把这里续上）
const BYE_GRACE := 12.0
## /res/ 只放这些目录（图、字体）
const RES_PREFIXES := ["assets/"]
const TYPES := {
	"html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8",
	"json": "application/json; charset=utf-8", "txt": "text/plain; charset=utf-8", "svg": "image/svg+xml",
	"png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg", "webp": "image/webp",
	"otf": "font/otf", "ttf": "font/ttf", "woff2": "font/woff2",
}

var port := 47800
var token := ""
## 这次存过 / 删过的文件（res:// 路径），【保存并同步】推它们
var touched: Dictionary = {}
var _http: Node = null
var _apis: Dictionary = {}
var _since_contact := 0.0
var _contacted := false
var _bye_left := -1.0
## 后台导入新图的进程（-1 = 没在导）
var _import_pid := -1


func _ready() -> void:
	_http = HttpServer.new()
	_http.set("handler", _handle)
	add_child(_http)
	var bound := -1
	for p in range(port, port + 20):
		if _http.call("listen", p) == OK:
			bound = p
			break
	if bound < 0:
		push_error("editor_app: 端口 %d 起都被占了" % port)
		get_tree().quit(1)
		return
	port = bound
	var lock := FileAccess.open(LOCK_FILE, FileAccess.WRITE)
	if lock != null:
		lock.store_string(JSON.stringify({"port": port, "token": token, "pid": OS.get_process_id()}))
		lock.close()
	print("editor_app: http://127.0.0.1:%d/" % port)


func _process(delta: float) -> void:
	_since_contact += delta
	if _bye_left >= 0.0:
		_bye_left -= delta
		if _bye_left < 0.0:
			_quit("窗口关了")
			return
	if _since_contact > (HEARTBEAT_TIMEOUT if _contacted else FIRST_CONTACT_TIMEOUT):
		_quit("太久没有心跳")
	if _import_pid > 0 and not OS.is_process_running(_import_pid):
		_import_pid = -1
		_drop_orphan_imports()


func _quit(why: String) -> void:
	print("editor_app: 退出（%s）" % why)
	_http.call("stop")
	var lock := FileAccess.open(LOCK_FILE, FileAccess.READ)
	if lock != null:
		var data = JSON.parse_string(lock.get_as_text())
		lock.close()
		if data is Dictionary and int((data as Dictionary).get("pid", 0)) == OS.get_process_id():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(LOCK_FILE))
	get_tree().quit()


## 新图要导入游戏里才读得到（`.import` 也要跟着推）：后台跑一次，不挡界面
func import_assets() -> void:
	if _import_pid > 0 and OS.is_process_running(_import_pid):
		return
	_import_pid = OS.create_process(OS.get_executable_path(),
		PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"]))


## 导入的时候那张图已经被删了（插了图又删掉那一页）：导入留下的 `.import` 没有主人，删掉
func _drop_orphan_imports() -> void:
	for p in touched.keys():
		var src := String(p)
		if src.get_extension() == "png" and not FileAccess.file_exists(src) and FileAccess.file_exists(src + ".import"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(src + ".import"))


func importing() -> bool:
	return _import_pid > 0 and OS.is_process_running(_import_pid)


#region 路由
func _handle(method: String, path: String, query: Dictionary, headers: Dictionary, body: PackedByteArray) -> Dictionary:
	if path.begins_with("/api/"):
		if token != "" and String(headers.get("x-token", query.get("t", ""))) != token:
			return reply({"error": "token"}, 403)
		_contacted = true
		_since_contact = 0.0
		_bye_left = -1.0
		var data = {}
		if body.size() > 0:
			data = JSON.parse_string(body.get_string_from_utf8())
			if data == null:
				return reply({"error": "body 不是 JSON"}, 400)
		return _api(method, path.substr(5), data if data is Dictionary else {})
	if method != "GET":
		return reply({"error": "method"}, 405)
	if path == "/" or path == "":
		path = "/codex.html"
	if path.begins_with("/res/"):
		var rel := path.substr(5)
		if rel.contains("..") or not RES_PREFIXES.any(func(p: String) -> bool: return rel.begins_with(p)):
			return reply({"error": "not allowed"}, 403)
		return _file("res://" + rel)
	if path.contains(".."):
		return reply({"error": "not allowed"}, 403)
	return _file(WEB_DIR + path.trim_prefix("/"))


func _api(method: String, route: String, data: Dictionary) -> Dictionary:
	match route:
		"ping":
			return reply({"ok": true, "touched": touched.size(), "importing": importing()})
		"bye":
			_bye_left = BYE_GRACE
			return reply({"ok": true})
		"sync":
			return _sync(String(data.get("message", "")))
	var slash := route.find("/")
	var api := _api_for(route.left(slash)) if slash > 0 else null
	if api != null:
		var r = api.call("handle", method, route.substr(slash + 1), data)
		if r is Dictionary:
			return r
	return reply({"error": "没有这个接口：" + route}, 404)


func _api_for(api_name: String) -> Object:
	if not _apis.has(api_name) and API_SCRIPTS.has(api_name):
		_apis[api_name] = (load(API_SCRIPTS[api_name]) as GDScript).new(self)
	return _apis.get(api_name, null)


## 道具存了 / 删了：别的接口读过的道具库作废，下次用到时重建
func forget_others(keep: String) -> void:
	for k in _apis.keys():
		if k != keep:
			_apis.erase(k)


func _sync(message: String) -> Dictionary:
	if importing():
		OS.delay_msec(100)
		while importing():     # 新图的 .import 要一起推：等导完
			OS.delay_msec(200)
	var paths: Array = []
	for p in touched.keys():
		paths.append(p)
		var imp := String(p) + ".import"
		if String(p).get_extension() in ["png", "jpg", "jpeg", "webp"] and FileAccess.file_exists(imp) and not touched.has(imp):
			paths.append(imp)
	var r := StandaloneEditor.sync(paths, message if message != "" else "编辑器同步：%d 个文件" % paths.size())
	if bool(r.get("ok", false)):
		touched.clear()
	return reply(r)


static func reply(data: Variant, status: int = 200) -> Dictionary:
	return {"status": status, "type": TYPES["json"], "body": JSON.stringify(data, "", false).to_utf8_buffer()}     # 不排键：JSON 里字典的先后要原样回到盘上


static func _file(res_path: String) -> Dictionary:
	if not FileAccess.file_exists(res_path):
		return reply({"error": "没有这个文件"}, 404)
	return {"status": 200, "type": TYPES.get(res_path.get_extension().to_lower(), "application/octet-stream"),
		"body": FileAccess.get_file_as_bytes(res_path)}
#endregion
