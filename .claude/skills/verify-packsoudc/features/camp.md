# 营地（局外）

脚本 `walks/camp.gd`，`run.sh camp <截图目录>`。截图 7 张。

1. 新游戏 → 教程询问 → 【不需要】，`flow.show_meta()` → 营地屏（`META`）。截 `00-camp-<当前页>`。
2. 依次**真实点击**左侧页签 `camp._tab_btns`：出征、仓库、科技、委托、后勤、书架。每点一个，`camp.tab()` 或 `camp.page()` 等于该页签。各截一张。
3. 点不了的页签（未解锁、隐藏）打印 `VERIFY_INFO` 跳过，不算失败。

## 坑

- 新存档的后勤子页（集市、铁匠铺）是锁着的，显示「去办」的委托纸；要验证子页内容得先解锁。
- 子页签在 `sub_tab_buttons("logistics" / "commissions" / "shelf")` 里。
