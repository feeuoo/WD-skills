# WD skills

个人科研技能库。仓库应始终保持 **Private**，只保存选定的技能说明、参考规范和维护脚本；不保存账号配置、密钥、项目申请书、原始实验数据或临时文件。

## 技能

| 目录 / 调用 | 显示名称 | 用途 |
|---|---|---|
| `skills/wd-funding` / `$wd-funding` | WD funding | 中国科研资助项目申请、答辩、年度/科技报告、预算审计及经费/任务说明 |
| `skills/wd-project` / `$wd-project` | WD project | 纯科研：学生讨论、具体研究思路、方法学与文献探索、研究 outline 和可行性判断 |
| `skills/wd-ppt` / `$wd-ppt` | WD ppt skill | 简洁学术/会议报告、规范项目答辩与学位答辩；逐页图证、讲稿、诊断和重构 |
| `skills/wd-writing` / `$wd-writing` | WD writing | 高水平英文论文写作与润色、cover letter、审稿回复及 Zotero 引文核验 |
| `skills/wd-prompt` / `$wd-prompt` | WD prompt | Prompt Optimizer 安装引导（网页/桌面/浏览器插件/Docker/Kimi 插件）、DeepSeek API key 配置，及提示词优化、评分与迭代 |
| `skills/wd-patent` / `$wd-patent` | WD patent | 中国专利交底书与申请底稿、著录检索、通俗解读、专利地图、审查答复辅助；整合 handsomestWei/patent-disclosure-skill，底稿不构成法律意见 |
| `skills/wd-handoff` / `$wd-handoff` | WD handoff | 会话收尾时生成高信息密度任务交接文档（Handoff Brief），供新会话无缝接续任务 |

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

脚本同步本仓库的七个技能。内容相同则跳过；有差异时先把旧技能文件夹移入目标目录之外的备份，再安装新版本。备份位置由结果中的 `BackupPath` 给出。安装 `wd-project` 时会将已合并的旧 `wd-research` 移至同类备份，避免保留两个活跃入口；其他技能不受影响。失败时保留可恢复的旧版本。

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

测试只使用独立临时目录，检查预览、首次安装、重复运行、更新备份、旧入口迁移和路径边界。正式更新不会删除其他技能。

需要恢复时，先退出正在使用该技能的任务，保留当前安装副本，再把对应 `BackupPath` 中的旧技能目录复制回客户端技能根目录。仓库中的旧版本还可通过 Git 历史查看；不要用强推或整库覆盖处理单个技能问题。

本库参考文件中的项目名称和页码仅用于追溯方法来源，不表示原项目文档随库分发。没有额外授予公开发布或第三方素材再许可。

## WD project、WD funding 与 WD ppt

`WD research` 已并入 **WD project**，统一使用 `$wd-project`，不再保留 `$wd-research` 活跃入口。WD project 面向学生与导师的纯科研工作：具体科学问题、假设、方法学与文献探索、研究思路/实验 outline、最小前置验证和科研可行性报告。相关研究比较服务于科学判断，不默认套国家需求、产业化、验收指标或申报预算。默认调研引用使用 Zotero Nature 样式，有指定样式时从其要求，并明确真实引文操作和未验证环节。

WD funding 负责面向资助方和管理部门的中国科研项目文书，包括申请、答辩、年度/科技报告、中期/验收、预算审计支撑和经费/科研任务解释说明。原 WD project 的执行报告规范继续保留于此。按具体资助计划核对要求，不把重点研发模板套到所有基金，也不把审计自查写成正式审计结论。

按交付目的区分：学生讨论的“这个方法能否做成、先做什么实验”用 WD project；主管部门要求的“项目任务完成情况、预算调整原因”用 WD funding。科研报告、开题或论文 outline 不因出现“项目”一词就进入申报格式。

WD ppt 负责页面、图证、讲稿和演练。中国资助项目答辩由 WD funding 核对管理口径，结合 WD ppt 完成呈现；学生科研汇报不强套申报结构。论文写作由 WD writing 负责。这些是能力分工，不是强制安装依赖，也不应导致来回转交、停止已授权制作。

WD ppt 增加页面—讲稿—图证一致性诊断、指标口径台账、合理对标、任务/里程碑/预算对应、风险和问题索引。主线页数与讲述时间服从当前通知；来源示例中的数字、机构身份和“领先”判断不能直接套用。

学术报告以问题、方法、关键证据、解释/局限和下一问题推进，优先减少重复文字与密集拼图；项目答辩按评审要求完整回应任务、指标、基础、进度、风险与适用经费内容。学位答辩以科学贡献和学校要求为准。三种用途可共享用户的白底、清晰标题和少量强调色，不用颜色决定报告类型。三份追加PDF共81页的风格来源与核读范围见 `skills/wd-ppt/references/source-analysis.md`，原图不随库发布。

