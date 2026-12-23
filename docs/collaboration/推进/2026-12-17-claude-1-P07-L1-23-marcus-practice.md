# P07-L1-23 r1 · A1 + A2：万神院里试协防与军功牌（claude-1 简报）

- 卡：[P07-L1-23](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/P07-L1-23.md)；依据 [协防续单](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#marcus-guard)、[同盘说明](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/acceptance.md#bags-honor)。
- 分支 `collab/p07-l1-23-marcus-practice-r1`（基线 `371016350` = L1-13 A2），认领 `a156a9f41`，PR [#1737](https://github.com/oZlUche/packsoudc/pull/1737) → `collab/p07-l1-13-pantheon-groups-r1`，候选，勿合并。
- **A1 可测 SHA = `4d90cabf8`**（含截图 52 张与工具）；**A2 可测 SHA = `31129cc73`**（含截图 68 张与工具）。
- 本线之后还剩 T07 → T19 两张。

## 引入文件及来源（整文件取出，不带分支历史；基线里都没有同名文件）

| 段 | 来源 SHA | 文件 |
|---|---|---|
| A1 `c81c4de03` | L2-19 `0cd1ce06d` | `core/run/faith/p07_marcus_guard{,_board,_practice}.gd`、`ui/game/p07_marcus_guard_window.gd`、`tools/p07/p07_marcus_guard.gd`、`tests/run/test_p07_marcus_guard{,_board}.gd`、`tests/ui/test_p07_marcus_guard_ui.gd`，及各自 UID |
| A2 `493277106` | L2-20 `5ada8dc2f` | `core/run/faith/p07_marcus_honor_preview{,_practice,_samples}.gd`、`ui/game/p07_marcus_honor_preview_window.gd`、`tools/p07/p07_marcus_honor_preview.gd`、`tests/run/test_p07_marcus_honor_preview{,_practice}.gd`、`tests/ui/test_p07_marcus_honor_preview_ui.gd`，及各自 UID |

两边分支相对基线另有的 `p07_earth_convert*` 与基线逐字相同，不取。

## A1 · 从盾组看懂格挡

| 项 | 落点 |
|---|---|
| 两项与 ID | 新增 `core/run/p07/p07_pantheon_marcus.gd`（`P07PantheonMarcus`）：`marcus_guard`「马库斯 · 多一面盾能多挡多少」、`marcus_honor`「马库斯 · 军功牌放哪一格」，标「角色演练」「仅演练」，中英文齐。一句玩法写明「马库斯自带，改信后也在」（放在无信角色组只为好找）。A1 时 `WIRED` 只有协防，军功牌不列 |
| 能不能列 | 每次打开目录现读：已接上、马库斯在 `flow.characters` 里。不看信仰、不看文件在不在 |
| 分组目录增量 | `p07_pantheon_groups.gd`：角色组成员接上两项、`all_rows` 末尾接 `P07PantheonMarcus.rows`、`tx` 读得到马库斯的字（+5 行）。`p07_pantheon_groups_window.gd`：两项交给 `ui/game/p07_pantheon_marcus_open.gd` 开窗（+2 行）。返回、拿掉失效行、最近项、空组仍走 L1-13 原路 |
| 开窗 | `P07MarcusGuardWindow.open(host, "add_up")`：每次新开一份装备副本 |
| 旧十项 | 原样在前，同一 ID、顺序、偏好；旧 L2-09 主动牌、T06、T07 都不在本单 |

**实际操作（界面测试 + 截图，中英）**：目录 → 「无信角色」→ 末行协防【演练】→ 协防窗。依次按「移入圆盾 2/3/4」：5 → 7 → 9 → 11；「换给安德烈乌斯」（同盘原规则）5；「换给马库斯」11；「移出圆盾 4」9。Esc 关掉后回到角色组、原滚动、协防那一行的【演练】。账号、存档文件、设置、物品编号逐字不变。另核：天生 14 压过盾组时由它胜出；身份不明的物品层不进盾组（三面里一面不明 → 盾组 7，它留原编号作独立来源）。

## A2 · 同一轮改看军功牌

| 项 | 落点 |
|---|---|
| 接上 | `WIRED` 加军功牌；开窗 `P07MarcusHonorPreviewWindow.open(host, "into_bag")` |
| 独立副本 | 两扇窗各开各的副本：先挪军功牌再开协防，协防仍从第一面盾 5、第 0 步开始；协防放满再开军功牌仍是 17 格空包。不依赖 L1-20、L1-21 的实局接入 |

**实际操作（中英）**：军功牌【演练】→ 空包。点皮革包中心那一格：17 → 16；点原位：回 17，试摆列回原摆并写原因。换「金阶挪到左边再换回」，点左边：K4 新增、K3 保留（K1、K2 失去）。换「角落、出界、重叠、原位」，试第 9 列第 3 行：放不下，报告顶部写「出了棋盘，试摆列保持原摆」。Esc 回到军功牌那一行；再开协防：5。

**缺项与边界对照（界面测试）**：

| 情况 | 结果 |
|---|---|
| 全部可用 | 旧十项加两项 |
| 演练开着时马库斯不在 | 两行都拿掉，焦点给拾荒者；重开时马库斯回来，两项也回来 |
| 演练开着时候选开关关了 | 没有行、没有组键，只剩【返回】并拿焦点 |
| 重复按【演练】（Enter 连按） | 只有一扇窗 |
| 演练开着时关整组目录 | 演练窗一起关；过期回调不重开目录或演练窗 |
| 没有任何神的定义 | 两项照样列（不加信仰门槛） |
| 连练两项各两遍再出发 | 同种子与没演练的一局对照：地图、角色、难度、生命、负重、开局背包一样，账号一字不差 |

## 改动范围外的必要改动

L1-13 自己的两份测试原来断言角色组「正好四项」、目录「正好十项」、「目录里没有马库斯」。L1-23 按卡要在角色组加两项，所以改成四项加马库斯两项、十项加两项，旧版马库斯（`marcus`、`marcus_formation`）仍断言不在。只改了这些期望，其余断言原样。

## 验证（Godot 4.7.1）

| 命令 | 结果 |
|---|---|
| `godot --headless --path . --script res://tests/run_tests.gd -- test_p07_pantheon test_p07_marcus test_layering test_fonts`（A2） | 6219 项、16 套件全过；本单两套件：核心 `test_p07_pantheon_marcus`、界面 `test_p07_pantheon_marcus_flow` |
| `tools/test.sh --full`（A1 `4d90cabf8`，独立工作区） | 75772 项、507 套件全过，SCRIPT ERROR 0；EXIT=1 只来自基线（5 条独占窗口 ERROR + 3 条 bake.gd 警告） |
| `tools/test.sh --full`（A2 `31129cc73`，独立工作区） | 78184 项、510 套件全过，SCRIPT ERROR 0；EXIT=1 只来自基线（5 条独占窗口 ERROR + 3 条 bake.gd 警告） |
| `tools/warnings.sh` | 3 条（都是 bake.gd 基线） |

截图：`PACKSDC_TEXT_SIZE=small|medium|large xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_marcus_shot.gd -- <dir> zh|en`（A2 用 `p07_pantheon_marcus_honor_shot.gd`）；窄屏用 `-screen 0 1280x1000x24` 并给第三个参数 `narrow`。中英三档 + 窄屏，键盘 Esc 返回：[A1 图](../../reports/testing/evidence/2026-12-17-p07-l1-23-marcus/)、[A2 图](../../reports/testing/evidence/2026-12-17-p07-l1-23-marcus-a2/)。

真人试玩与实机没做。

## 待 Codex 回答

1. 两项放在「无信角色」组（卡面的「原角色组」）。组名仍叫「无信角色」，只在一句玩法里写「马库斯自带，改信后也在」。要不要改组名或单独给马库斯一组？
2. 大字号英文下，分组目录的组键和【返回】右边被裁了一点。这是 L1-13 原来就有的，不是本单引入，已记下，转检验线。
3. 军功牌出界那一格在棋盘外没有格子可点，所以界面测试和截图用的是窗口的试摆动作（同路线键），不是点格子。
