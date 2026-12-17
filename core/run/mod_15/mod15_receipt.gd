## MOD-15 A2：战后实收（L1-15 [code]P07BattleReceipt[/code]）的开关层。本层和服务都从不写钱包：钱包发放走原支付点，开关不改它。
##
## 关着：出发不建账、打赢不开新的一笔、不点亮、界面没有实收行、搜刮页不认哪一笔、地图日志写原来的数。
## 关之前已经进了结算的一笔（旧档、上一段带来的）：支付照记到它自己的身份上、离开照记，绝不再点亮 —— 按原凭据收尾。
## 开着：原样转给服务（零额、先离开后入账、重复回调、夹进来的任务奖励、马上消费、读档都是原规则）。
class_name Mod15Receipt
extends RefCounted


static func _svc(svc: Object) -> Object:
	return svc if svc != null else Mod15Keys.service(Mod15Keys.RECEIPT)


static func _on(cfg: Mod15Config) -> bool:
	return cfg != null and cfg.on(Mod15Keys.RECEIPT)


## 出发：开着建本局账，返回建了没有（宿主原资格照旧先判）
static func start(run: RunState, slot: int, cfg: Mod15Config, svc: Object = null) -> bool:
	var s := _svc(svc)
	if not _on(cfg) or s == null or run == null:
		return false
	s.call("start", run, slot)
	return true


## 打赢：开着才锁定新的一笔（关着 = 空，不新建）
static func open(run: RunState, node: MapNode, last_battle: Dictionary, cfg: Mod15Config, svc: Object = null) -> String:
	var s := _svc(svc)
	if not _on(cfg) or s == null:
		return ""
	return String(s.call("open", run, node, last_battle))


## 支付点交数：不看开关 —— 只会落到已经存在的那一笔（按身份），没有账就不收
static func pay(run: RunState, node: MapNode, paid: Dictionary, svc: Object = null) -> bool:
	var s := _svc(svc)
	return bool(s.call("pay", run, node, paid)) if s != null else false


## 离开：不看开关（收尾）
static func leave(run: RunState, id: String, svc: Object = null) -> bool:
	var s := _svc(svc)
	return bool(s.call("leave", run, id)) if s != null else false


## 点亮：关着一律不亮（已亮过的本来也不再亮）
static func light(run: RunState, id: String, cfg: Mod15Config, svc: Object = null) -> bool:
	var s := _svc(svc)
	if not _on(cfg) or s == null:
		return false
	return bool(s.call("light", run, id))


## 界面那一行（关着 = 空：只见钱包余额，由宿主原来的金币显示给）
static func view(run: RunState, id: String, cfg: Mod15Config, svc: Object = null) -> Dictionary:
	var s := _svc(svc)
	if not _on(cfg) or s == null:
		return {}
	return s.call("view", run, id)


static func page_id(run: RunState, cfg: Mod15Config, svc: Object = null) -> String:
	var s := _svc(svc)
	if not _on(cfg) or s == null:
		return ""
	return String(s.call("page_id", run))


## 地图入账日志：关着 = 原来的数
static func log_amount(run: RunState, node: MapNode, fallback: int, cfg: Mod15Config, svc: Object = null) -> int:
	var s := _svc(svc)
	if not _on(cfg) or s == null:
		return fallback
	return int(s.call("log_amount", run, node, fallback))
