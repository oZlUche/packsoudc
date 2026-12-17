class_name P07PantheonMarcusOpen
extends RefCounted
## P07-L1-23 万神院分组目录里马库斯两项的开窗：协防开 L2-19 的演练窗（[P07MarcusGuardWindow]），
## 从「一面一面加圆盾」开始；军功牌开 L2-20 的换位演练窗（[P07MarcusHonorPreviewWindow]），从「空包：挪进皮革包中心」开始。
## 两扇窗各开各的副本，每次都新开。没接上的项目录里不列，这里也不开。
## 演练窗挂在 [param host]（万神院页）上，关掉时由分组目录收回焦点（[method P07PantheonGroupsWindow._back]）。


## 开 [param id] 的演练窗；不认识 / 没接上 = null
static func open(host: Node, id: StringName) -> Window:
	if host == null or not P07PantheonMarcus.WIRED.has(id):
		return null
	match id:
		P07PantheonMarcus.GUARD:
			return P07MarcusGuardWindow.open(host, P07PantheonMarcus.AT[id])
		P07PantheonMarcus.HONOR:
			return P07MarcusHonorPreviewWindow.open(host, P07PantheonMarcus.AT[id])
	return null
