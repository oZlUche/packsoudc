## 467（作者 12-07）：编辑器单独打开（双击项目根的「百科编辑器.bat」「道具编辑器.bat」）时要的几样 ——
## 窗口能拉大、标题写清是哪个编辑器；【保存并同步】把这次改过的文件推到仓库；新字有没有在字体子集里。
##
## 同步**不碰作者手上的分支**：用一份临时索引（`.godot/` 下，本来就不进仓库），以远端的 [constant SYNC_BRANCH]（没有就用当前 HEAD）
## 为底，只放进这次改过的那几个文件，`commit-tree` 出一个提交，推到 [constant SYNC_BRANCH]。
## 作者工作区里的文件不动、当前分支不动、不合并 main（作者 12-05 起合并要他点头）
class_name StandaloneEditor
extends RefCounted

## 编辑器推上去的分支
const SYNC_BRANCH := "editor-sync"
## 临时索引（`.godot/` 不进仓库）
const INDEX_FILE := "res://.godot/editor_sync_index"
## 字体子集的字集（[code]tools/font_charset.py[/code] 写的，一行一个字）
const CHARSET := "res://assets/fonts/charset.txt"

static var _charset: Dictionary = {}


## 这个编辑器是不是被直接打开的（不是从启动器 / 游戏里切进来的）：是就把窗口放开、标题换成编辑器的名字
static func setup(editor: Control, title: String) -> void:
	_apply.call_deferred(editor, title)     # 主场景的 current_scene 要等它进树之后才设好


static func _apply(editor: Control, title: String) -> void:
	if not is_instance_valid(editor) or not editor.is_inside_tree() or editor.get_tree().current_scene != editor:
		return
	var w := editor.get_window()
	w.title = title
	w.unresizable = false
	editor.set_meta(&"standalone_title", title)
	# 467 补充三：关窗口先问（有没存的改动时）；编辑器自己接 NOTIFICATION_WM_CLOSE_REQUEST
	editor.get_tree().auto_accept_quit = false


## 单独打开的才有：窗口标题的底（「百科编辑器」）；不是单独打开的返回空串
static func title_of(editor: Control) -> String:
	return String(editor.get_meta(&"standalone_title", ""))


## 仓库根（本机路径）
static func repo_root() -> String:
	return ProjectSettings.globalize_path("res://").trim_suffix("/")


## `res://` 路径 → 仓库里的相对路径
static func repo_path(res_path: String) -> String:
	return res_path.trim_prefix("res://")


## 在仓库根跑一条 git。返回 {code, out}
static func git(args: Array) -> Dictionary:
	var output: Array = []
	var full := PackedStringArray(["-C", repo_root()])
	for a in args:
		full.append(String(a))
	var code := OS.execute("git", full, output, true)
	return {"code": code, "out": "".join(output).strip_edges()}


## 把 [param paths]（`res://` 路径；删掉的文件也算）推到 [constant SYNC_BRANCH]。返回 {ok, text}
static func sync(paths: Array, message: String) -> Dictionary:
	if paths.is_empty():
		return {"ok": false, "text": "这次还没有保存过任何改动"}
	if int(git(["rev-parse", "--is-inside-work-tree"])["code"]) != 0:
		return {"ok": false, "text": "这里不是 git 仓库，或电脑上没装 git"}
	git(["fetch", "origin", SYNC_BRANCH])     # 远端还没有这个分支时会失败，没关系
	var base := git(["rev-parse", "--verify", "origin/%s^{commit}" % SYNC_BRANCH])
	if int(base["code"]) != 0:
		base = git(["rev-parse", "--verify", "HEAD^{commit}"])
	if int(base["code"]) != 0:
		return {"ok": false, "text": "读不到当前提交：" + String(base["out"])}
	var base_id := String(base["out"])
	var index := ProjectSettings.globalize_path(INDEX_FILE)
	DirAccess.remove_absolute(index)
	OS.set_environment("GIT_INDEX_FILE", index)
	var tree := {}
	var fail := ""
	var r := git(["read-tree", base_id])
	if int(r["code"]) != 0:
		fail = String(r["out"])
	else:
		for p in paths:
			# 一个一个加：删掉的、底里本来就没有的文件 add 会报「对不上路径」，跳过就是
			git(["add", "-A", "--", repo_path(String(p))])
		tree = git(["write-tree"])
	OS.unset_environment("GIT_INDEX_FILE")
	DirAccess.remove_absolute(index)
	if fail != "":
		return {"ok": false, "text": "git read-tree 失败：" + fail}
	if int(tree["code"]) != 0:
		return {"ok": false, "text": "git write-tree 失败：" + String(tree["out"])}
	var base_tree := String(git(["rev-parse", base_id + "^{tree}"])["out"])
	if String(tree["out"]) == base_tree:
		return {"ok": true, "text": "仓库里已经是这个样子，不用再推"}
	var commit := git(["commit-tree", String(tree["out"]), "-p", base_id, "-m", message])
	if int(commit["code"]) != 0:
		return {"ok": false, "text": "git commit-tree 失败（没设 user.name / user.email？）：" + String(commit["out"])}
	var push := git(["push", "origin", "%s:refs/heads/%s" % [String(commit["out"]), SYNC_BRANCH]])
	if int(push["code"]) != 0:
		return {"ok": false, "text": "推送失败：" + String(push["out"])}
	return {"ok": true, "text": "已推到仓库分支 %s（提交 %s）。合并进 main 要你点头" % [SYNC_BRANCH, String(commit["out"]).left(7)]}


## [param text] 里字体子集没有的字（去重、按出现先后）。新字要在云端重裁字体（`font_charset.py` + `subset_fonts.sh`）
static func missing_glyphs(text: String) -> String:
	if _charset.is_empty():
		var f := FileAccess.open(CHARSET, FileAccess.READ)
		if f == null:
			return ""
		for line in f.get_as_text().split("\n", false):
			if line != "":
				_charset[line] = true
	var seen := {}
	var out := ""
	for ch in text:
		if ch.unicode_at(0) < 0x80 or ch == "\n" or ch == "\t" or seen.has(ch) or _charset.has(ch):
			continue
		seen[ch] = true
		out += ch
	return out


## 在后台跑一次 `--headless --import`，导完才退（新插进来的图要导入游戏里才读得到；`.import` 文件也要一起推）
static func import_assets() -> int:
	var output: Array = []
	return OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--path", repo_root(), "--import"]), output, true)


## 读一张盘上的 png 当贴图（没导入的也读得到 —— 编辑器里刚插进来的图预览用）
static func texture_from_file(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path) and FileAccess.file_exists(res_path + ".import"):
		return load(res_path) as Texture2D
	var img := Image.load_from_file(ProjectSettings.globalize_path(res_path))
	return ImageTexture.create_from_image(img) if img != null else null
