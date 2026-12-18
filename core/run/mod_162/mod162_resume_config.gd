## MOD-162：正式续玩与历史回放各用哪份配置。围绕原 RunState.from_dict 的 current_switches、mod08_resuming、mod09_ledger：
## resume 正式续玩 = 必须给当前设置（显式空表也算给了，表示全按默认），交给原 from_dict 的 current_switches；
## replay 历史回放 = 不收设置，按局档里的原快照还原（旧档缺键照原默认）。两边都先复制局档和设置，不回写调用方的字典。
## rows 逐项给出有效值与来源（resume 的来源前缀 current:，replay 的前缀 snapshot:，后面是原服务记的细分：
## 物品键 cfg / legacy / default，进度键 key / legacy:<旧键> / invalid / default，模块开关 key / paused / default）。
## resuming 列出这次续玩重新打开的项（物品键取原 mod08_resuming，进度键与模块取局档里关着、现在开着的），停用期间不补算由原服务负责。
## 已记的事件账（mod09_ledger）两种方式都原样带回；与局中切换无关。
class_name Mod162ResumeConfig
extends RefCounted

const RESUME := "resume"
const REPLAY := "replay"
const PREFIX := "mod162:"
const X_NO_SETTINGS := PREFIX + "no_settings"   # 正式续玩没给当前设置（未传与空表不同）
const X_BAD_SAVE := PREFIX + "bad_save"         # 局档读不回（原 from_dict 返回空）


## 正式续玩。[param current] 必须是字典（空表 = 全按默认）；未传（null）拒绝，不偷偷退回原快照
static func resume(d: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase,
		current: Variant) -> Dictionary:
	if not current is Dictionary:
		return {"ok": false, "why": X_NO_SETTINGS, "state": null, "mode": RESUME}
	var cur: Dictionary = (current as Dictionary).duplicate(true)
	var s := RunState.from_dict(d.duplicate(true), chapter, items, enemies, sets, null, cur)
	if s == null:
		return {"ok": false, "why": X_BAD_SAVE, "state": null, "mode": RESUME}
	return {"ok": true, "why": "", "state": s, "mode": RESUME, "settings": cur, "paused_before": _paused_of(d)}


## 历史回放：只按局档里的原快照
static func replay(d: Dictionary, chapter: ChapterDef, items: ItemDatabase, enemies: EnemyDatabase, sets: SetDatabase) -> Dictionary:
	var s := RunState.from_dict(d.duplicate(true), chapter, items, enemies, sets, null, null)
	if s == null:
		return {"ok": false, "why": X_BAD_SAVE, "state": null, "mode": REPLAY}
	var snap: Variant = d.get("module_switches")
	return {"ok": true, "why": "", "state": s, "mode": REPLAY,
		"settings": (snap as Dictionary).duplicate(true) if snap is Dictionary else {}, "paused_before": _paused_of(d)}


## 局档里停着的模块（不含物品键、进度键：它们各有自己的快照）
static func _paused_of(d: Dictionary) -> Array:
	var out: Array = []
	if d.get("paused_modules") is Array:
		for key in d.paused_modules:
			if key is String and not String(key).contains("."):
				out.append(String(key))
	return out


## 逐项有效值与来源：[{key, group, value, source}]，按物品键、进度键、模块开关的顺序
static func rows(r: Dictionary) -> Array:
	var out: Array = []
	var s: RunState = r.get("state")
	if s == null:
		return out
	var pre := "current:" if String(r.get("mode", "")) == RESUME else "snapshot:"
	var keys8: Dictionary = s.mod08.get("keys", {}) if s.mod08.get("keys") is Dictionary else {}
	for key in Mod08ItemKeys.keys():
		var row: Dictionary = keys8.get(key, {}) if keys8.get(key) is Dictionary else {}
		out.append({"key": key, "group": "items", "value": s.item_on(key),
			"source": pre + String(row.get("source", Mod08ItemKeys.SRC_DEFAULT))})
	for key in Mod09Keys.ORDER:
		out.append({"key": String(key), "group": "progress", "value": s.progress_on(key),
			"source": pre + String(s.mod09.sources.get(key, "default"))})
	var settings: Dictionary = r.get("settings", {})
	var mods: Array = []
	for k in settings:
		var name := String(k)
		if not name.contains(".") and not mods.has(name):
			mods.append(name)
	for name in r.get("paused_before", []):
		if not mods.has(name):
			mods.append(name)
	mods.sort()
	var replaying := String(r.get("mode", "")) == REPLAY
	for name in mods:
		var src := "default"
		if settings.has(name):
			src = "key"
		elif replaying and (r.get("paused_before", []) as Array).has(name):
			src = "paused"     # 原快照的 paused_modules（旧档没写开关键时也按它停）
		out.append({"key": name, "group": "module", "value": not s.module_paused(StringName(name)), "source": pre + src})
	return out


## 这次续玩重新打开的项：物品键（原 mod08_resuming）、进度键（局档快照关、现在开）、模块（局档里停着、现在开着）
static func resuming(r: Dictionary, d: Dictionary) -> Dictionary:
	var s: RunState = r.get("state")
	var out := {"items": [], "progress": [], "modules": []}
	if s == null or String(r.get("mode", "")) != RESUME:
		return out
	for k in s.mod08_resuming:
		(out["items"] as Array).append(k)
	if d.get("mod09") is Dictionary:
		var was := Mod09Config.from_dict(d.mod09)
		for key in Mod09Keys.ORDER:
			if not was.on(key) and s.progress_on(key):
				(out["progress"] as Array).append(String(key))
	for key in _paused_of(d):
		if not s.module_paused(StringName(key)):
			(out["modules"] as Array).append(key)
	return out
