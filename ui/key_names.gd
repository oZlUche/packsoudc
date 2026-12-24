## 284 §3.5（作者 2026-11-07 14:57：「将这些文本设置成引用而非写死，以应对玩家未来想要改键的情况」）：
## 字里写 `[key=<动作>]`，显示时换成这个动作现在绑的键名（[InputKeys]，改过键就跟着变）。和 [CoinShort] 一样是一个小工具，
## NPC 纸条（[NpcBadge]）先过它。键名走 `OS.get_keycode_string`（Ctrl / Alt / R 这类不分语言）；mac 上整包那个动作写 Cmd；没绑键写「未绑定」
class_name KeyNames
extends RefCounted

## KEYS-01：手柄上的键
const PAD := {InputKeys.CONFIRM: "A", InputKeys.CANCEL: "B", InputKeys.ROTATE_CCW: "LB", InputKeys.ROTATE_CW: "RB", InputKeys.DETAIL: "View"}
## 写在字尾括号里的键盘键 → 手柄键；空 = 手柄上没有这颗，整个括号不写
const PAD_MARKS := {"（Esc）": "（B）", " (Esc)": " (B)", "（Enter）": "（A）", " (Enter)": " (A)", "（B）": "", " (B)": "", "（按 B 打开背包）": "", " (press B to open your pack)": ""}
const _KEPT := &"key_marks"
const _RX := "\\[key=([a-z_]+)\\]"


static func has(text: String) -> bool:
	return text.contains("[key=")


## 动作 [param action] 现在绑的第一个键的名字；没绑写「未绑定」。用着手柄时写手柄上那颗（手柄上没有的照旧写键盘）
static func of(action: StringName) -> String:
	if InputKeys.pad and PAD.has(action):
		return PAD[action]
	var keys := InputKeys.keys_of(action)
	if keys.is_empty():
		return UiText.t("key.unbound")
	var code: Key = keys[0]
	if OS.get_name() == "macOS" and code == KEY_CTRL and keys.has(KEY_META):
		code = KEY_META     # 待定 8：mac 的 Ctrl 显示 Cmd
	return OS.get_keycode_string(code)


## 把 [param text] 里的每个 `[key=动作]` 换成键名
static func expand(text: String) -> String:
	if not has(text):
		return text
	var rx := TextTemplate.cached_regex(_RX)
	var out := ""
	var at := 0
	for m in rx.search_all(text):
		out += text.substr(at, m.get_start() - at) + of(StringName(m.get_string(1)))
		at = m.get_end()
	return out + text.substr(at)


## KEYS-01：[param root] 底下的字和提示里的键标照现在用的设备写；换回键盘就写回原来的字
static func relabel(root: Node) -> void:
	for n in root.get_children():
		if n is Button or n is Label:
			_mark(n as Control, &"text")
		if n is Control:
			_mark(n as Control, &"tooltip_text")
		relabel(n)


static func _mark(c: Control, prop: StringName) -> void:
	if not c.get(prop) is String:
		return     # 有的控件自己把 text 改成了别的
	var now: String = c.get(prop)
	var kept: Dictionary = c.get_meta(_KEPT, {})
	var mine: Array = kept.get(prop, [])
	if not mine.is_empty() and now == mine[1]:
		if not InputKeys.pad:
			c.set(prop, mine[0])
			kept.erase(prop)
			c.set_meta(_KEPT, kept)
		return
	if not InputKeys.pad or not (now.contains("（") or now.contains(" (")):
		return
	for from: String in PAD_MARKS:
		if now.contains(from):
			kept[prop] = [now, now.replace(from, PAD_MARKS[from])]
			c.set_meta(_KEPT, kept)
			c.set(prop, kept[prop][1])
			return
