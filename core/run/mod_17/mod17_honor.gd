## MOD-17 A2：马库斯拖军功牌时的换位预测（L1-21 [code]P07MarcusHonorRun[/code]）的开关层。比较不在这里：阶位、包内空格前后、
## 按实例新增 / 保留 / 失去，全是原服务与 L2-20 的纯比较。本层管这一次拖动的现场能不能建、能不能继续用：
##
## 关着（或本版没有）：不建现场、不做估算；拖着时关掉 = 当场清掉旧预测，这一份现场作废，再开也要松手重拿（取新现场）。
## 换局、落点不合法（原拖放说不行）、回原位、换角色、换点数、棋盘变了：都清掉上一个预测（后三项由服务的 fresh 判）。
## 从不移动物品、不发物、不写档、不动随机数；放不放得下仍由原拖放决定。军功点数照读（新累计归别的开关，本层不管）。
class_name Mod17Honor
extends RefCounted


## 一次拖动的现场：服务现场 [member inner] + 它属于哪一局 + 作废标记
class Drag extends RefCounted:
	var inner: Object = null
	var run: RunState = null
	var dead := false

	func last() -> Dictionary:
		return {} if inner == null or dead else (inner.get("last") as Dictionary)

	func _clear() -> void:
		if inner != null:
			inner.set("last", {})


static func _svc(svc: Object) -> Object:
	return svc if svc != null else Mod17Keys.service(Mod17Keys.HONOR)


## 拿起前：开着才交给服务建现场（服务自己再判马库斯、是不是军功牌）；否则 null，拖放一切照旧
static func begin(run: RunState, uid: int, cfg: Mod17Config, svc: Object = null) -> Drag:
	var s := _svc(svc)
	if s == null or run == null or cfg == null or not cfg.on(Mod17Keys.HONOR):
		return null
	var inner: Variant = s.call("begin", run, uid, true)
	if inner == null:
		return null
	var d := Drag.new()
	d.inner = inner
	d.run = run
	return d


## 这一份现场还能不能用：没作废、开关开着、还是这一局、服务说现场没变
static func fresh(d: Drag, run: RunState, cfg: Mod17Config) -> bool:
	if d == null or d.dead or d.inner == null:
		return false
	if cfg == null or not cfg.on(Mod17Keys.HONOR) or run != d.run:
		return false
	return bool(d.inner.call("fresh"))


## 落点预测：[param legal] = 原拖放对这个落点的判断。关着 / 换局 → 清掉并作废；不合法 → 清掉；其余交给服务
## （回原位、现场变了由服务返回空并清掉）
static func predict(d: Drag, run: RunState, at: Vector2i, legal: bool, cfg: Mod17Config, lang: String = "") -> Dictionary:
	if d == null or d.dead:
		return {}
	if cfg == null or not cfg.on(Mod17Keys.HONOR) or run != d.run:
		d._clear()
		d.dead = true
		return {}
	if not legal:
		d._clear()
		return {}
	return d.inner.call("predict", at, lang) as Dictionary


## 预测那一行（关着、作废、没有预测 = 空串）
static func line(d: Drag, cfg: Mod17Config) -> String:
	if d == null or d.dead or cfg == null or not cfg.on(Mod17Keys.HONOR):
		return ""
	return String(d.inner.call("line", {}))


## 松手 / 取消：清掉（放置结果由原拖放给，这里不碰）
static func finish(d: Drag) -> void:
	if d != null:
		d._clear()
		d.dead = true
