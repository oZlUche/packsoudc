## 占星师在一局里的专属部分（报告 478）。借星、合相在 [StarColumns]；更早的牌还在 [RoleRules]，没有搬
class_name AstrologerRun
extends RoleRun


func card_note(run: RunState, card_id: StringName) -> String:
	var now := StarColumns.now_text(run, card_id)
	return " " + now if now != "" else ""


func compile(run: RunState, spec: CombatantSpec) -> void:
	StarColumns.compile(run, spec)


func battle_notes(run: RunState) -> Array[PassiveNote]:
	return StarColumns.notes(run)
