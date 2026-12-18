## MOD-138：资源点手选的开关（本卡自己的一项）加 MOD-06 的地图开关（只读其中的 map.search）。
##
## map.resource_pick：没写 = 开（照宿主 RunState.resource_pick，倾向开了才有手选）；写了布尔照写的；写了非布尔 = 只停这一项（关，原因 invalid）。
## 搜索关了，手选跟着关（原因 requires:map.search），资源点上开搜索的选项一律拒，不借资源选项开搜。
class_name Mod138Config
extends RefCounted

const PICK := &"map.resource_pick"

var m06: Mod06Config = null
var pick: bool = true
var source: String = "default"
var reason: String = ""
var raw: Dictionary = {}


static func from(p_raw: Variant) -> Mod138Config:
	var c := Mod138Config.new()
	c.raw = (p_raw as Dictionary).duplicate(true) if p_raw is Dictionary else {}
	c.m06 = Mod06Config.from(c.raw)
	if c.raw.has(String(PICK)):
		var v: Variant = c.raw[String(PICK)]
		if v is bool:
			c.pick = v
			c.source = "key"
			c.reason = "" if v else "disabled"
		else:
			c.pick = false
			c.source = "invalid"
			c.reason = "invalid"
	if c.pick and not c.search_on():
		c.pick = false
		c.reason = "requires:" + String(Mod06Keys.SEARCH)
	return c


func search_on() -> bool:
	return m06 == null or m06.on(Mod06Keys.SEARCH)


func pick_on() -> bool:
	return pick


func query() -> Dictionary:
	return {"search": search_on(), "pick": pick, "source": source, "reason": reason}


func to_dict() -> Dictionary:
	return raw.duplicate(true)
