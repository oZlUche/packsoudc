# MOD-18 · 交一线的调用点（基线 L1-23 `402439129`）

| 宿主文件 | 调用点 | 现在 | 接线后 | 本卡测试 |
|---|---|---|---|---|
| `core/run/p07/p07_pantheon_groups.gd` | `open` / `all_rows` / `rows` / `groups` | 原版资格 | 目录窗改读 `Mod18PracticeRules.open / all_rows / rows / groups(flow, Mod18PracticeKeys.resolve(配置, 开发覆盖))`；原函数不改 | 真实目录行：未配置与原版一字不差，四种组合只拿掉对应 ID |
| `ui/game/p07_pantheon_groups_window.gd` | `_source`（目录行）、`_prune`（返回时重读） | `P07PantheonGroups.all_rows` / `open` | 同上，换成过滤后的行 | 规则层；窗口键鼠在接线版验 |
| `ui/game/p07_pantheon_groups_window.gd` | `_open_window` 马库斯两项那一支 | 直接开窗 | 经 `Mod18PracticeHost.open(宿主, ID, 按下时可见 ID)`，打开服务注入原马库斯开窗入口（协防 add_up、军功牌 into_bag） | 替身：可计数的空窗，只证明路由 |
| `ui/game/p07_pantheon_groups_window.gd` | `_back` | `P07PantheonGroups.nearest(id, ids())` | `Mod18PracticeHost.close()` 给回焦 ID（空 = 回上级） | 替身路由：原 ID → 同组之后 → 之前 → 上级 |

开关值从哪来（设置页 / 配置快照）由一线按 MOD-04 的配置表接；本卡规则层只收解析结果，不读设置。
