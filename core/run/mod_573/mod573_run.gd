## MOD-573 宿主接点。只存开关（"mod573" = {cfg}）；记录现算，不进存档；只读，不改宿主。
class_name Mod573Run
extends RefCounted

const KEY := "mod573"

const HOST_POINTS := [
	{"at": "core/run/faith/nature_gifts.gd give / _announce", "use": "新建实例放到地上（放不下返回 null，不发信号）；放下了经 LevelModule.note_gift 发 gifted(inst, true)"},
	{"at": "core/run/faith/perks/nature_cycle_perk.gd on_pick / settle / _harvest", "use": "药材感知、食材感知、培育在拿牌时各给一件；收获在战后结算按新生层数一次给好几件（同一帧）"},
	{"at": "core/run/modules/level_module.gd gifted / note_gift", "use": "信号带实例与「在地上」"},
	{"at": "ui/game/map_screen.gd 接信号", "use": "开图时 lvm.gifted → _on_card_gift"},
	{"at": "ui/game/map_screen.gd _on_card_gift", "use": "实例入 _gift_queue；队列从空变 1 时 _show_gifts 延到帧末"},
	{"at": "ui/game/map_screen.gd _show_gifts", "use": "旧弹窗还在就 queue_free 换掉；按队列顺序每件一行（图、名字），写「在地上」，清空队列"},
	{"at": "ui/game/map_screen.gd close_gifts / gift_popup", "use": "关窗 = queue_free 并置空"},
	{"at": "save / load", "use": "Mod573Run.save / restore（开关）"},
]


static func save(cfg: Mod573Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod573Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod573Config.from({})
	return Mod573Config.from(m["cfg"])
