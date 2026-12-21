extends RefCounted

static func describe(rates: Dictionary, english: bool) -> String:
	var parts: Array[String] = []
	if rates.has("cell"):
		var v: float = rates["cell"]
		parts.append("每格 %.2f 金" % v if not english else "%.2f gold/cell" % v)
	if rates.has("weight"):
		var v: float = rates["weight"]
		parts.append("每基础重量 %.2f 金" % v if not english else "%.2f gold/base weight" % v)
	return " · ".join(parts)
