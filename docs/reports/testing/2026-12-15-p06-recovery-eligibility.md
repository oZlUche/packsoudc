# 同章追索、重建资格与大地双盾预览

2026-12-15 · 主 Codex · [交接决定](../../collaboration/推进/acceptance.md) · [P06](../../collaboration/推进/P06.md) · [P07-1A](../../collaboration/推进/发布/P07-1A.md)

**基础追索可继续接线，资格判断可供一线调用，双盾预览规则可供演示使用。** 以下是三个独立提交和一个临时组合。没有合并开发分支，也没有对整合版本作放行结论。

## 复跑与差异

Godot `4.7.1.stable.official.a13da4feb`。各自导出 assets、core、data、project.godot、tests、tools、ui，隔离 HOME、XDG 目录及 TMPDIR，复用导入资源缓存。先执行 `godot --headless --path . --import`，再执行 `godot --headless --path . --script res://tests/run_tests.gd --` 加下表过滤参数。每行导入和测试均退出 0。测试器各报跳过 0、未覆盖 0，仅指所选套件。

| 版本 | 过滤参数 | 独立实测 |
|---|---|---|
| [P06-4](https://github.com/oZlUche/packsoudc/commit/9d505ca00bd128a43eb105357b6a12e722fa5fdf) | `/test_p06_recovery.gd /test_p06_lost_pack.gd` | 44 + 45 项通过。相对 e123155b5 已有 4A 选点，次数仍由本地替代表处理 |
| [P06-5A](https://github.com/oZlUche/packsoudc/commit/57c011f45a417256151fb6729cca3cf2311d5620) | `/test_p06_rebuild_eligibility.gd` | 138 项通过。独立判定模块、专属测试及 UID，无交易调用 |
| [P07-1A](https://github.com/oZlUche/packsoudc/commit/e579724fd271a71ebc2b9215f9946915e3daf315) | `/test_p07_earth_share.gd` | 400 项通过。预览读取 BuildLayers，由来源实例区分贡献，不写战斗或存档 |
| 9d505ca00 临时叠加 [716557d78](https://github.com/oZlUche/packsoudc/commit/716557d7879a1d2c4b4a185d007fb82625522128) | `/test_p06_recovery.gd` | 44 项通过，复用首行场景，不计新增覆盖 |

组合只在隔离副本加入 `core/run/p06_recovery_window.gd`、`tests/run/test_p06_recovery_window.gd` 和对应 UID。[加载入口](https://github.com/oZlUche/packsoudc/blob/9d505ca00/core/run/p06/recovery.gd#L57-L64)会优先加载该模块。未插桩统计调用，临时替代仍在，不能代替正式撤掉替代后的接线验收。[检验线复测](https://github.com/oZlUche/packsoudc/pull/1417#issuecomment-7736634641)作为版本选择依据。

## 实测结果

- **C6、C7、C10 选定路线。** 首趟用测试帮助方法把名单里的装备放在地面，触发战败并结算。以种子 1 同章再出发，可达落点与原危险度差至多一级，机会从 3 降到 2。存读保持原点和余次。异章、无合法落点、开关关闭不扣。沿路径走到节点取物，转入背包并强制撤离，局外同定义实物增加一件，旧键不能再领。另两组分别验证再败形成新键、重新托付后战败仍带回。留在地面则退回 waiting。末趟余零仍放置，未取离章才到期。
- **C8 资格部分。** 等待或末次仍在局内均可追索，已取回或八类占用中任何一类存在均拒绝。未确认、未登记、已重建、扫描不全及坏输入不会放行。只有符合配置、已登记、无占用、未消费且确认到期或永久损失才可申请。输入来自用例快照，尚未证明真实扫描、报价或扣费发货。
- **双盾预览。** 7×7 棋盘，支柱盾 (1,1)，邻盾 (3,1)。同一来源贡献从各 1 点改为自身 0、邻盾 2。乙移到 (4,1) 后甲自留 1。甲在 (0,1) 自得 2，覆盖中心时没有该加成。另有休眠、无合法目标和随机序列对照。未覆盖战斗生效、选牌、领悟与跨局偏好。

## 自动图形、日志与边界

9d505ca00 用 Xvfb、Mesa llvmpipe 运行 `PACKSDC_TEXT_SIZE=medium xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --fixed-fps 30 --rendering-driver opengl3 --audio-driver Dummy --script res://tools/p06/recovery_shot.gd -- <输出目录> zh`，另跑 large / en。两图均见地面原件、仍须撤离的提示和确认按钮。工具直接定位到目标节点，背景仍显示选出生点，不能据此判正常步行界面有缺陷。共享截图目录未挂载，未入库，保留本次 PNG 的 SHA-256 以供比对。

- 中文中号 `4c1f21460c649b2e34e33abd263cbf229626532b33e7525d37266690c3045bba`
- 英文大号 `d5ef98b27d730f1a074573f65c628dfc7ca1d84d73b4a9787229182c8ed43bf6`

追索两套件和临时组合在退出时分别报告 ObjectDB 63239、36489，均有 4266 个资源仍被引用。图形工具提示 VSync 不支持及退出时着色器、纹理未释放。保留日志分类，未判定为本次新增泄漏。坏输入和不扣次为预期负例。本轮没有确认新的正常局丢件或复制问题。

[一线简报](https://github.com/oZlUche/packsoudc/blob/4fcc59b56/docs/collaboration/推进/2026-12-15-claude-1-P06-4-recovery.md)自报全量 60663 项断言通过，静态警告使退出码为 1，不算本轮独立全量通过。[二线简报](https://github.com/oZlUche/packsoudc/blob/222832255/docs/collaboration/推进/工作中/claude-2/P06-5A.md)的变异检查未重跑。

旧记录、真实带入、满包、再次处置及保存边界交 [QA-Recovery-Identity](../../collaboration/qa/未解决区/QA-Recovery-Identity.md)。[QA-Loss-Conflict](../../collaboration/qa/未解决区/QA-Loss-Conflict.md) 仍限异常归属。自然撤离交互、协会提示、完整字号矩阵、真实重建与整合回归未验证。真人体验及实机统一后测。
