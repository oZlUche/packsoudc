## 联合服务取消以后（作者 2027-01-02），测旧存档那一趟用的：把旧档里的那一份写进这一局的存档格，再照读档那条路装上
extends RefCounted


## 声望到 [param rep] 时，旧档里记的是第几档
static func tier_of(rep: int) -> int:
	return [35, 55, 75].filter(func(r: int) -> bool: return rep >= r).size()


static func ride(run: RunState, service: StringName, tier: int, want: StringName = &"") -> JointModule:
	if run == null or service == &"":
		return null
	run.modules_saved[String(JointModule.ID)] = {"service": String(service), "tier": tier, "want": String(want)}
	run.install_module(JointModule.new())
	return JointModule.of(run)


## 带着界面的局：装上以后让地图屏跟着摆一遍
static func board(game, run: RunState, service: StringName, tier: int) -> JointModule:
	var mod := ride(run, service, tier)
	if mod != null and game.base() != null and game.base().has_method("_sync_station"):
		game.base()._sync_station()
	return mod
