## 432：角色背包扩格 —— 每升一级局内角色棋盘多 [member cols] 列、[member rows] 行（[member MetaState.board_bonus]）。
## 开局 [method GameFlow.character_board_size] 加在角色自己的 [member CharacterDef.board_size] 上：新行在下、新列在右，缺格与随身之物原位不动。
## 加行、加列是两项科技，各管一个方向，所以这里只写自己那一维（另一维留给另一项）
class_name TechBoardSize
extends TechEffect

## 每级加几列
@export_range(0, 5) var cols: int = 0
## 每级加几行
@export_range(0, 5) var rows: int = 0


## 120：到 [param level] 级 = 每级的格数 × 级数；只动自己那一维
func derive(meta: MetaState, level: int) -> void:
	if meta == null:
		return
	var lv := maxi(0, level)
	if cols != 0:
		meta.board_bonus.x = cols * lv
	if rows != 0:
		meta.board_bonus.y = rows * lv


func describe() -> String:
	return _text(cols, rows)


func describe_level(level: int, _buff_defs: Dictionary = {}) -> String:
	return UiText.t("tech.board_total") % _text(cols * level, rows * level)


static func _text(c: int, r: int) -> String:
	var parts: Array[String] = []
	if c != 0:
		parts.append(UiText.t("tech.safe_cols") % c)
	if r != 0:
		parts.append(UiText.t("tech.safe_rows") % r)
	return UiText.t("hud.buff_sep").join(parts) if not parts.is_empty() else UiText.t("tech.safe_unchanged")


func applies_next_run() -> bool:
	return true
