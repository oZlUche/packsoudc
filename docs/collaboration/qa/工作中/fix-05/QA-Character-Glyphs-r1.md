# QA-Character-Glyphs · r1 · fix-05 认领记录

- 任务与轮次：[QA-Character-Glyphs](../../未解决区/QA-Character-Glyphs.md)（园丁、移栽、借土、嫁接、压舱与「敌人财富」正式名称的字集），r1；按协调安排一并补 main 已缺的「奶、酪、俯」（`tools/field_kit/alchemy.gd`，全量 168 字体 4 项失败）
- 线程与会话：fix-05（「修复验收返修(五)」）· 会话 session_011mv65cFJFBmfKzLksshiPu
- 认领时间：2026-12-16T23:55Z
- 基线：main `b5916dd60` → 分支 `fix/QA-Character-Glyphs` → PR 目标 `main`（勿合并）
- 在途字集改动：[#1601](https://github.com/oZlUche/packsoudc/pull/1601)（P05-7 候选）重裁字体，只新增「俯、奶、酪」。本单不碰 P05 候选；两者谁后合并谁重跑 `tools/font_charset.py` 与 `tools/subset_fonts.sh`（子集是二进制，不能文本合并）。
- 写入范围：`tools/font_charset.py`（正式名称预留字）、`assets/fonts/charset.txt` 与四个子集字体；本记录、简报与证据。名称引用：各候选按裁定保留过渡名（花匠、移苗、借地、接枝、压仓、敌人身家），正式接入时直接用正式名，本单不改开发候选分支。
- 下次交接点：交 PR（SHA、字形核对、命令与退出码）给检验线。
- 当前状态（2026-12-17T00:35Z）：代码 `3983f0b4e` 已交，[简报](../../../推进/2026-12-16-claude-QA-Character-Glyphs.md)，证据 `docs/reports/testing/evidence/2026-12-16-qa-character-glyphs/`。待检验线复测。
