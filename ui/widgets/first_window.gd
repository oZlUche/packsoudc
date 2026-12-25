## 第一次打开一整块新东西（一处设施、一张有自己规矩的图、摆法册……）时的说明窗：两三句话，【看百科】和【知道了】。
##
## 句子是 `data/authoring/coach/first_window.json`：`id`、`page`（标题用这一页的，【看百科】也翻到它）、`text` / `texts`。
## 每样每个存档只出一次（记在 [member MetaState.coach_seen]），和 [FirstMetNote] 同一个开关。
## 小东西旁边说一句就够，用 [FirstMetNote]；要停下来看的才用这个
class_name FirstWindow
extends RefCounted

const FILE := &"first_window"
const SEEN := "intro_"
## 盖得住摆法册、改包那几层小窗
const Z := 60

static var _current: NoticeModal = null


static func rows() -> Dictionary:
	var out := {}
	for step: Dictionary in CoachOverlay.load_steps(FILE):
		out[StringName(String(step.get("id", "")))] = step
	return out


static func due(flow: GameFlow, id: StringName) -> bool:
	return flow != null and flow.meta != null and (flow.settings == null or flow.settings.first_hints) \
		and not flow.meta.coach_seen.has(SEEN + String(id))


static func showing() -> bool:
	return is_instance_valid(_current) and not _current.is_queued_for_deletion()


static func shut() -> void:
	if showing():
		_current.close()


## 没说过就在 [param host] 上开窗。[param go] = `[字, 回调]`，多一颗「现在就去」的键。说过了、正开着一扇、关了提示时返回 null
static func offer(host: Control, flow: GameFlow, id: StringName, go: Array = []) -> NoticeModal:
	if showing() or not due(flow, id) or not host.is_visible_in_tree():
		return null
	var row: Dictionary = rows().get(id, {})
	var page := flow.help_page(StringName(String(row.get("page", ""))))
	if row.is_empty() or page == null:
		return null
	var keys: Array = [[UiText.t("coach.ok"), Callable(), go.is_empty()]]
	if HoverTip.open_codex.is_valid():
		keys.push_front([UiText.t("intro.codex"), HoverTip.open_codex.bind(String(page.id))])
	if not go.is_empty():
		keys.append([go[0], go[1], true])
	_current = NoticeModal.open(host, Names.of(page), UiPalette.resolve_styles(TextTemplate.render(UiText.pick({"zh": row["text"], "en": (row["texts"] as Dictionary)["en"]}))), keys)
	_current.name = "FirstWindow"
	_current.z_index = Z
	flow.meta.coach_seen.append(SEEN + String(id))
	flow.save_meta()
	return _current
