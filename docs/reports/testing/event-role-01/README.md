# EVENT-ROLE-01 认得你的人

十一名角色各在一则现有事件里多一个选项，换了人就看不到。设计见 [认得你的人](../../../plans/2026-12-24-they-know-you.md)。

| 角色 | 事件 | 图 |
|---|---|---|
| 布鲁图斯 | 陷住的货车 | [选项](brutus.jpg)、[结果](brutus-after.jpg) |
| 马库斯 | 坐着的铠甲 | [选项](marcus.jpg) |
| 安德烈乌斯 | 上锁的箱子 | [选项](andreus.jpg) |
| 占星师 | 裂隙 | [选项](astrologer.jpg) |
| 机关师 | 卡在齿间的学徒 | [选项](mechanist.jpg) |
| 园丁 | 蘑菇圈 | [选项](gardener.jpg) |
| 拾荒者 | 油布下的补给 | [选项](scavenger.jpg) |
| 赌徒 | 投币人偶 | [选项](gambler.jpg)、[结果](gambler-after.jpg) |
| 收藏家 | 祭坛 | [选项](collector.jpg) |
| 行商 | 两张马扎 | [选项](merchant.jpg) |
| 驯兽师 | 没人拉的雪橇 | [选项](tamer.jpg)、[结果](tamer-after.jpg) |
| 马库斯（换了人） | 陷住的货车 | [没有扛车那一项](other.jpg) |

英文图是同名的 `-en.jpg`。

## 怎么重跑

- 测试：`GODOT=/usr/local/bin/godot bash tools/test.sh --related test_event_role_01`
- 走查：把 `walk.gd` 复制成 `tools/_walk_x.gd`，再跑
  `xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 -s res://tools/_walk_x.gd -- <存图目录> [en]`，跑完删掉那份副本。
- 输出：[walk-output.txt](walk-output.txt)

## 以后加新角色

在事件编辑器里给一则事件加一个选项，条件选「角色是谁」，再勾上「条件不满足时隐藏」。没勾的话，内容检查会拦下来。
