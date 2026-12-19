# 测试版新档选人 · 2026-12-19

基于 `main` 的 `246449d03`，使用 Godot 4.7.1 无头运行。测试版由 [project.godot](../../../project.godot) 的 `playtest/unlock_all_characters` 控制。关闭或移除该设置后恢复章节名单。无需改动角色数据、成就或存档格式。

## 新建存档与首次出征

[自动用例](../../../tests/run/test_character_setup.gd) 从已加载的角色定义取名单。每组清空独立测试槽，新建存档，检查序章使用布鲁图斯，开场选择「不需要」，回基地重读存档，再出征。检查名单、按钮、永久解锁记录及难度列表，分别触发每个角色的选人按钮。地图种子为 7，需选出生点时选首个可用入口。以进入局内后的 `character_id` 为准。

| 新档选人 | 普通模式 free_mode | 试玩模式 slice_ruins |
|---|---|---|
| 安德烈乌斯 | andreus | andreus |
| 布鲁图斯 | brutus | brutus |
| 马库斯 | marcus | marcus |

六组都能以所选角色出征。测试前普通出征已有三人，试玩章节只列安德烈乌斯。新档无须打开设置里的「全部解锁」，其他章节与难度沿用原进度。另用[原试玩选人测试](../../../tests/ui/test_slice_v614.gd)在关闭测试版开关时检查单人提示、预设与补给。

## 复测

```sh
bash tools/test.sh --related test_character_setup test_character_select_255 test_slice_v614 test_unified_tutorial_a test_prologue.gd test_slice_content_313 test_skip_prologue_221 test_setup_180 test_p01_first_clear
```

- 9 个套件、2,178 项断言通过，其中 `frame_playtest_roster` 97 项。跳过 0，脚本错误 0，非预期 ERROR 0，命令退出 0。加载 1,365 个脚本，38 类内容与作者数据一致。
- 选人及出征未发现异常。首胜写入失败重试、已结算局拒绝续玩、教程未完成拒绝开图、悬浮提示对象释放为原用例的负向检查。
- 角色卡布局用例有控件锚点警告。引擎退出时报告资源和 RID 未释放，属[测试脚本已登记的退出日志](../../../tools/expected_errors.txt)。未验证资源释放原因。
- 本轮未跑全量套件，未做导出包、画面或手柄实测。名单以本次加载到的 CharacterDef 为准，未合并的开发分支不在范围内。
