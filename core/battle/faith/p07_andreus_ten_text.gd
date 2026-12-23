## LIVE-ANDREUS-01 · 安德烈乌斯十牌的战记字句（战记在 core/battle，不能点 core/run 的类名，所以键和字放这里）。
## 规则在 core/run/p07 的十牌那几条：开战写一句这一场的闪避（必闪、闪避率、躲藏），闪过、先手准备 / 乘机多打、
## 游走补层、抢先一步提前、洞察推迟各写一句
class_name P07AndreusTenText
extends RefCounted

## [constant BattleEvent.EFFECT_RESOLVED] 的 effect 键
const KEY := "p07_ten"
## 开战：这一场的闪避（line 是开战那一刻算好的一句）
const A_READY := "ready"
## 闪过一下：src = sure / chance，pct 闪避率，kept 残影这一次不减层
const A_DODGE := "dodge"
## 这一击多打：head（先手准备）、wait（乘机）
const A_EXTRA := "extra"
## 游走补了层：from → to
const A_RAT := "rat"
## 抢先一步：uid 那件首次出手从 from 提前到 to（战斗时间单位）
const A_RUSH := "rush"
## 洞察：敌方 n 件首次出手各晚 delay（战斗时间单位），layers 层
const A_INSIGHT := "insight"

const TEXT := {
	"l_ready": {"zh": "【闪避】这一场：%s", "en": "[Dodge] this fight: %s"},
	"l_feint": {"zh": "【假退】迎战：前两次来袭必闪", "en": "[Feint]: the first two incoming attacks are sure dodges"},
	"l_sure": {"zh": "【闪避】必闪，这一下落空", "en": "[Dodge] sure dodge: this attack misses"},
	"l_chance": {"zh": "【闪避】闪过这一下（闪避 %d%%）", "en": "[Dodge] dodged this attack (%d%% dodge)"},
	"l_kept": {"zh": "【残影】不减闪避层", "en": "[Afterimage] keeps every Dodge stack"},
	"l_head": {"zh": "【先手准备】这一击多打 %d", "en": "[First Strike] this hit deals %d more"},
	"l_wait": {"zh": "【乘机】这一击多打 %d", "en": "[Seize] this hit deals %d more"},
	"l_rat": {"zh": "【游走】补闪避层 %d → %d", "en": "[Scurry] dodge stacks %d → %d"},
	"l_rush": {"zh": "【抢先一步】%s首次出手提前到 %s 秒", "en": "[Rush] %s now fires first at %s s"},
	"l_rush_none": {"zh": "【抢先一步】没有能提前的武器", "en": "[Rush] no weapon to start early"},
	"l_insight": {"zh": "【洞察】%d 层：对方 %d 件武器首次出手各晚 %s 秒", "en": "[Insight] %d: %d enemy weapon(s) fire first %s s later"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func handles(p: Dictionary) -> bool:
	return String(p.get("effect", "")) == KEY


## 战记一行（不是十牌的 = 空）。[param item] uid → 物品名
static func log_text(p: Dictionary, item: Callable) -> String:
	if not handles(p):
		return ""
	match String(p.get("act", "")):
		A_READY:
			var line := tx("l_ready") % String(p.get("line", ""))
			return line + ("；" if UiText.lang == "zh" else "; ") + tx("l_feint") if bool(p.get("feint", false)) else line
		A_DODGE:
			if String(p.get("src", "")) == "sure":
				return tx("l_sure")
			var line := tx("l_chance") % int(p.get("pct", 0))
			return line + ("；" if UiText.lang == "zh" else "; ") + tx("l_kept") if bool(p.get("kept", false)) else line
		A_EXTRA:
			var out: Array[String] = []
			if int(p.get("head", 0)) > 0:
				out.append(tx("l_head") % int(p["head"]))
			if int(p.get("wait", 0)) > 0:
				out.append(tx("l_wait") % int(p["wait"]))
			return ("；" if UiText.lang == "zh" else "; ").join(out)
		A_RAT:
			return tx("l_rat") % [int(p.get("from", 0)), int(p.get("to", 0))]
		A_RUSH:
			if int(p.get("uid", 0)) <= 0:
				return tx("l_rush_none")
			return tx("l_rush") % [String(item.call(int(p["uid"]))), TextTemplate.num(StatMath.to_float(int(p.get("to", 0))))]
		A_INSIGHT:
			return tx("l_insight") % [int(p.get("layers", 0)), int(p.get("n", 0)), TextTemplate.num(StatMath.to_float(int(p.get("delay", 0))))]
	return ""
