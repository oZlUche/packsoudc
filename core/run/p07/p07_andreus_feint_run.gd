## P07-L1-09 · 安德烈乌斯「先手准备与 01S4」的真实战斗（[发布卡](docs/collaboration/推进/发布/P07-L1-09.md)；A1 = 01P1 先手准备）。
##
## - 谁有：明确选了无信者出征的安德烈乌斯（[P07FaithlessRun] 那份选择账）在正常质变位上拿到 01P1。改信 = 暂停（这一场不挂），
##   旧档没有选择账 = 没有。
## - 规则全照 L2-03 `010b3c92c` 的 [P07AndreusOpenerEffect]（先手段）：每一场开打起，到第一次实际失去生命前，
##   前三次自主武器命中对手依次 +3、+6、+9（加在原始伤害上，照原类型、守方倍率与防御）；完全挡下不算掉血，治疗不重开。
##   这里只把它挂到真实战斗上：[method RunState.compile_player] 编完玩家后追加 [method rule]。
## - 战记：[P07AndreusFeintRunText]（core/battle/faith，战斗层只认载荷字符串）。
class_name P07AndreusFeintRun
extends RefCounted

const PREP := "01P1"
const FEINT := "01S4"


## 拿着先手准备、现在是无信者
static func prep_held(run: RunState) -> bool:
	return run != null and P07FaithlessRun.holds(run, PREP)


## 编进玩家这一场的开场规则（没有要做的 = null）
static func rule(run: RunState) -> AbilityRule:
	return P07AndreusOpenerEffect.rule_for(prep_held(run), 0, 0)
