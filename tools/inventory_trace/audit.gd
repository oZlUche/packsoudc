extends SceneTree
## 离线复核拖放采集，不依赖采集器自己写入的 audit、fails 或 risks。

const Events = preload("events.gd")
const Ownership = preload("ownership.gd")
const STEPS := ["before", "held", "immediate", "released", "resolved", "next", "regrab", "regrab_cancel"]
const CONTAINERS := ["a", "b", "hand", "stash"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1 or not FileAccess.file_exists(args[0]):
		printerr("用法：godot --headless --script tools/inventory_trace/audit.gd -- <回放.json>")
		quit(2)
		return
	var parsed := JSON.new()
	if parsed.parse(FileAccess.get_file_as_string(args[0])) != OK or not parsed.data is Dictionary:
		printerr("需要 JSON 对象")
		quit(2)
		return
	var report := audit(parsed.data)
	print(JSON.stringify(report))
	quit(report.exit_code)


# JSON 默认用浮点数表示数字，拒绝精度无法保证的 UID。
static func _normalize(values: Array) -> void:
	for i in values.size():
		var v: Variant = values[i]
		if v is Array:
			_normalize(v)
		elif v is float and absf(v) <= 9007199254740991.0 and floor(v) == v:
			values[i] = int(v)


static func _ids(values: Variant) -> bool:
	if not values is Array:
		return false
	_normalize(values)
	for uid in values:
		if not uid is int or uid <= 0:
			return false
	return true


static func _inspect(row: Dictionary, label: String, findings: Array) -> String:
	for key in ["events", "callback_hand", "uids"]:
		if not row.get(key) is Array:
			return key
	if not _ids(row.uids) or row.uids.is_empty():
		return "uids"
	var known := {}
	for uid in row.uids:
		if known.has(uid):
			return "uids"
		known[uid] = true
	if not row.get("snaps") is Dictionary:
		return "snaps"
	var frames := []
	for step in STEPS:
		var frame: Variant = row.snaps.get(step)
		if not frame is Dictionary:
			return step
		for key in CONTAINERS:
			if not _ids(frame.get(key)):
				return step + "." + key
		frames.append(frame)
	_normalize(row.events)
	_normalize(row.callback_hand)
	var err := Events.check(row.events, row.callback_hand)
	if err == "":
		for event in row.events:
			var ids: Array = event[1] if event[0] == "displaced" else [event[1]]
			for uid in ids:
				if not known.has(uid):
					err = "事件引用清单外 UID %d" % uid
					break
			if err != "":
				break
	if err != "":
		findings.append({"case": label, "event_error": err})
	for problem in Ownership.check(row.uids, frames):
		problem["case"] = label
		problem["step"] = STEPS[problem.frame]
		findings.append(problem)
	return ""


static func audit(data: Dictionary) -> Dictionary:
	if not data.get("rounds") is Array or data.rounds.is_empty():
		return {"exit_code": 2, "invalid": "rounds"}
	var findings := []
	var cases := 0
	for i in data.rounds.size():
		var entry: Variant = data.rounds[i]
		if not entry is Dictionary:
			return {"exit_code": 2, "invalid": "rounds[%d]" % i}
		for group in ["live", "constructed"]:
			var rows: Variant = entry.get(group)
			var path := "rounds[%d].%s" % [i, group]
			if not rows is Dictionary or rows.is_empty():
				return {"exit_code": 2, "invalid": path}
			for key in rows:
				var label := path + "." + str(key)
				if not rows[key] is Dictionary:
					return {"exit_code": 2, "invalid": label}
				var invalid := _inspect(rows[key].duplicate(true), label, findings)
				if invalid != "":
					return {"exit_code": 2, "invalid": label + "." + invalid}
				cases += 1
	return {"exit_code": 0 if findings.is_empty() else 1, "cases": cases, "findings": findings}
