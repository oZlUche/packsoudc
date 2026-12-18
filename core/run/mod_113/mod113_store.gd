## MOD-113：可存读的盘（替身）。键 → JSON 文本；写失败可注入。重启 = 只留盘上的内容。
class_name Mod113Store
extends RefCounted

var disk: Dictionary = {}
var fail_writes: Array = []       # 这些键的下一次写失败（不落盘）
var unreadable: Array = []        # 读这些键当作读不出


func write(key: String, value: Variant) -> bool:
	if fail_writes.has(key):
		fail_writes.erase(key)
		return false
	disk[key] = JSON.stringify(value)
	return true


func erase(key: String) -> bool:
	if fail_writes.has(key):
		fail_writes.erase(key)
		return false
	disk.erase(key)
	return true


## 没有 = null；读不出 = {"__unreadable": true}
func read(key: String) -> Variant:
	if unreadable.has(key):
		return {"__unreadable": true}
	if not disk.has(key):
		return null
	return JSON.parse_string(String(disk[key]))


func has(key: String) -> bool:
	return disk.has(key)
