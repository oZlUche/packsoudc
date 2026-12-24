# P07-L1-13 A2 与 P07-L2-12 · 核心路线核验

2026-12-16 · [交接决定与九问](../../collaboration/推进/acceptance.md#groups-more) · [#1630](https://github.com/oZlUche/packsoudc/pull/1630) · [#1637](https://github.com/oZlUche/packsoudc/pull/1637)

**十项演练的入口与出征隔离、鉴宝师的预查与一次鉴定规则可交接。** 万神院跨组返回仍有可见性问题。鉴宝师操作窗已核，未接正式地图。下述结果来自主线独立运行候选自带的定向用例，不含完整回归、真人或实机。

## 版本与复跑

Linux，Godot 4.7.1.stable.official.a13da4feb，隔离用户目录。各候选按 SHA 取项目和资源，导入均退出 0。万神院使用 Xvfb、Mesa llvmpipe 与 Dummy 音频。下列命令分别在对应候选根目录执行，取帧对 zh、en 各用 small、medium、large，输出目录独立。

```bash
# 371016350
xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /test_p07_pantheon_groups /test_p07_pantheon_play_flow
PACKSDC_TEXT_SIZE="$size" xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tools/p07/p07_pantheon_groups_more_shot.gd -- "$out" "$lang"
# 9fe902d49
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_appraiser_check
godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --table
# 64500848d
godot --headless --path . --script res://tests/run_tests.gd -- /run/test_p07_appraiser_check_appraise
godot --headless --path . --script res://tools/p07/p07_appraiser_check.gd -- --a2
# 2cb10e186
xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_p07_appraiser_check_ui
PACKSDC_TEXT_SIZE="$size" xvfb-run -a -s "-screen 0 1920x1200x24" godot --audio-driver Dummy --path . --rendering-driver opengl3 --script res://tools/p07/p07_appraiser_check.gd -- --replay --shot="$out" --lang="$lang"
```

## 万神院

[371016350](https://github.com/oZlUche/packsoudc/commit/371016350cd70d4f1f04886256c5a2c41d2f2f8f) 相对原五项新增五个独立演练，扩展目录行源、开窗和资格刷新。[下一单记录](https://github.com/oZlUche/packsoudc/blob/1794c93a376d203a283708f00378e43de7d5d352/docs/collaboration/推进/工作中/claude-1/P07-L1-14.md)指明该代码。后续 `9b37cb1bf` 为[开发侧图形证据](https://github.com/oZlUche/packsoudc/tree/9b37cb1bfa9b13711249f1ab8714aa448f27f352/docs/reports/testing/evidence/2026-12-16-p07-l1-13-more)。

- **实测**。目录规则 49、分组流程 124、原演练流程 109，共 282 项，退出 0。十个 ID 打开对应窗口，旧马库斯排除。压怒对战 → 占星师说明 → 让手对战返回各自行，让手使用 a1_five。另试接枝、拾荒者、让手，关窗后以种子 38 出发，同种子未演练组的地图和开局身份、背包与其一致。账号、存档文件和物品编号有前后对照。关闭候选仍可出发。
- **图形**。六组各 8 帧、退出均 0。工具分别聚焦两组末行并滚动，六组均报告让手、拾荒者按钮在视口内，三次返回的焦点标志都为真。目视抽查中英大号第 1、3、4、6、8 帧。由角色组直接触发让手，关窗后第 8 帧看不到已获焦的让手行。真实键盘路径未证实，焦点标志不能代替可见性。
- **交检验**。[QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#groups-more) 收跨组可见性、双失效时的最近行静态差异、五行旧文案与退出样本。[QA-Nature-Graft](../../collaboration/qa/未解决区/QA-Nature-Graft.md#groups-more) 收英文术语。工具直接发按钮信号、调用窗口或请求关闭，未验证实际按键遍历、非零滚动值保持、真实换档。控制台有 VSync 提示与退出清场错误，未见脚本异常或取帧中断。

[开发简报](https://github.com/oZlUche/packsoudc/blob/9cf3fe756b56c9e949355cea5f6d5303af893f0f/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-13-more.md)补报同一版本全量 72396 项、502 套件，进程退出 1。开发侧归因为既有独占窗错误和静态警告，本轮未独立复核全量或归因，不作阶段放行。

## 鉴宝师

- **[9fe902d49](https://github.com/oZlUche/packsoudc/commit/9fe902d498157b7f3e266b0a77b98036abd8b5d1)**。预查、合法槽、装备区与试战共 141 项，测试和表格退出均 0。双样同件两槽花一次，阔剑比例范围折合 0.9。三件预查对应开场盾 9、伤害加成 6%，换未查同名件降至 4%，再加工一件降至 2%。普通搜索样本遇敌率从 10% 到 7%。这组只算概率，未进真实搜索。
- **[64500848d](https://github.com/oZlUche/packsoudc/commit/64500848d8295b964a8e341162f873a4adfca818)**。按新增鉴定规则、练习状态、表格和用例核增量，91 项，测试和表格退出均 0。构造权重 2/1/1 加倍首类得到 4/6。真实词条表的阔剑样例为 40/12.5/12.5，数值类从 61.5% 变为 76.2%。并排不放回，拒绝后另看一件放弃全部初选，改按原权重抽一条，不能重复另看。揭晓前取消不扣，读回已揭晓结果不重抽，跨章不重送。留原条不加工，采用只记一次刷新。
- **[2cb10e186](https://github.com/oZlUche/packsoudc/commit/2cb10e18623fcf28e3777f03c296c8b44db5f30b)**。增量只涉及窗口、界面用例与工具。图形窗口流程和排版 1584 项，退出 0。另跑中英三档，每组 36 步、35 张图，关窗一步不取图，共 210 张，全部退出 0、零不匹配。阔剑 2 选双槽预查、试战、换件与加工、换章读回后切换到鉴定演示。阔剑 1 揭晓前取消不扣，揭晓两项后保存，拒绝并转到阔剑 8 采用一条，只有 8 新增一次加工。换章不返还次数，回读揭晓时存档仍待选相同两条。抽核中英大号第 5、24、27、30 帧。流程用例发按钮信号，重放调用窗口方法并关闭音效，未测真人输入与有声交互。
- **负例与边界**。带入件、无随机槽、固定槽、放不进皮箱、已加工鉴定拒绝均为预期。演练表八个牌号差集为空，工具报告全局随机流、实例编号及用户文件无变化。使用真实词条定义与构造物品经历、试战和皮箱条件。未核正式存档、P05 加工服务或真实带出。各版分开记录，未在后版重跑全套。

共享目录 `/mnt/project-files` 未挂载。本轮独立日志、表格和原图暂存云端 `/workspace/scratch/p07-check-1640/`（results、ta/tb/tc/tui.log、table.log、a2.log 及各语言字号目录）。仓内链接指开发侧证据，未将本轮截图写入仓库。
