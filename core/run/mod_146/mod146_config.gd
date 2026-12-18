## MOD-146：本卡一个独立键 [constant KEY]（首次取得的附属登记：本层回执与通知行）。未写 = 开；非布尔 = invalid，只停这一项。
## 关了只停本层的附属登记；原对账（来源、已对账实例、信仰的取得记点）照原规则走，实物、资金、已知来源都不动。
class_name Mod146Config
extends RefCounted

const KEY := &"stats.first_acquired"

var raw: Variant = null
var enabled := true
var reason := ""


static func from(src: Variant) -> Mod146Config:
	var c := Mod146Config.new()
	var d: Dictionary = src if src is Dictionary else {}
	if d.has(String(KEY)):
		c.raw = d[String(KEY)]
		if c.raw is bool:
			c.enabled = c.raw
			c.reason = "" if c.enabled else "disabled"
		else:
			c.enabled = false
			c.reason = "invalid"
	return c


func to_dict() -> Dictionary:
	return {} if raw == null else {String(KEY): raw}
