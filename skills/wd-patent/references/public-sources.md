# 公开来源与采用边界

本文件说明 WD patent 的方法来源与整合边界。上游内容可能更新，版本以本次记录为准。

## 上游技能

### handsomestWei — patent-disclosure-skill

- [上游仓库](https://github.com/handsomestWei/patent-disclosure-skill)
- 核验日期：2026-11-24；核验副本为本机 Kimi 插件安装目录（安装时间 2026-10-08），对应上游 `SKILL.md` 声明版本 **5.0.0**。
- 许可：MIT License，Copyright (c) 2026 handsomestWei。全文保留于 [patent-disclosure-MIT.txt](licenses/patent-disclosure-MIT.txt)。
- 整合方式：**整体并入**。九个子技能（patent-disclosure / patent-application / patent-docket / patent-search / patent-reader / patent-chart / patent-map / patent-oa / patent-exam-policy）连目录原样保留在 `skills/` 下，含 prompts、tools、references、tests、examples；根级 `requirements.txt` 一并保留。

## 采用与改写对照

| 上游内容 | WD 处理 |
|---|---|
| 根级 `SKILL.md` 路由（能力总览、路由判定表、须点名门禁、通则、目录、环境与约定、执行前核对） | 保留全部规则，改写为 WD 入口 `SKILL.md`，新增与其他 WD 技能的分工和 WD 工作原则 |
| 九个子技能（含 prompts / tools / references / tests / examples） | 原样并入，不改写分步指令；路径约定「相对技能根」在新布局下保持一致 |
| 上游 `README.md` 与 `docs/` 效果图 | 不并入；WD 侧重写简要 README，不使用上游宣传图文 |
| 上游 `INSTALL.md`、`kimi.plugin.json`、`scripts/generate-star-history.py` | 不并入；安装分发由本仓库 `scripts/sync-skills.ps1` 负责 |
| 示例材料（示例 docx / pptx）与 patent-map 的 IPC 数据 csv | 随子技能保留，经仓库 `.gitignore` 显式路径例外纳入版本管理 |

## 综合采用原则

- 上游子技能的流程、门禁和工具约定以其各自 `SKILL.md` / `prompts/` 为准；WD 入口只做路由、分工和共用工作原则，不覆盖包内细则。
- 专利产出（交底书、申请底稿、对照表、答复草稿）是工作底稿，不构成法律意见；正式递交前须由专利代理师或申请人核定。
- 上游依赖浏览器自动化（Playwright / CNIPA 抓取）、本地模型（专利地图向量）和可选 Python 组件；组件不可用时如实说明，不静默降级为编造结果。
- 后续上游更新按本文件记录的版本差异逐次核验后再合并，不自动跟踪上游 main 分支。
