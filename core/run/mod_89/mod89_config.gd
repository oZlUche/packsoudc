## MOD-89：待领接口一个开关 upgrade.inbox。没写 = 开；false 关；非布尔只停本项（invalid）；MOD-31 不在 = absent；
## 未知键原样留、不启用。关着：新机会不收（交回原流程），旧机会留在队里不删、暂不能领，重开后照旧按顺序领。
class_name Mod89Config
extends RefCounted

const KEY := "upgrade.inbox"

var raw: Dictionary = {}
var effective := true
var reason := ""
var source := "default"
var unknown: Dictionary = {}


static func present() -> bool:
	return ResourceLoader.exists("res://core/run/mod_31/mod31_ledger.gd") and Mod31Keys.present()


static func from(r: Variant, have: Variant = null) -> Mod89Config:
	var c := Mod89Config.new()
	c.raw = (r as Dictionary).duplicate(true) if r is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	if c.raw.has(KEY):
		var v: Variant = c.raw[KEY]
		if v is bool:
			c.source = "key"
			c.effective = v
			c.reason = "" if v else "disabled"
		else:
			c.source = "invalid"
			c.effective = false
			c.reason = "invalid"
	if not (present() if have == null else bool(have)):
		c.effective = false
		c.reason = "absent"
	return c


func on() -> bool:
	return effective


func why() -> String:
	return reason
