# QA-Entrust-Coverage · 饱腹与地面合成

2026-12-18，承接[原单两项观察](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#handoff-137)。对照 MOD-137 [#2015](https://github.com/oZlUche/packsoudc/pull/2015) `e36520414`、MOD-135 [#2014](https://github.com/oZlUche/packsoudc/pull/2014) `8650e546b` 的简报和差异。两支均新增独立实现，未替换下述原模块。实测目标仅为 MOD-07 [#1825](https://github.com/oZlUche/packsoudc/pull/1825) `collab/mod-07-run-r1`，SHA `c1a17b51e241e810627debeaeb3d0ee30341a60b`。未验收两个开发候选。

## 饱腹

预期每次首次抵达新点只扣一次，等待、回访及续玩不扣。GameFlow 开 free_mode，种子 1，选 11，直接设置一餐饱腹 2、提醒线 1。每次绑定额外调用 install 两次。用移动历史序号和行动钟定位动作，未另造游戏动作 ID。

| 移动序号及操作 | 钟 | 饱腹 | 宽限 | 累计 moved / 变化 / 提醒 / 结束 |
|---|---|---|---|---|
| 1 到 10 | 1 | 1 | 无 | 1 / 1 / 1 / 0 |
| 等待，首次存读 | 2 | 1 | 无 | 1 / 1 / 1 / 0 |
| 2 回 11 | 3 | 1 | 无 | 2 / 1 / 1 / 0 |
| 3 到 21，第二次存读 | 4 | 0 | 有 | 3 / 2 / 1 / 1 |
| 4 回 11 | 5 | 0 | 有 | 4 / 2 / 1 / 1 |
| 5 到 22 | 6 | 0 | 无 | 5 / 2 / 1 / 1 |

两轮 save、continue_run 均成功。另一局移动 1 后重发同一 MoveIntent 的 moved(first=true)，历史和钟未变，第一次重放饱腹 1→0、结束一次，第二次卸宽限，累计 3 / 2 / 1 / 1。未手调 step。仅人工重放触发，未见自然重复。接线时在扣减前去重，保留回访与等待对照。

## 地面合成

free_mode 种子 7，war_pack，未侵蚀的两把 knife，UID 2、3，目标 3 在地面。分别从地面或背包发起 CraftingModule.fuse_items。成功应消耗两件、产物唯一，失败应保留两件。

| 条件 | 两种来源的实际结果 |
|---|---|
| 默认不限容量，及合法满容量（同地 2/2、跨容器 1/1） | 四次均成功，原件离开原容器，地面仅 twin_blades UID 4，制造计数 1 |
| 预期产物故意不符 | 两次均拒绝，changed=true，原件 2、3 在各自原容器，计数 0 |
| 替换为只收 knife 的 ItemStash 子类 | 两次均 no_room，原件不在原容器，地面空，UID 4 被拒，计数 0 |

正常 ItemStash 接受非空定义，目标移除后至少空一位。本次没有合法容量导致丢件的证据。人工拒收暴露失败路径没有回滚，不能推定现有玩家入口可触发。若引入过滤或拒收，建议失败恢复原 UID、顺序和位置。未测满侵蚀正常损毁、全部配方及并发改动。

## 复跑与限制

Godot 4.7.1.stable.official.a13da4feb，沿用已导入的隔离副本。[探针及完整日志](evidence/2026-12-18-qa-meal-ground/) 中脚本去掉 .txt 放在副本根目录，每次使用独立临时目录。

```bash
h=$(mktemp -d)
HOME="$h" XDG_DATA_HOME="$h/data" XDG_CONFIG_HOME="$h/config" XDG_CACHE_HOME="$h/cache" timeout 135 godot --path "$copy" --headless -s "res://$probe.gd"
```

mealqa.gd 对应 mealcase.log，groundqa.gd 对应 groundqa.log，均退出 0。初筛 mealqa.log 用种子 7 选 3，过滤战斗、精英、核心、事件、随机点后无合适邻点，两组跳过，退出 0 不计通过，换种子 1 完成。退出均有 ObjectDB 与资源清理日志，未定位归因。未测营地做饭、图形拖拽、真人、实机或阶段全量回归。
