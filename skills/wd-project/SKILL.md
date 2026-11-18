---
name: wd-project
description: WD 项目报告旧调用的兼容入口。用户使用原 wd-project 名称时，转用 WD funding 中的模块测试、阶段进展、中期/验收、应用案例和配套数据集规范。
---

# WD project — WD funding 兼容入口

项目报告规范已并入 **WD funding**，本入口保留原 `$wd-project` 用法，不再维护独立规则。

1. 从本文件所在目录读取 [WD funding 主入口](../wd-funding/SKILL.md)，按当前交付物选择报告或数据集模式。
2. 读取 [报告与数据集规范](../wd-funding/references/project-reporting.md)，保留现有报告结构、指标口径、证据范围及WD默认版式。
3. 不因旧调用而扩展为申请书起草，也不同时套用申报格式。用户明确要求申报或跨阶段工作时，按主入口相应模式处理。

本兼容入口依赖同级安装的 `wd-funding`。若上述路径不存在，先通过当前环境的技能列表定位 `wd-funding`；仍不可用时说明需一同安装主技能，不凭记忆声称已执行其规则。跨工具分发时优先安装完整 `wd-funding`；需要旧调用时再同时安装此目录。