WD ppt已吸收[Gabberflast/academic-pptx-skill](https://github.com/Gabberflast/academic-pptx-skill/)的叙事顺序选择、标题/判断主线检查、关键读出标注、图表选择与问答收束方法，并补充分发文件的无障碍检查。按实际听众、模板和科学证据适配，保留短标题与相关多面板，不强加固定字数、配色、页序或额外审批。来源版本、采用边界与MIT许可见[公开来源说明](skills/wd-ppt/references/public-sources.md)。

```powershell
.\scripts\sync-skills.ps1 -Target Codex -Skill wd-ppt,wd-project
.\scripts\sync-skills.ps1 -Target Codex -Skill wd-ppt,wd-project -Apply
```

首次迁移前，若本机 `wd-research` 有独立修改，先将需要保留的内容合并到仓库的 `wd-project`。预览只展示计划，`LegacyAction=Archive`表示会归档旧入口；应用时先完成并核验 `wd-project` 安装，再在同一可恢复操作内归档旧 `wd-research`，位置见 `RetiredBackupPath`。不安装 project 的局部同步不会迁移 research。旧入口不存在时不重复创建备份。

从旧版首次迁移时，先单独执行 Git Pull，再运行新版同步脚本。若旧脚本在 `-Pull -Apply` 后仍按旧清单报告缺少 `wd-research`，先检查工作区，再重新运行已更新的脚本；不要为此恢复旧入口或跳过源文件检查。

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

## WD patent

调用 `$wd-patent`，提供研发材料、交底目录、公开号或检索条件。技能完整整合 [handsomestWei/patent-disclosure-skill](https://github.com/handsomestWei/patent-disclosure-skill)（MIT，核验版本见 [公开来源说明](skills/wd-patent/references/public-sources.md)）的九个子技能：交底书编写（发明/实用新型/外观设计）、申请文件四件套、案卷会稿、著录检索、通俗解读与 Obsidian 入库、专利地图、审查答复辅助、权利要求对照表底稿、审查政策简报。子技能原样保留于 `skills/wd-patent/skills/`，入口路由与工作原则由 WD 侧 `SKILL.md` 提供。

交底是默认入口；申请文件、案卷、专利地图、审查答复、政策简报、对照表为须点名能力，不随交底或解读自动进入。技术事实只来自用户材料与实际检索，未披露项写入问题清单；全部产出为底稿，不构成法律意见，正式递交前由专利代理师或申请人核定。

仅安装这一个技能：

```powershell
.\scripts\sync-skills.ps1 -Target Codex -Skill wd-patent -Apply
```

子技能脚本的 Python 依赖见 `skills/wd-patent/requirements.txt`（docx 出图、公式 OMML、mermaid 渲染、CNIPA 浏览器抓取各有可选组件）。专利地图的向量模型与 Obsidian 生态配置见各子技能自带文档；组件不可用时如实说明，不静默降级。技能目录树较大（约 470 个文件，含示例材料），首次同步与备份耗时相应增加。

## WD handoff

调用 `$wd-handoff`，在会话收尾、换机或需要另开会话接续任务时使用。技能输出严格五段的结构化交接文档（Handoff Brief）：核心目标与角色设定、已确认的约束与规则、当前进度与已定稿成果、待解决的问题与下一步计划、关键数据/变量字典；仅纳入当前会话已确认信息，不确定项标注“未确认”或“需用户确认”，并保留本地文件索引与技能引用优先次序。新会话粘贴该文档即可接续，不重复已完成工作。

仅安装这一个技能：

```powershell
.\scripts\sync-skills.ps1 -Target Codex -Skill wd-handoff -Apply
```

## 用户习惯与方法的维护

用户提供的 `claude skill-20260808.zip` 仅作为方法来源；其原始画像、聊天内容和10个独立技能不直接安装或上传。兼容做法归入四个现有入口：科研证据与方法探索归WD project，正式申报/管理审查归WD funding，演讲图证与文件核验归WD ppt，稿件整包审查、科学主张和论文图审查归WD writing。

默认采用用户明确确认的方式：**已有授权就连续完成，仅关键取舍再询问**。只要求审查时不自动改文件；科学或格式决策会实质改变交付且无法从既有约定判断时再问。对新来源与现有规则的真实冲突列明差异、影响和建议，由用户选择；不能把来源作者推测、个案参数或固定文件套餐升级为永久习惯。

保留原件、按论点及条件去重、证据与推断分开、保存后实际核验、报告确切改动和未验证项是共同原则。大任务保留计划和证据记录，小问题只交付足以解决当前问题的内容。Zotero原生操作、可编辑图形、实际渲染/演练均按真正完成的状态报告。
