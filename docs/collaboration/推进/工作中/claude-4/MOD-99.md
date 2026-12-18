# MOD-99 · 集市付费刷新与返营补货分开结算 · claude-4 认领

| 项 | 值 |
| --- | --- |
| 任务 | [MOD-99](https://github.com/oZlUche/packsoudc/blob/main/docs/collaboration/推进/发布/模块化核查与分批改造.md#m99) |
| 轮次 | r1 |
| 线程 | claude-4 |
| 会话标记 | c4-fbfa39d7 · 0d660cf3 |
| 认领时间 | 2026-12-18 01:47 UTC |
| 基线 | `cdf45afab27acacf718c587d548c31f55b5d5f6d`（#1797，MOD-05） |
| 分支 | `collab/mod-99-market-restock-r1` → `collab/mod-05-camp-r1` |

## 写入范围

本记录与同级 `MOD-99-evidence/`；新增 `core/meta/mod_99/`、`tests/**/test_mod_99_*`、`tools/mod_99_*` 及对应 UID。MOD-05 实现、集市原商品池 / 权重 / 费用、存档、注册表、界面与双语只读；公共入口与正式接线交一线。

## 下一交件点

A1：为 refresh_market（付费）与 after_run_market（免费返营补货）分设提交入口，沿用 Mod05CampHost 的两项开关。付费按报价时摊位版本、费用与请求号核对；免费按实际趟号去重；只读预览不抽取。核同趟两次返营、刷新后旧价确认、余额不足、两项分别关、读回重发、提交中断。
