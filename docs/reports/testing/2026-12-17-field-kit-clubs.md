# 单手剑护手定稿与六件棍棒实机复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 基线 9895f772f

## 变更

- 帝国佩剑与秘银附魔长剑采用第 4 档，护手宽 1.35 格，根部厚 0.24 格、末段厚 0.17 格。每边实际伸出约 0.175 格。贴图宽 1.4 格，含透明边，棋盘占格仍为 1×4。普通贴图 84×240，高清 224×640。角色遮罩和地面轮廓沿用相同的中心。原试排脚本从母稿重建旧剑，防止叠加两次。
- 棍棒保留天然枝杈，大棒改用开裂方木和两条铆钉铁箍，兽骨大棒使用双骨节，骨铁大棒为宽箍侧钉，雷纹骨铁大棒为分叉骨冠和分段握柄。六件棍棒均沿用原总长度。
- 钉头大棒采用对称金属锤头和正中直柄。原占格 `##/##/#./#./#.` 改为 `.#./###/.#./.#./.#.`，仍为 7 格。锤头外侧两格可见部分较少，左右尖钉实际占格。保留伤害 41、重量 26、价值 188。同步道具定义、创作源、快照和批次 055 的试排。其余七件占格不变，138 件武器实占合计仍为 790 格。
- 5 套含钉头大棒的参考配装复查通过。burst/1/2 无需改动。blade/1/0、blade+drill/1/0、blade+sun/1/0 调整弯刀及口粮，blade+drill+phalera/1/0 调整麻袋和弯刀。只动放置坐标或朝向，邻接可能改变。
- 图鉴使用贴图宽度留白，格线及筛选仍使用真实占格。单手比例栏并列长剑和两把定稿剑。详情显示护手宽度。

## 复现

在项目根目录运行。武器导出批次分别用 045、049、053、055。追加 --write 可重新落盘，随后执行 --import 并重建图鉴。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 055
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_ground_tilt_198.gd test_ground_silhouette.gd
godot --headless --script res://tests/run_tests.gd -- test_board_art.gd test_blessed_art_205.gd test_content_snapshot.gd test_calibration.gd
godot --headless --script res://tests/run_tests.gd -- test_save_reliability_173.gd test_content_pipeline.gd
godot --headless --script res://tests/run_tests.gd -- test_power_estimate_151.gd
godot --headless --script res://tools/check_balance_scenarios.gd
```

## 验证和已知限制

- 定向回归共 9 套、1063 项断言通过，分组为 146、613、304。初版护手在 20 件地面堆叠种子 1990 用时 25.5 秒，超出 20 秒上限，替换为旧秘银剑轮廓后通过。修复时为护手的地面位图膨胀、轮廓追踪补出透明边，重新校正原点。两组种子及四向点选复验通过，没有改动阈值。
- 批次校验曾拦下右侧第二格空白的初版树枝。已重绘并重新导出双档。图鉴构建核对 426 件和 22 张状态变体。Chromium 检查武器类别、稀有度、实占格数三种排列各 138 件，360、390、810、1024、1440 像素视口无页面横向溢出。离线对照切换前后，钉头大棒的普通图宽 120 → 180 像素，秘银附魔长剑 60 → 84 像素，格数不变。
- 独立检查仍有[长度调整时已记录的问题](2026-12-17-field-kit-length.md)。第 151 套武器建议稀有度与预设清单不一致，653 项中 1 项失败。配装检测返回 2，108 套中 92 套合法，另 16 套有超重，burst/2/1 同时缺骨钢矛。60 份重造对照有 52 份不一致。未改动估算和预算规则。
- 初次过滤误用 test_content_import.gd，产生 1 个未命中，已改用 test_content_pipeline.gd 并分组复跑。未知 sniper 和 no_such_module 属预期负向用例。无头测试退出时有资源未释放日志，未排查根因。未复跑全量游戏，也未遍历每种旧存档的摆放情况。同向紧贴的剑仍可能出现护手视觉交叠。
- 实机画面用 InventoryView 在 15×8 棋盘铺包，放入六件棍棒、胫骨大棒、横放的剑和邻格小件。证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/final135/`，包括 packed.png、compare.png、spiked.png、detail.png、armory.html、碰撞与配装日志。按项目约定截图、离线副本和日志不入库。
