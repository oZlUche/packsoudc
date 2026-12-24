# 武器长度、双持及材质重量复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 对照 c8e4d8d88

## 范围和图鉴

在 tools/field_kit/atlas/index.html 打开「武器图鉴」。顶部按同一格宽、同一底线展示 14 个样本。下方保留 138 件完整图鉴。详情展示有显式配置的重量和基础价值。离线版按 V 比较调整前后。

- 53 件重型或长柄武器按最长边分为 5、6、7、8 格，各 11、27、10、5 件。15 件双持武器改为平行双件，10 件 2×3，5 件 2×4。其余 70 件的两档生产贴图与基线字节一致。
- 68 件由 373 个实占格增加至 515 个。全武器合计 652 → 794。形状同时登记到编辑数据、Godot 资源、旧档形状表、预览排位与存档快照。旧档可能需要重排。新满足大地赐福门槛的派生记录随快照收录。
- 6 件双持初稿来自绘制分支 3fb0f1deb、1908053af、8c4f578d2，最终采用其中 5 件。钢双刀在混装复验后改为细柄弯刃。伐木斧保留单侧铁刃。其余制图说明见 tools/field_kit/masters/weapon_review/length.md。
- 保留原有伤害、消耗、触发与稀有度。重量在原重基础上估算新增用料，木杆增加 1～2，增加大段钢刃可达 6。长枪 4 → 5，战锤 12 → 14，钢双刀 12 → 16，钢双手剑 24 → 30，处刑巨刃 32 → 38。价值先按重量相对涨幅的 50% 或 80% 折算，前者用于以柄、杆为主的武器，后者用于刀剑和成对武器，涨幅计算基数上限 50%。均为样张配套试值。下方列出仍需校准的三个次级神话价格。
- 重排 78 套校准用参考配装，其中 42 套补普通包。未更换武器和非背包装备，不改玩家及敌人的棋盘或起始包。调整过的预设不保证与原来拥有相同邻接关系。

## 复现及通过项

在项目根目录执行。生成前用 --weapon-review 检查，加 --write 会导出母图。预览批次高于五格的武器在 9×5 预览板上横向放置，图鉴仍按原朝向显示。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --weapon-review
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --rendering-method gl_compatibility --resolution 1600x1000 --audio-driver Dummy --fixed-fps 48 --quit-after 150 res://tools/field_kit/night/preview.tscn -- --batch 052 --layered --proof "D:/proof/052"
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_loose_stall_layout.gd test_base_shops_ui_251.gd test_calibration.gd test_content_snapshot.gd
```

- 最终 7 套 698 项通过。五套美术界面共 242 项。核对 426 件和 22 张状态图的两档尺寸。逐格检查 138 件武器 × 两档透明度至少 128 的像素，格形全部一致。检查改稿图主体包围盒中心偏差小于 0.04 格，图高覆盖 89.8%～95.6%。兽骨大棒在 60 档的最小实占格仅 6.0% 被实体覆盖，需观察玩家对空白边缘的判断。
- 复用上一轮试排坐标，以正式道具各自验证 422 种有效摆法。皮革包、小背包、粗麻袋共 19 格，每次投入一件长柄或重型武器，另验带皮甲、纱布、伤药的配装。初始安德烈乌斯可放 48/53，马库斯、布鲁图斯各 53/53。安德烈乌斯加宽一列后可放 53/53。没有假定玩家开局就有三个包。
- 034、043、052、054、058 五个批次，分别导出 48、60、80 像素档，均通过六包实放，共 18 件目标、16 件跨包。另用 InventoryView 同屏放入长剑、钢斧、钢双刀、钢双斧、钢双手剑、龙骑枪及其他物品。实机图为测试布置。
- Chromium 核对三种排列各 138 件。验证 1440、1024、810、390、360 像素视口、搜索、比例尺、详情和离线前后切换。窄屏可横向滚动比例尺。

## 尚未通过

40 个游戏套件沿用 [上一轮报告](2026-12-17-field-kit-armory.md) 的第一条 run_tests.gd 长命令。改格后首轮 9066 项断言有 14 项失败，保留原测试预期。随后重排参考配装并单独复验上列七套。未重新运行完整 40 套。

| 范围 | 结果与复现 |
|---|---|
| 敌人摆放 | 211 中蛮兵 two_hammers 在 hunters 的 1、3 档和 standard_ruins 的 3 档缺锤。087 中 0 档处刑人两次未带招牌巨斧，连带武器存在检查共 4 项失败。165 中 tutorial2 节点 3 原棋盘 4×3，五格战锤无法摆入。 |
| 玩家预设 | 143 中两个皮包的 preset_elite 有一件进入暂存，扩包后另验可带齐。 |
| 重量与估算 | 129 的战锤锚点仍期望 12，现为 14。151 的偏差清单与现有估算不一致。未按图标大小加强伤害，也未修改估算公式。 |
| 次级神话 | 281 的每格 400 规则与手填价格不一致。崩山、贯日、双生次级版期望 4400、2800、3200，现为 3700、2200、2240。 |
| 配装复验 | godot --headless --script res://tools/check_balance_scenarios.gd 返回 2。108 套均可摆放，92 套通过。16 套超过检测上限 48，burst/2/1 还存在上轮遗留的骨钢矛缺件。60 份重造对照有 52 份不一致。该工具累加显式 weight 和 value，未完整计算无显式值装备、包和角色的修正，不能直接当作实战负重。 |

负向用例中预期出现未知物品、坏档、非法操作日志。无头 Godot 退出还有 RID、ObjectDB 和资源未释放告警，未排查其来源。未覆盖全部历史存档、全量战斗模拟和全部敌人种子。本轮保留在美术分支。

本地证据保存在 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/scale/，主要文件为 armory.html、armory-138.png、scale.png、old.png、tray.png、play/、pixels.json、changes.json、real.log、test0.log、end.log、b2.log。按报告索引约定不将截图和临时日志放入仓库。
