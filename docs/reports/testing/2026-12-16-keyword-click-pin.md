# 点击关键词固定悬浮窗 · 2026-12-16

基于 main 的 f543781c9，使用 Godot 4.7.1 无头模式。11 个套件、1213 项断言通过，跳过 0，未覆盖 0，脚本错误 0，退出码 0。引擎退出时仍报告 80913 个 ObjectDB 实例及 5137 个资源未释放，未定位来源。

## 操作与结果

1. 在选牌面板显示 god_brute_burn。用 Viewport.push_input 依次向「怒气」「灼伤」和普通文字发送左键按下、松开事件，以测试子类记录 choose 调用次数。三次累计为 0、0、1。前两次分别固定 mech:rage 和 buff:scorch，按钮松开后恢复悬停外观，最后一次收窗。移除和选择共用 choose 入口。
2. 在已固定的道具说明里，悬停不足 0.25 秒无子窗，达到阈值后出现预览。点击已有预览对应的词直接固定。点击另一词立即切换并固定，移出词后仍可进入子窗。重复点击同一词保留下级窗。离开整串窗和来源或按 Esc 仍能收起。
3. 匕首说明尚未固定时点击配方词，父子窗一起固定。再点击子窗中的匕首，第三层立即固定。现有层数上限和百科跳转测试仍通过。

## 复测

```sh
godot --headless --path . --script res://tests/run_tests.gd -- test_card_terms test_tooltip test_recipe_tip test_codex_link test_term_self_name test_level_372 test_card_wrap test_card_gifts test_god_earth test_pantheon_377
```

- 游戏问题：开发中曾因拦截松开事件导致牌面保留按下外观。改为让按钮完成松开，只跳过这次选牌，输入复测通过。
- 测试环境：预装 4.6.3 在祭坛及经验条路径报 Array[FaithPerk] 和 Array[Signal] 返回类型错误。改用项目版本 4.7.1 复测。
- 独立内容检查未通过。4.6.3 的 tools/check_content.gd 报告 tools/field_kit/alchemy.gd 用到的「奶、酪、俯」缺字，字集与正文字体共 6 处。本次未改相关工具或字体。
- 预期负向用例：第四层开窗返回空值，符合深度限制。
- 未覆盖：全量套件、图形桌面实机操作、各语言与字号的完整布局。悬浮窗内部点击由富文本信号模拟。
