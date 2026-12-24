extends RefCounted

## 唯一公共接口：检查库存追踪帧中的异常
## uids: 初始应存在的唯一正 int 清单
## frames: 按时间排序的 Dictionary 数组，每帧键 a, b, hand, stash 对应普通正 int 数组
static func check(uids: Array, frames: Array) -> Array:
	var result: Array = []
	var manifest := {}
	for uid in uids:
		manifest[uid] = true

	for frame_index: int in range(frames.size()):
		var frame: Dictionary = frames[frame_index]
		var counts: Dictionary = {}  # uid -> 出现次数

		# 统计四个容器中每个 UID 的总次数
		for key: String in ["a", "b", "hand", "stash"]:
			var container: Array = frame.get(key, [])
			for uid: int in container:
				counts[uid] = int(counts.get(uid, 0)) + 1

		# 只对异常编号排序。清单索引跨帧复用。
		var sorted_uids: Array = []
		for uid in manifest:
			if not counts.has(uid):
				sorted_uids.append(uid)
		for uid in counts:
			if not manifest.has(uid) or counts[uid] > 1:
				sorted_uids.append(uid)
		sorted_uids.sort()

		# 按升序逐 UID 检查异常
		for uid: int in sorted_uids:
			var count: int = int(counts.get(uid, 0))
			var in_manifest: bool = manifest.has(uid)

			if in_manifest and count == 0:
				result.append({
					"frame": frame_index,
					"uid": uid,
					"kind": "missing",
					"count": count
				})
			elif not in_manifest:
				result.append({
					"frame": frame_index,
					"uid": uid,
					"kind": "unexpected",
					"count": count
				})

			# duplicate：任何 UID 出现至少 2 次（含同容器重复）
			if count >= 2:
				result.append({
					"frame": frame_index,
					"uid": uid,
					"kind": "duplicate",
					"count": count
				})

	return result
