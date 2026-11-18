# agent-skills

个人智能体协作规范与技能库。私有仓库，版本化管理日常使用的行为准则、方法论技能和操作规范，供多个智能体共用同一套标准。

## 仓库结构

```
agent-skills/
├── rules/
│   └── 主人工作准则.md          # 最高效力行为准则 v1.2
├── skills/
│   ├── master-work-rules/
│   │   └── SKILL.md             # 准则的技能化形式，供智能体加载
│   └── clarify-before-acting/
│       └── SKILL.md             # 前置澄清方法论（准则第 1.5 步的支撑）
└── docs/
    └── GitHub操作规范.md        # 本机 SSH 配置与推送流程 v1.0
```

## 各文件说明

| 文件 | 作用 | 何时读 |
|---|---|---|
| `rules/主人工作准则.md` | 六条工作准则 + 优先级冲突裁决 + 标准执行流 + 绝对禁止 + 自检清单 | 任何任务开始前、交付前 |
| `skills/master-work-rules/SKILL.md` | 准则的技能封装，含 frontmatter 便于智能体自动加载 | 智能体启动时 |
| `skills/clarify-before-acting/SKILL.md` | 任务有歧义或缺参数时，如何提出最多 3 个带选项的问题 | 判断该不该先问时 |
| `docs/GitHub操作规范.md` | 本机 SSH 已打通，克隆/推送/自检的完整流程与故障对照表 | 涉及 GitHub 操作时 |

## 使用方式

智能体读取任意一份时，路径建议按本地实际位置替换：

- 准则主文件：`/Users/apple/Documents/多智能体协作文件夹/00-主人工作准则-所有智能体必读.md`
- 技能库：`/Users/apple/DoubaoWork/skills/`
- GitHub 规范：`/Users/apple/Documents/多智能体协作文件夹/Skills/GitHub操作规范.md`

本仓库是这三处的**版本备份**，内容与本地保持一致。修改流程：先改本地文件，验证后再同步到这里提交。

## 版本

- 准则：v1.2
- GitHub 操作规范：v1.0（2026-11-18 验证）

## 提交约定

```bash
git add -A
git commit -m "描述改了什么"
git push
```

推送走 SSH（`git@github.com:ClementGu/agent-skills.git`），不使用 HTTPS + token。
