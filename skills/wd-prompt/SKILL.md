---
name: wd-prompt
description: WD prompt技能。当用户提到"WD prompt"、提示词优化、Prompt Optimizer安装/使用/配置，或需要优化、评估、迭代提示词时使用。提供Prompt Optimizer的完整安装引导（网页版/桌面版/Chrome/Edge浏览器插件/Docker/Kimi插件），引导用户配置DeepSeek API key，并可调用本机已装好的优化服务直接完成提示词优化、评分和迭代。
---

# WD prompt

帮助用户安装、配置和使用 Prompt Optimizer（提示词优化器），并在本机直接提供提示词优化、评分与迭代服务。

## 触发后先判断场景

1. 用户想**安装/了解** Prompt Optimizer → 按下方"安装方式"引导，并主动询问 DeepSeek API key。
2. 用户想**直接优化/评估/迭代提示词** → 本机已装好 Kimi 插件版（MCP 服务 `prompt-optimizer`，已配置 DeepSeek 后端），直接调用对应工具完成，不必再走安装流程。
3. 用户报告调用失败/密钥失效 → 引导重新配置 API key（见"密钥配置"）。

## 安装方式（向用户逐项说明）

按使用场景推荐，给出具体步骤：

### 方式一：网页版（最快上手，无需安装）

打开 https://prompt.always200.com 即可使用。适合偶尔优化、不想装任何东西的用户。

### 方式二：Chrome / Edge 浏览器插件（推荐，随处可用）

安装链接：https://chromewebstore.google.com/detail/%E6%8F%90%E7%A4%BA%E8%AF%8D%E4%BC%98%E5%8C%96%E5%99%A8/cakkkhboolfnadechdlgdcnjammejlna

- Chrome 和 Edge 都从这个链接安装（Edge 兼容 Chrome 应用商店）。
- 装好后在任意网页的 AI 对话框（ChatGPT、Kimi、DeepSeek 等）旁都会出现优化按钮，写完提示词点一下即可优化。
- 首次使用需要在插件设置里填模型和 API key。

### 方式三：桌面版

从 GitHub Releases 下载对应系统的安装包：https://github.com/linshenkx/prompt-optimizer/releases

### 方式四：Docker 自部署（团队/私有场景）

```bash
docker run -d -p 8081:80 \
  -e VITE_OPENAI_API_KEY=你的key \
  -e MCP_DEFAULT_MODEL_PROVIDER=openai \
  --name prompt-optimizer \
  linshen/prompt-optimizer
```

访问 http://localhost:8081 ；MCP 服务在 http://localhost:8081/mcp 。

### 方式五：Kimi 插件（本机已装好）

本机已通过个人插件市场安装 `prompt-optimizer` 插件（Prompt Optimizer 的 MCP 服务版），直接在 Kimi 对话里说"优化这个提示词"即可触发。若用户在别的机器上需要同款能力，用 plugin-builder 技能按 `npx prompt-optimizer-mcp`（Python 服务，需 mcp<2 与 openai 依赖）包装安装。

## 密钥配置（必须主动提示）

**无论哪种安装方式，都需要一个 LLM API key 才能工作。主动询问用户：**

> 请提供你的 DeepSeek API key（形如 sk-xxxx，可在 https://platform.deepseek.com 的"API keys"页创建）。DeepSeek 性价比高，是推荐默认；也支持 OpenAI、Gemini、智谱、SiliconFlow 或本地 Ollama（免费、无需真实 key）。

- 拿到 key 后：Kimi 插件版由你写入本机插件配置（`D:\KimiData\daimon-share\plugin-sources\personal\prompt-optimizer\kimi.plugin.json` 的 `env.OPTIMIZER_API_KEY`），改完执行 cachebuster 升版本并重新注册，提醒用户在插件页点"更新"；浏览器插件/网页版/桌面版则指导用户在对应设置页自行填写。
- 对应的默认配置：`OPTIMIZER_API_BASE=https://api.deepseek.com/v1`，`OPTIMIZER_MODEL=deepseek-chat`。
- **不要在对话之外泄露或复述完整 key**；写入本地配置即可。

## 本机直接调用的工具（已配置好时）

| 工具 | 用途 |
|---|---|
| `optimize_user_prompt_basic` | 基础优化：消除模糊、补全要素 |
| `optimize_user_prompt_professional` | 5 维度分析 + 结构化深度优化 |
| `optimize_user_prompt_planning` | 复杂任务拆解为结构化步骤 |
| `iterate_prompt` | 按反馈迭代改进已有版本 |
| `evaluate_prompt` | 5 维度 0–100 评分 + 改进建议 |
| `optimize_image_prompt` | 中文想法 → 英文文生图提示词（Midjourney/SD） |

调用失败时优先检查：插件是否为最新版本（插件页"个人"标签）、API key 是否有效、DeepSeek 余额是否充足。
