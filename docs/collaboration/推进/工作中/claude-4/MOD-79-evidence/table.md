Godot Engine v4.7.1.stable.official.a13da4feb - https://godotengine.org

# MOD-79 跨章作物的移交许可与到期（L2-11 演练；持 06S2 + 06P2，第 1 章搜 n2、n3、买 m1 黑豆）

## 开关

| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|---|
| crop.hand_on | MOD-79 | 06S2 | true | [] | mod79 (switch + answered requests; the practice keeps s2) | true |

## 调用点

- chapter-end preview (carry a crop or not) → `Mod79Carry.look(state, cfg, uid)`
- chapter-end confirm → `Mod79Carry.end(state, cfg, rec, {req, stamp, uid})`
- the carried crop's line in the next chapter → `Mod79Carry.carried(state)`
- save / load → `Mod79Run.save / restore`
- 宿主需要：the chapter-end confirm goes through Mod79Carry.end: a request with a piece is refused while crop.hand_on is off, never turned into an end without one（P07GardenerSeedPractice.end_chapter(uid) / hand_on_look have no switch for a new 06S2 hand-on (core/run/faith/p07_gardener_seed_practice.gd)）

## 第 1 章末

| 候选 | 开关 | 原服务 hand_on_look | 预览 | 提交 | 之后章 | 记下的移交 |
|---|---|---|---|---|---|---|
| 亲采黑豆 | 开 | 能 | 能 | 换章 | 2 | { "uid": 4, "from": 1 } |
| 亲采黑豆 | 关 | 能 | disabled | 拒：disabled | 1 | — |
| 亲采黑豆 | 坏值 | 能 | invalid | 拒：invalid | 1 | — |
| 同种购买黑豆 | 开 | not_this | not_this | 拒：not_this | 1 | — |
| 同种购买黑豆 | 关 | not_this | disabled | 拒：disabled | 1 | — |
| 同种购买黑豆 | 坏值 | not_this | invalid | 拒：invalid | 1 | — |
| 自带黑豆 | 开 | not_this | not_this | 拒：not_this | 1 | — |
| 自带黑豆 | 关 | not_this | disabled | 拒：disabled | 1 | — |
| 自带黑豆 | 坏值 | not_this | invalid | 拒：invalid | 1 | — |
| 放下又拾回 | 开 | 能 | 能 | 换章 | 2 | { "uid": 4, "from": 1 } |
| 放下又拾回 | 关 | 能 | disabled | 拒：disabled | 1 | — |
| 放下又拾回 | 坏值 | 能 | invalid | 拒：invalid | 1 | — |
| 只靠留籽的蜜瓜 | 开 | gone | gone | 拒：gone | 1 | — |
| 只靠留籽的蜜瓜 | 关 | gone | disabled | 拒：disabled | 1 | — |
| 只靠留籽的蜜瓜 | 坏值 | gone | invalid | 拒：invalid | 1 | — |
| 预览后出售 | 开 | 能 | 能 | 拒：gone | 1 | — |
| 预览后出售 | 关 | 能 | disabled | 拒：disabled | 1 | — |
| 预览后出售 | 坏值 | 能 | invalid | 拒：invalid | 1 | — |
| 不带件 | 开 | — | 能 | 换章 | 2 | — |
| 不带件 | 关 | — | 能 | 换章 | 2 | — |
| 不带件 | 坏值 | — | 能 | 换章 | 2 | — |

## 交成之后（第 1 章末交亲采黑豆）

| 时点 | 开关 | 计入 | 到期 | 百草囊种类 | 同件再交 |
|---|---|---|---|---|---|
| 第 2 章 | 开 | 是 | 否 | 1 | again |
| 第 2 章 | 关 | 是 | 否 | 1 | disabled |
| 第 3 章（关着不带件换章） | 关 | 否 | 是 | 0 | last_chapter |

