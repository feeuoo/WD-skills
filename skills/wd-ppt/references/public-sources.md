# 公开来源与采用边界

本文件说明 WD ppt skill 的方法来源。第1–4项保留2026-11-14的核验记录；第5项于2026-11-18新增核验。上游内容可能更新，版本以各项记录为准。

## 公开技能

### 1. K-Dense — scientific-slides

- [公开 SKILL.md](https://raw.githubusercontent.com/K-Dense-AI/scientific-agent-skills/main/skills/scientific-slides/SKILL.md)
- [仓库目录](https://github.com/K-Dense-AI/scientific-agent-skills/tree/main/skills/scientific-slides)
- 已核验版本：v1.12；入口标记 last-reviewed 2026-10-01、MIT。
- 采纳：按听众、时限和汇报目的确定结构；先做逐页规划；图证与引文对应；逐页检查；准备问答。
- 数据边界：保留原始科学图表，或依据源数据确定性重绘。生成模型可能改变轴线、标签和数据点，附件并不保证真实性。
- 可编辑性：定量图表、精确公式、文字和指定模板优先采用可编辑幻灯片工具。
- 不采用为默认：固定生成服务、整页图像交付、每页新生成图片、固定页数和默认作者姓名。

版本漂移提示：本次本机入口为 v1.7，仍包含与公开 v1.12 不同的整页图像和默认作者建议。采用时应核对实际版本，不将本机副本称为最新公开规则。旧仓库 raw 地址已失效，上述新仓库地址可访问。

### 2. Anthropic — pptx

- [公开 SKILL.md](https://raw.githubusercontent.com/anthropics/skills/main/skills/pptx/SKILL.md)
- [GitHub 入口](https://github.com/anthropics/skills/blob/main/skills/pptx/SKILL.md)
- 许可声明指向上游 LICENSE.txt。本技能采用方法概括，不附带上游代码或模板。
- 采纳：区分新建、模板编辑和读取；结合文字提取与视觉预览；制作后验证文件结构、关系、图表和页面布局。
- 缩略图用于观察全篇结构；全尺寸页面用于检查字体、遮挡、溢出和数据标注。
- 改写：依据当前可用工具制作与验证；不能完成的检查如实说明。
- 不采用为通用要求：每页必须有图标或图片、固定背景组合、特定装饰母题、排斥蓝色等风格偏好。

## 学术表达原始指导

### 3. Assertion-evidence：判断与证据

- [Penn State 官方入口](https://writing.engr.psu.edu/speaking.html)
- [Michael Alley 现行 AE 教程](https://www.craftscicom.org/ae_tutorial.html)
- 核心方法：先写核心信息及其顺序，用一句判断表达本页信息，用视觉证据支持判断，把次要细节放进讲者备注。
- WD 适配：正式中文答辩可以保留“立项依据”“研究基础”等章节标题，在副标题或页底明确本页结论。
- 检查方法：只读各页判断句，应能理解需求、缺口、方案、依据和预期交付的关系。
- 不把“结论型标题”理解成夸大结果；尚未完成的工作应表达为目标、假设或计划。

### 4. Penn State 学位答辩教程

- [Tutorial for Creating a PhD or Master's Defense Presentation](https://www.assertion-evidence.com/dissertation_defense.html)
- 已读页面文字，未观看嵌入视频。
- 页面案例强调选择能在时间内讲清的研究部分，同时交代整体研究范围。
- WD 适配：主讲页保留评审决策所需的证据；完整方法、额外结果和详细比较放备用页。
- 边界：学位答辩强调已完成研究及独立贡献；项目申请强调待完成任务、可行性和验收。两类结构不可直接互换。

## 补充公开技能

### 5. Gabberflast — academic-pptx-skill

- [上游仓库](https://github.com/Gabberflast/academic-pptx-skill/)
- 核验日期：2026-11-18；版本固定为提交 [`9f2b703ffe8d1449851617665ab1ffb3516d54ac`](https://github.com/Gabberflast/academic-pptx-skill/commit/9f2b703ffe8d1449851617665ab1ffb3516d54ac)。已完整读取该提交的`SKILL.md`、`content_guidelines.md`、`slide_patterns.md`、`README.md`和`LICENSE`；仓库附带PDF未另行解析，不将其视为本次已核验内容。
- 主要依据：[内容与叙事规范](https://github.com/Gabberflast/academic-pptx-skill/blob/9f2b703ffe8d1449851617665ab1ffb3516d54ac/content_guidelines.md)、[页面模式](https://github.com/Gabberflast/academic-pptx-skill/blob/9f2b703ffe8d1449851617665ab1ffb3516d54ac/slide_patterns.md)。WD按已有规则去重后改写吸收，没有直接并入整套代码模式或独立安装另一入口。
- 实际根目录[LICENSE](https://github.com/Gabberflast/academic-pptx-skill/blob/9f2b703ffe8d1449851617665ab1ffb3516d54ac/LICENSE)及README声明MIT、Copyright (c) 2026 Gabberflast；原`SKILL.md`frontmatter却写Proprietary并指向不存在的`LICENSE.txt`。本次保留实际MIT版权和许可全文于[第三方许可](licenses/academic-pptx-MIT.txt)，记录这一元数据矛盾，不复制错误frontmatter。

| 上游方法 | WD吸收与适配 |
|---|---|
| SCR、漏斗和核心回答先行 | 按听众选择叙事顺序，尽早交代研究问题；不固定独立问题页或页码 |
| Ghost deck test | 只读标题/规划判断检查承接；短标题、问题或方法名仍可使用 |
| 证据直接支持判断，图上标出关键发现 | 主图有可定位的关键读出；不遮挡数据，不删掉改变结论的对照与限制 |
| 只展示有时间讨论的图 | 主讲图证有实际讲述用途，旁支转入允许的备用；相关多面板可共同构成一个证据单元 |
| 图与表的选择 | 趋势/分布/比较优先合适图形，精确值和条件核对可用表格 |
| 国际听众与无障碍 | 首次解释缩写，颜色配合非颜色标记；按分发需求设置并核对替代文本/阅读顺序 |
| 结论留在屏幕上供问答 | 默认停留或返回科学总结；文献、致谢、联系信息依模板和需要安排 |

不沿用为硬规则：每页完整句标题、严格一图、固定三色/单字体/图左文右、40英语词、每分钟一页、统一提前1–2分钟、超过10页先批准、超过15页必加导航、必加二维码或独立参考文献页。它们不能覆盖用户模板、中文表达、正式通知和已授权工作。

不沿用“论文图一律重画”或“学术场合自动获得图片重用许可”的概括：有原始数据才忠实重绘；清晰源图可裁切放大，来源、分享范围及适用许可仍须按实际材料处理。上游PptxGenJS示例含固定画布坐标、工具依赖和规则矛盾，本次只提炼信息结构；技术实施采用当前可用工具并实际验证。

## 综合采用原则

以下为本次综合判断，不是某一个公开来源的原文规范。

| 议题 | WD 采用方式 |
|---|---|
| 页数和时长 | 由实际限时、核心论点及讲述试排决定；不设每分钟一页硬规则 |
| 单页组织 | 评审问题、主要判断、证据、对项目的含义互相对应 |
| 多图页面 | 允许多个图共同证明同一判断；无关证据拆页或移至备用 |
| 原始数据 | 真实图表和来源数据优先；禁止以生成图替代实验结果 |
| 配色和版式 | 继承用户模板及样例中的有效结构；不照搬上游装饰偏好 |
| 已有授权 | 在已授权范围持续完成；缺失且影响结果的信息才需要澄清 |
| 证据核验 | 公开方法来源不能证明项目科学主张；项目主张仍需独立来源 |
| 完成声明 | 分开报告内容检查和视觉检查；未渲染不能称视觉验证通过 |

本机academic-pptx的对应上游已按第5项核验。ARIS paper-talk/paper-slides此前提供的参考样式与科学内容分离、原稿保留等启发，仍未在本次核验对应公开上游；不继承其特定模型、会议、文件格式或审批流程。
