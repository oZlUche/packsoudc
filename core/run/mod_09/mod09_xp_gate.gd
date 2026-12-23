## MOD-09 普通经验关闭（候选，不改宿主）：战斗胜利与走深不再给普通经验，所以不出新的普通选牌；
## 已经欠着的选牌、已拿的牌、信仰读的等级原样保留（等级只读，不暗开任何神）。
##
## 做法：走深的经验来自旅程 moved → [method LevelModule._on_moved]，断开这一条；战斗的经验在
## [method LevelModule._on_battle] 最后一步，前面还有信仰的战后结算（日神星移、自然生长、技巧一气呵成），
## 所以不断开它，而是把它包一层：调用前给 last_battle 打「秒杀」记号（它见到就不加经验），调用后撤掉。
## 神坛祷告与事件直接给的经验（level_pray / level_gain）要宿主接线，候选不覆盖钩子（不许后注册顶掉别人）。
class_name Mod09XpGate
extends RefCounted

const MARK := "smite"

var _run: RunState = null
var _level: LevelModule = null
var _had_mark := false
var _mark_value: Variant = null
var active := false


## 装上；经验开着或没有局内成长模块时什么也不做，返回 null。返回 {gate, lost: 依赖等级事件而停的能力}
static func install(run: RunState, cfg: Mod09Config) -> Dictionary:
	if run == null or cfg == null or cfg.on(Mod09Keys.XP):
		return {"gate": null, "lost": []}
	var lv := LevelModule.of(run)
	if lv == null:
		return {"gate": null, "lost": [], "reason": "no level module"}
	var g := Mod09XpGate.new()
	g._run = run
	g._level = lv
	if run.travel != null and run.travel.moved.is_connected(lv._on_moved):
		run.travel.moved.disconnect(lv._on_moved)
	if run.events != null and run.events.battle_finished.is_connected(lv._on_battle):
		run.events.battle_finished.disconnect(lv._on_battle)
		run.events.battle_finished.connect(g._wrapped_battle)
	g.active = true
	return {"gate": g, "lost": Mod09Keys.LEVEL_DEPENDENTS.map(func(x: String) -> Dictionary: return {"what": x, "reason": "requires:" + String(Mod09Keys.XP)})}


func _wrapped_battle(n: MapNode, r: BattleResult, won: bool) -> void:
	var last: Dictionary = _run.events.last_battle
	_had_mark = last.has(MARK)
	_mark_value = last.get(MARK)
	last[MARK] = true
	_level._on_battle(n, r, won)
	if _had_mark:
		last[MARK] = _mark_value
	else:
		last.erase(MARK)
