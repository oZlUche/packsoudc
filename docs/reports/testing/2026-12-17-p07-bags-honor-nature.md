# P07 · 借包、协防、军功牌与自然挑战

2026-12-17 · 主 Codex 独立定向验证 · [输出摘录与退出码](evidence/2026-12-17-p07-bags-honor-nature/results.txt) · [交接决定](../../collaboration/推进/acceptance.md#bags-honor)

**可继续开发。** 借包准备与指定撤离样本、协防来源计算、军功牌换位副本和自然普通接枝符合本次交接范围。T04 完全免疫仍损失新生，选人求饶条件需核。六次定向运行含跨版重复用例，不合计为独立覆盖数。

## 测试版本与复现

在各自提交使用隔离 HOME，Godot 4.7.1.stable.official.a13da4feb。在项目目录先用 `godot --headless --import`，再用 `godot --headless -s res://tests/run_tests.gd --` 后接表内筛选。导入、定向套件、表格与回放共 23 个进程均退出 0。套件显示跳过 0，只对所选范围负责。

| 候选 | 提交 | 筛选 | 断言 / 套件 |
|---|---|---|---|
| [L1-19](https://github.com/oZlUche/packsoudc/pull/1707) 准备 | [3ddab38e2](https://github.com/oZlUche/packsoudc/commit/3ddab38e2f06858a461be3cbf2885a3e78292345) | `/test_p07_expedition_bags /test_p07_1e_share_route /test_p07_1u_earth_drag_ui /test_settings` | 202 / 5 |
| L1-19 行程 | [a9bda04a7](https://github.com/oZlUche/packsoudc/commit/a9bda04a716ca92577e85cfa3d5394c565c36db7) | `/test_p07_expedition_bags` | 162 / 3 |
| [L2-19](https://github.com/oZlUche/packsoudc/pull/1703) 协防 | [0cd1ce06d](https://github.com/oZlUche/packsoudc/commit/0cd1ce06dafa385b9cdf28a08f2a638df8bf8ab4) | `/run/test_p07_marcus_guard` | 1728 / 2 |
| [L2-20](https://github.com/oZlUche/packsoudc/pull/1711) 差异表 | [1029fe918](https://github.com/oZlUche/packsoudc/commit/1029fe9184d0633538434e317b307ec4293544c8) | `/run/test_p07_marcus_honor_preview` | 82 / 1 |
| L2-20 试摆 | [d3e178106](https://github.com/oZlUche/packsoudc/commit/d3e178106de296c7f397a06c002b79f2125b4daa) | `/test_p07_marcus_honor_preview` | 2354 / 3 |
| [T04](https://github.com/oZlUche/packsoudc/pull/1709) 自然 | [de8bc13c4](https://github.com/oZlUche/packsoudc/commit/de8bc13c449bd3dce2c27e2c6adabf826dc1db8d) | `/test_p07_trial_nature` | 863 / 2 |

## 亲测路线

工具均在 `res://tools/p07/`。表格与英文回放用 `godot --headless -s res://tools/p07/<工具>.gd -- <参数>`。中文图形用 `PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/<工具>.gd -- <参数>`。输出目录使用独立临时目录，表内帧数是生成量，画面抽查关键帧。

- **借包**。分别跑 `p07_expedition_bags_shot` 和 `p07_expedition_bags_trip_shot`，参数均为 `<目录> zh`，中文大字 6 帧和 5 帧。安德烈乌斯、马库斯、布鲁图斯容量 17、17、22，核卸下、替换、恢复及马库斯 17 → 16。行程版含 `33200cb17`，出征写入失败中止，再试成功只记一次，读回不补发。强制撤离样本中 B、C 空包先收，A 承托短剑，入库后再收空包。抽看撤离、入库和第二趟准备。未跑正常步行撤离。
- **协防**。用 `p07_marcus_guard` 分跑 `--table`、`--a2`。两面 5 盾组成 7，非盾 103 给 6 时取 7，给 8 时取 8。去掉身份表后两面同值 5 只取 5。四盾方阵、构造散放均为 11。未重复跑前版未改动的图形路线。
- **军功牌**。用 `p07_marcus_honor_preview` 在 A1 跑 `--table`，A2 跑 `--a2`、`--replay --lang=en` 和图形 `--replay --lang=zh --shot=<目录>`。中英各 42 步，差异 0，中文 41 帧。空包移入、回原位、撤销、重置依次为 17 → 16 → 17 → 16 → 17。核 2 → 3、7 → 8、14 → 15、24 → 25，7 点胜精英预览到 10 后 K3 进圈。缺格、占位、出界、同位同点拒绝，原盘不变。预览未发军功。
- **自然**。用 `p07_trial_nature` 跑 `--table` 和同上两种回放，中英各 20 步，差异 0，中文 19 帧。抽看护佑、免疫、两笔。正常 10 留 5 转 5，5 留 3 转 2，首笔 1 层保留机会，后续合格才转，已转后第二笔 10 全留。

## 需处理与未验证

- **实际规则偏差**。[QA 17](../../collaboration/qa/未解决区/QA-Nature-Graft.md#trial-immune) 已有免疫原单。T04 选完全免疫，接枝 10 留 5、5 留 3，对手都收 0。未达标正确，扣层错误，断言和提示也认了旧结果。验收按保留 10、5 且首次机会不变。未据此复判其他修复分支。
- **提示待核**。[QA 12](../../collaboration/qa/未解决区/QA-Faithless-Choice.md#bags-copy) 收选人说明证据。仅凭玩法文件存在不足以说明实际可用，未实测改信后的求饶付款。
- **负例与工具日志**。重复吸收 trip-x 被拒是预期负例。部分进程有退出时 ObjectDB、残留资源、RID、分配器提示，虚拟显示有垂直同步警告。未见脚本错误，退出 0 不代表资源已完全释放。未在本轮定位清理原因。
- **边界**。未覆盖满仓与 P06 合流、真实协防受击和正式军功牌接线、完整回归或所有语言字号。未以 Claude 自测代替以上独立结果。真人体验与实机单列待统一验证，未作阶段放行。
