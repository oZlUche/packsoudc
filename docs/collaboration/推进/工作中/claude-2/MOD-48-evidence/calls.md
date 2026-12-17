# MOD-48 调用点

| 一步 | 调谁 | 读写 |
|---|---|---|
| 取数 | `Mod48EscapeMenu.snapshot()`：同一个 L2-16 演练的阶段、本次遭遇已取实例、实格、整理后负重、上限、探头、共用余量、01S5 | 只读 |
| 选单 | `rows()` → `Mod30Choice.rows(snapshot, cfg30)`；其中 L2-13 的 chaos 行换成 `Mod26ChaosHost.preview()` 的行 | 只读 |
| 没列 | `hidden()` → `Mod30Choice.hidden` + encounter.chaos_escape 关闭原因 | 只读 |
| 凭据 | `ticket(id)`：请求号、敌人、章、遭遇、阶段、已取实例、实格、负重、探头、余量、费用、概率；趁乱另附 MOD-26 预览凭据 | 只读 |
| 趁乱提交 | `submit` → 先核敌人、章、已取实例与键 → `Mod26ChaosHost.submit`（L2-16 唯一一次取样） | 写 L2-16 try_state、阶段 |
| 普通逃跑 / 迎战 | `submit` → 关闭原因 → 全戳复核 → 原选单原因 → 免费逃 / 溜走（扣共用余量，不掷）、概率逃（本层取样一次）、迎战 | 写演练余量与阶段、本层判定表 |
| 交接 | `settle(enc)`：趁乱 → `Mod26ChaosHost.settle`，其余 → 本层结清表；去向只到 leave / battle | 每遭遇一次 |
| 存读 | `to_dict` / `from_dict`：演练、判定、结清、MOD-26 账 | — |

MOD-30 与 L2-13 原选单按路径现取（`load`），本分支不带时：选单只剩迎战与趁乱一行，测试整组跳过，工具不出表。
