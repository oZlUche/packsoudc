实现一个独立的 Godot 4.7 GDScript 库。只输出完整 GDScript 源码，不附代码围栏、解释或测试。文件以 extends RefCounted 开头。唯一公共接口为
static func audit(before: Dictionary, after: Dictionary) -> Dictionary:
用于核对拖放前后全局物品归属。每个参数把容器名字符串映射到普通 Array。手持也算一个容器。数组元素可能是任意标量，仅类型为 int 且大于零的 UID 有效。任何正整数都要精确处理，不得将浮点、布尔或字符串转为整数。容器可以增减，容器内顺序无意义。只比较两个快照，不读写外部状态，不能修改参数或嵌套数组。
返回恰好含以下五个键的 Dictionary，每个值均为升序、无重复的普通整数数组。
missing 是之前存在且之后完全消失的 UID。
added 是之后存在且之前不存在的 UID。
duplicate_before 和 duplicate_after 分别是前、后在全部容器中累计出现至少两次的 UID，同一容器内重复也计入。
moved 是前后都恰出现一次且容器名改变的 UID。
例如之前 {"A":[5,7,9],"B":[]} 之后 {"A":[9,9],"手":[7,3]} 应得到 {"missing":[5],"added":[3],"duplicate_before":[],"duplicate_after":[9],"moved":[7]}。
请用字典计数，除结果排序外要求期望线性时间。注意 GDScript 静态类型和 Variant 推断，避免依赖项目全局类。
