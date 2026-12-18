## MOD-289 开关：reward.freeze_detail（事件奖励冻结、显示与扣款的对账明细，缺省开）。关了只停明细与核对：照原 NodeEvents.choose 直走，交付与扣款一样。
## 写了非布尔：只停明细（invalid）。未知键原样留。
class_name Mod289Config
extends RefCounted

const KEY := "reward.freeze_detail"
const VERSION := 1

var raw: Dictionary = {}
var unknown: Dictionary = {}


static func from(cfg: Variant) -> Mod289Config:
	var c := Mod289Config.new()
	c.raw = (cfg as Dictionary).duplicate(true) if cfg is Dictionary else {}
	for k in c.raw:
		if String(k) != KEY:
			c.unknown[String(k)] = c.raw[k]
	return c


func why() -> String:
	if raw.has(KEY) and not (raw[KEY] is bool):
		return "invalid"
	if raw.has(KEY) and not bool(raw[KEY]):
		return "off"
	return ""


func to_dict() -> Dictionary:
	return raw.duplicate(true)
