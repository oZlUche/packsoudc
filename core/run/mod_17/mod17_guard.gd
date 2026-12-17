## MOD-17 A1：马库斯实战协防（L1-20 [code]P07MarcusGuardRun[/code]）的开关层。规则不在这里：盾组、主盾全额、副盾之和 40%、
## 与独立来源取高、平手归独立，全是原服务与 L2-19 的规则；本层只决定出发这一刻要不要记上，以及编译时要不要挂。
##
## 出发时定一次（服务写在这一局上，旧档没有标记 = 原规则）；出发后再改配置这一趟不变。
## 关着：不挂规则、回到原格挡；不清盾、不动军功、不改敌人和别的角色。本版没有服务：什么也不做（absent）。
## [param svc] = 服务（默认按文件取；测试可传可计数替身，只要有同名方法）。不读 / 不写 RunState 上本版可能没有的字段。
class_name Mod17Guard
extends RefCounted


static func _svc(svc: Object) -> Object:
	return svc if svc != null else Mod17Keys.service(Mod17Keys.GUARD)


## 出发：按本表有效值交给服务定这一局（服务自己再判马库斯本人、非教程章）。返回这一局有没有协防
static func start(run: RunState, cfg: Mod17Config, tutorial: bool, svc: Object = null) -> bool:
	var s := _svc(svc)
	if s == null or run == null or cfg == null:
		return false
	s.call("start", run, cfg.on(Mod17Keys.GUARD), tutorial)
	return bool(s.call("active", run))


## 这一局有没有（冻结值，不看此刻配置）
static func active(run: RunState, svc: Object = null) -> bool:
	var s := _svc(svc)
	return s != null and run != null and bool(s.call("active", run))


## 编译完挂上（预览与实战同一条路）；没有这一局的协防 = 原规则，不碰单位
static func attach(run: RunState, spec: CombatantSpec, svc: Object = null) -> bool:
	var s := _svc(svc)
	if s == null or spec == null or not active(run, s):
		return false
	s.call("attach", run, spec)
	return true


## 预览与实战对照（同一个编译结果）：服务的 view_of；本版没有 = on false、why absent，宿主照原格挡显示
static func view(spec: CombatantSpec, svc: Object = null) -> Dictionary:
	var s := _svc(svc)
	if s == null:
		return {"on": false, "value": -1, "off_value": -1, "pick": {}, "off": {}, "why": "absent"}
	var v: Dictionary = (s.call("view_of", spec) as Dictionary).duplicate()
	v["why"] = ""
	return v
