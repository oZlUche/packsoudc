## P07-L1-18：战前屏的侦察一行（安德烈乌斯十牌）。浅石小格上写【闪避】（A2）、这个目标的洞察（与敌方首击推迟）和暗记的预告；
## 都没有就不建。只读 [P07AndreusTen]，不改局。
class_name P07AndreusTenNote
extends PanelContainer

var _lines: Array[String] = []


## 这一页要不要这一行：有就给建好的小格，没有给 null
static func for_page(run: RunState, node: MapNode) -> P07AndreusTenNote:
	if not P07AndreusTen.on(run) or node == null:
		return null
	var rows: Array[String] = []
	var dodge := P07AndreusTen.dodge_line(run)     # A2：【闪避】那一行（假退要按了才算，这里不含）
	if dodge != "":
		rows.append(dodge)
	var n := P07AndreusTen.insight(run, node)
	if n > 0:
		rows.append(P07AndreusTen.insight_line(n, P07AndreusTen.foe_first(run, node), P07AndreusTen.insight_step(run)))
	var tier := P07AndreusTen.foretell(run, node) if not P07AndreusTen.holds(run, P07AndreusTen.KNOW) else ""     # 识货看得见整件，不再写档位
	if tier != "":
		rows.append(P07AndreusTen.tx("foretell") % P07AndreusTen.tx(tier))
	if rows.is_empty():
		return null
	return P07AndreusTenNote.new(rows)


func _init(rows: Array[String]) -> void:
	_lines = rows
	name = "TenScout"
	theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(self, UiTheme.PANEL_HUD_WELL)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	for i in rows.size():
		var lab := UiTheme.make_label(rows[i], 14, UiTheme.INK)
		lab.name = "Line%d" % i
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(lab)


func lines() -> Array[String]:
	return _lines.duplicate()
