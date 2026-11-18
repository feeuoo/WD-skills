# WD skills

个人科研技能库。仓库应始终保持 **Private**，只保存选定的技能说明、参考规范和维护脚本；不保存账号配置、密钥、项目申请书、原始实验数据或临时文件。

## 技能

| 目录 / 调用 | 显示名称 | 用途 |
|---|---|---|
| `skills/wd-funding` / `$wd-funding` | WD funding | 国家重点研发申报，项目实施、中期/验收报告及配套数据集 |
| `skills/wd-project` / `$wd-project` | 旧调用兼容入口 | 转入 WD funding 的项目报告规范，需同时安装 wd-funding |
| `skills/wd-ppt` / `$wd-ppt` | WD ppt skill | 科研与项目答辩的内容、证据和页面规范 |
| `skills/wd-research` / `$wd-research` | WD research | 选题调研、可行性论证和立项决策报告 |
| `skills/wd-writing` / `$wd-writing` | WD writing | 高水平英文论文写作与润色、cover letter、审稿回复及 Zotero 引文核验 |

`skills/` 是统一源文件。日常修改在这里进行，再更新各客户端的安装副本。显示名称与内部调用名分开保存；内部名称保持小写连字符。

## 第一次使用

使用 GitHub Desktop 克隆本仓库，或在已登录 GitHub 的 Git 环境中执行：

```powershell
git clone https://github.com/feeuoo/WD-skills.git D:\AI\WD-skills
Set-Location D:\AI\WD-skills
```

先预览将更新的技能，再明确应用：

```powershell
.\scripts\sync-skills.ps1 -Target Codex
.\scripts\sync-skills.ps1 -Target Codex -Apply
.\scripts\sync-skills.ps1 -Target Claude -Apply
```

脚本只处理本仓库的五个技能，不修改其他已安装技能。内容相同则跳过；有差异时先把旧技能文件夹移入目标目录之外的备份，再安装新版本。备份位置由结果中的 `BackupPath` 给出。失败时保留可恢复的旧版本。

默认备份位于用户目录下的 `.wd-skills-backups`。如果技能安装目录在另一块磁盘，请指定与目标同卷、且位于技能目录之外的备份位置，例如 `-Destination D:\MyAgent\skills -BackupRoot D:\WD-backups`；脚本不会通过删除旧目录来绕过跨卷限制。更新时不要同时在其他程序中编辑同一技能。

## 每次更新

1. 修改前先拉取最新版本。修改完在 GitHub Desktop 检查差异，提交后点击 Push origin。
2. 其他电脑点击 Fetch origin / Pull origin，再运行对应客户端的同步命令。
3. 也可用以下命令先进行快进拉取，再更新本机 Codex：

```powershell
.\scripts\sync-skills.ps1 -Target Codex -Pull -Apply
```

`-Pull` 要求本地仓库干净，且远程更新可直接快进；遇到未提交修改或分叉会停止，不自动覆盖、合并或强推。没有 `-Apply` 时只预览，不拉取、不写入。脚本不会自动提交或推送，也没有设置周期任务。

如果客户端里的技能曾被单独修改，先把希望保留的修改合并回 `skills/`，再分发；这样可以避免几个客户端各自维护不同版本。

## 其他客户端

| 参数 | 默认安装位置 |
|---|---|
| `-Target Codex` | `$CODEX_HOME/skills`，未设置时为用户目录下 `.codex/skills` |
| `-Target Claude` | 用户目录下 `.claude/skills` |
| `-Target KimiCode` | `$KIMI_CODE_HOME/skills`，未设置时为 `.kimi-code/skills` |
| `-Target Agents` | 用户目录下 `.agents/skills`，供支持该通用位置的客户端使用 |
| `-Destination <目录>` | 明确指定的技能根目录，用于其他客户端或隔离测试 |

客户端目录规则随版本可能变化，安装后确认它的技能列表已出现对应名称。不要同时向同一客户端会扫描的多个位置重复安装同名技能。

Kimi 网页/桌面或其他云端服务需要按平台支持的方式导入技能包，不能把本地目录更新等同于云端自动同步。GitHub只同步文件，不同步模型权限、软件依赖、账户登录或对话记忆。

## 检查与恢复

```powershell
.\tests\test-sync.ps1
```

测试只使用独立临时目录，检查预览、首次安装、重复运行、更新备份、兼容依赖和路径边界。正式更新不会删除其他技能。

需要恢复时，先退出正在使用该技能的任务，保留当前安装副本，再把对应 `BackupPath` 中的旧技能目录复制回客户端技能根目录。仓库中的旧版本还可通过 Git 历史查看；不要用强推或整库覆盖处理单个技能问题。

本库参考文件中的项目名称和页码仅用于追溯方法来源，不表示原项目文档随库分发。没有额外授予公开发布或第三方素材再许可。

## WD writing

调用 `$wd-writing`，提供指定稿件、目标期刊（如已确定）和修改范围。技能按任务读取写作、润色、投稿信、审稿回复和质量检查规范；每类文件均判断引用需求。英文正文基于现有证据，不虚构数据、文献或已完成实验。

Zotero 文献身份、论断支持、文档引用功能分别核验。Word 原生引文与 Refresh、TeX/Markdown 编译引用、静态文本会明确区分；没有引用需求的 cover letter 可记录为不适用。可选的只读 DOCX 结构检查不能证明 Zotero Refresh，也不会修改文档或文献库。

仅安装这一个技能：

```powershell
.\scripts\sync-skills.ps1 -Target Codex -Skill wd-writing -Apply
.\scripts\sync-skills.ps1 -Target Claude -Skill wd-writing -Apply
python .\tests\test-writing-citations.py
```

`wd-writing` 可独立使用，已安装的 Nature writing/polishing/citation 或 Zotero 工具可提供额外能力。其来源说明只保留方法和定位，不包含写作宝典原件、稿件全文或真实审稿意见。
