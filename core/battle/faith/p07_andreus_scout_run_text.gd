## P07-L1-07 · 安德烈乌斯【藏身】的战记字句（战记在 core/battle，不能点 core/run 的类名，所以键和字放这里）
class_name P07AndreusScoutRunText
extends RefCounted

## [constant BattleEvent.EFFECT_RESOLVED] 的 effect 键
const KEY := "p07_hide"
## 开战：留着空位，这一场有藏身
const A_READY := "ready"
## 真抵消了一下
const A_USED := "used"

const TEXT := {
	"l_ready": {"zh": "【藏身】：包里留着 2×2 空位，对方第一次让你掉血的直接命中最多抵消 %s", "en": "[Hiding Place]: a free 2×2 in a bag. The first enemy hit that would cost Health loses up to %s"},
	"l_used": {"zh": "【藏身】抵消 %s 点生命，这一下实际掉血 %s", "en": "[Hiding Place] took %s Health off this hit. Health lost: %s"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


static func handles(p: Dictionary) -> bool:
	return String(p.get("effect", "")) == KEY


## 战记一行（不是藏身的 = 空）
static func log_text(p: Dictionary) -> String:
	if not handles(p):
		return ""
	match String(p.get("act", "")):
		A_READY:
			return tx("l_ready") % TextTemplate.num(StatMath.to_float(int(p.get("cap", 0))))
		A_USED:
			return tx("l_used") % [TextTemplate.num(StatMath.to_float(int(p.get("warded", 0)))), TextTemplate.num(StatMath.to_float(int(p.get("lost", 0))))]
	return ""
