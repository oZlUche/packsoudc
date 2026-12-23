## 收路钱的（ELITE-02，设计稿 docs/plans/2026-12-23-new-map-goals.md「两名精英」）。
##
## 开战时玩家每带 [constant PER] 金，它多 1 点护甲，最多 [constant CAP]；打赢它多得 [constant EXTRA] 金。
## 护甲写在**这一场的内容副本**里（和 [MimicWeapon] 同一个入口）：战前提示、开战、回放都照同一份副本重建，节点上的原内容不动，
## 所以钱花掉再看就变了。
class_name TollKeeper
extends RefCounted

const ENEMY := &"toll_keeper"
const KEY := "toll_armor"
const PER := 4
const CAP := 100
const EXTRA := 15


static func armor_of(coins: int) -> int:
	@warning_ignore("integer_division")
	return clampi(coins / PER, 0, CAP)


static func _is(content: Dictionary) -> bool:
	return String(content.get("enemy", "")) == String(ENEMY)


## 这一场的内容：收路钱的返回写着护甲的副本，别的敌人原样返回
static func charge(content: Dictionary, coins: int) -> Dictionary:
	if not _is(content):
		return content
	var out := content.duplicate(true)
	var armor := armor_of(coins)
	var over: Dictionary = out.get_or_add("base_stats", {})
	over[String(BattleStats.MAX_ARMOR)] = float(over.get(String(BattleStats.MAX_ARMOR), 0.0)) + armor
	out[KEY] = armor
	return out


## 打赢多得的金币
static func extra_of(content: Dictionary) -> int:
	return EXTRA if _is(content) else 0


## 战前敌情那一行（不是它 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null or spec.toll < 0:
		return ""
	return UiText.t("toll.intel") % [PER, CAP, spec.toll, EXTRA]
