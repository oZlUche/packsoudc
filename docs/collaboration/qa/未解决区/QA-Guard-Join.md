# QA-Guard-Join · L1-20 候选合流

[开发 PR #1716](https://github.com/oZlUche/packsoudc/pull/1716) 头 6c10b052326bd23271088a69682a8977a1e8504e，代码 d9a1f9cd4，目标 `collab/p07-l1-06-pantheon-play-r1` 的 e73da6b9357a22201af27c51505c68ef7c54e5d8。[定向报告](../../../reports/testing/2026-12-17-p07-guard-scout-dual.md)。

GitHub 当前不可直接合并。`git merge-tree --write-tree e73da6b93 6c10b0523` 显示 `docs/changelog.md` 与 `docs/collaboration/推进/development.md` 两处内容冲突。未见代码冲突，未在合流树运行游戏。只影响后续合流，不阻塞换位预览。

检验线在候选整合时核对最新目标，保留双方开发记录、链接和版本归属。若需消冲突，仅在授权的整合范围处理。保留两个候选开关和关闭对照，复核编译与回放。原开发自测 0176049bf 的全量曾因首敌不直击失败，d9a1f9cd4 已改为筛可直击敌人，阶段回归时核对覆盖和退出码。不得将开发 PR 按纯修复合并。

### 12 月 17 日 · 同宿主的 L1-21

[#1724](https://github.com/oZlUche/packsoudc/pull/1724) 交件 0bf939924，目标 `collab/p07-l1-06-pantheon-play-r1` 的 e73da6b93。只读 `git merge-tree --write-tree e73da6b93 0bf939924` 同样只报 `docs/changelog.md` 和 `docs/collaboration/推进/development.md` 冲突。请在后续授权整合时保留两边版本和交件链接，不据此合并开发候选。未跑合流版，不阻塞 L1-22。
