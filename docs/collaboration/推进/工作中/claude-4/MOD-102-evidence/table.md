# MOD-102 炼金分解预览与材料结算一致（真实 GameFlow 仓库 / 食材仓库 / 尘）

## 开关

| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |
|---|---|---|---|---|---|
| camp.alchemy | MOD-05 | true | [] | mod102 (camp.* switch copy + dissolve receipts by request id) | true |

## 调用点

- camp alchemy page: picked items / one-key picks → `Mod102Alchemy.preview(flow, cfg, uids) — read only, lists each instance, skipped ones and the dust`
- player presses the dissolve key (after the danger prompt for guarded rows) → `Mod102Alchemy.confirm(flow, cfg, book, ticket, rid, {guarded_ok}); save mod102 before the original service runs`
- save / load (save mod102 with meta) → `Mod102Run.save / restore`
- 宿主需要：dissolve at once from a uid list with no preview ticket or request id; the host must call Mod102Alchemy.preview then confirm（GameFlow.dissolve_items / Mod05CampHost.dissolve_items）
- 宿主需要：rows marked guarded must pass the original danger confirmation; the host passes guarded_ok only after it（alchemy page danger prompt）
- 宿主需要：silently drops repeated uids and locked items; Mod102Alchemy.preview lists them (duplicate refused, locked skipped)（GameFlow.alchemy_preview）

## 混合清单（请求 [1, 3, 4, 5, 6, 99999]）

折损 0.40。

| 项 | 本层 | 原服务 |
|---|---|---|
| 逐件（UID 位置 尘值 封顶 单件尘） | 1 iron_ore 页0(0,0) 值24 得14；4 flame_meteor_maul 页0(3,0) 值1800 顶300 得300；5 arrows 页0(6,0) 值5 得3；6 sour_wheat 食材仓库(0,0) 值5 得3 | — |
| 跳过 | 3 locked, 99999 gone | 静默不算 |
| 件数 / 尘值 / 尘 / 卖价 | 4 / 1834 / 320 / 916 | 4 / 1834 / 320 / 916 |
| 逐件和（本层式） | 320 | — |
| 确认 / dissolve_items | 过 件 4 尘 320 → 存尘 320 | 件 4 尘 320 → 存尘 320 |

两份存档（尘、仓库、食材仓库）一字不差：true；同号重发 d1：mod102:done。

## 拒与过期（每行之后尘、仓库、食材仓库都不变，回执本不记）

| 情形 | 结果 | 不变 |
|---|---|---|
| 请求里同一件两次（原服务算 1 件） | mod102:duplicate:1 | true |
| 同号换成同名另一件 | mod102:stale | true |
| 同一件挪了格 | mod102:stale | true |
| 箭捆剩 1 支（材料状态变） | mod102:stale | true |
| 跳过的刀解锁了 | mod102:stale | true |
| 预览后关 camp.alchemy 再确认 | mod102:off:off | true |
| camp.alchemy = 2（坏值） | mod102:off:invalid | true |
| 没有请求号 | mod102:no_request | true |
| 全是锁着的 / 不在的 | mod102:empty | true |
| 宝物晶洞（guarded）没过原危险确认 | mod102:guarded | true |

宝物晶洞过了原危险确认（guarded_ok）再确认：`过`，得尘 360。

## 中断重试

| 步 | 结果 | 尘 | 件在 |
|---|---|---|---|
| 记 pending 后、调原服务前断 | mod102:pending:stopped | 360 | true |
| 读回重试 | 过 得 300 | 660 | false |
| 原服务落账后、写回执前断 | mod102:pending:stopped | 674 | false |
| 读回重试 | 过（补回执 true） | 674 | false |
| 两轮读回再发 | mod102:done | 674 | false |

两轮存读回执本一致：true。

## 单关炼金

camp.alchemy 关：预览 `mod102:off:off`；已有尘 774 补料打战锤（camp.smithy 开）：`过`，扣 39 尘（应 39）。
