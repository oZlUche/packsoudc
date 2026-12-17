## MOD-15 A1：战前敌人身家（L1-14 [code]P07EnemyWealth[/code]）的开关层。只读，不发钱、不写钱包、不动时钟与随机流、不建物品。
##
## 关着（或本版没有）：不调用估算（不加载服务脚本），收益行一律隐藏、不给金额也不给空行；地图旧摘要行写原来的基础奖励数。
## 开着：原样转给服务 —— 隐藏 / 仅基础 / 可预计三态、军功与钱包加成各自取整都是原规则。
## [param svc] = 服务（默认按文件取 L1-14 的脚本；测试可传可计数替身，只要有同名静态 / 实例方法）。
class_name Mod15Wealth
extends RefCounted

const HIDDEN := &"hidden"


static func _svc(cfg: Mod15Config, svc: Object) -> Object:
	if cfg == null or not cfg.on(Mod15Keys.WEALTH):
		return null
	return svc if svc != null else Mod15Keys.service(Mod15Keys.WEALTH)


static func hidden(why: String) -> Dictionary:
	return {"state": HIDDEN, "base": 0, "merit": 0, "wallet": 0, "mult": 1.0, "pct": 0.0, "why": why}


## 这一点的收益行（关着 = 隐藏，why = 关闭原因）
static func view(run: RunState, node_id: int, path: Array, cfg: Mod15Config, svc: Object = null) -> Dictionary:
	var s := _svc(cfg, svc)
	if s == null or run == null:
		return hidden(String(cfg.reasons.get(Mod15Keys.WEALTH, "")) if cfg != null else "no_config")
	var w: Dictionary = (s.call("of", run, node_id, path) as Dictionary).duplicate()
	w["why"] = ""
	return w


## 浮窗那一行（关着 = 空串，不留空行）
static func line(run: RunState, node_id: int, path: Array, cfg: Mod15Config, svc: Object = null) -> String:
	var s := _svc(cfg, svc)
	if s == null or run == null:
		return ""
	return String(s.call("lines", s.call("of", run, node_id, path)))


## 地图旧摘要行的奖励数：开着 = 服务的基础额（同浮窗）；关着 = 原来的经济规则数（L1-14 关闭分支原样）
static func summary_reward(run: RunState, node: MapNode, cfg: Mod15Config, svc: Object = null) -> int:
	if run == null or node == null or run.economy == null:
		return 0
	var s := _svc(cfg, svc)
	if s != null:
		return int(s.call("base_of", run, node))
	var depth: float = EnemyPlacer.depths_of(run.map).get(node.id, 0.0)
	return run.economy.battle_reward(int(node.content.get("strength", 0)), depth, run.chapter.difficulty)


## 钉住的浮窗要不要重画（关着 = 固定空签名，不建敌盘）
static func signature(run: RunState, node_id: int, path: Array, cfg: Mod15Config, svc: Object = null) -> String:
	var s := _svc(cfg, svc)
	return String(s.call("signature", run, node_id, path)) if s != null and run != null else ""
