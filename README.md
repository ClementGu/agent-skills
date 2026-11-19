# agent-skills

个人智能体协作规范与技能库。私有仓库，版本化管理日常使用的行为准则、方法论技能和操作规范，供多个智能体共用同一套标准。

**本仓库是唯一真相源。** 各环境的技能目录通过符号链接指向 `skills/` 下的对应子目录，改这里即全局生效。

## 仓库结构

```
agent-skills/
├── rules/
│   └── 主人工作准则.md          # 最高效力行为准则 v1.3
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

## 真相源规则

- **唯一真相源 = 本仓库。** 同一文件出现多个副本时，比对版本号，最高版本号为真相源。
- 各环境的技能目录**不是副本**，而是指向本仓库的符号链接。因此不存在"仓库与本地不一致"的情况：改仓库即改全局，`git pull` 即完成同步。
- 任何环境都不得在技能目录里直接编辑文件——那会写到仓库里，但绕过了提交，容易与其他环境冲突。

## 修改流程

```bash
# 1. 在本仓库改文件
# 2. 提交并推送
git add -A
git commit -m "描述改了什么"
git push
# 3. 其他环境同步
git pull --rebase
```

推送走 SSH（`git@github.com:ClementGu/agent-skills.git`），不使用 HTTPS + token。

## 链接自检（新环境接入后运行）

以下命令不写死路径，按本机实际情况探测：

```bash
# 1. 找到本机技能根目录（智能体的系统提示会给出；找不到时按此探测）
ls -d ~/*/skills ~/.doubao/agent_mode/workspace/.user_skills 2>/dev/null

# 2. 确认技能目录是符号链接，而不是普通文件
ls -la <技能根目录>/master-work-rules
# 期望：l 开头、带 "->"，指向本仓库的 skills/master-work-rules

# 3. 确认链接内容与仓库一致
md5sum <技能根目录>/master-work-rules/SKILL.md skills/master-work-rules/SKILL.md
# 期望：两个哈希相同
```

若第 2 步显示为普通文件（`-` 开头而非 `l` 开头），说明该环境仍是独立副本，需按上一步重建软链。

## 版本

- 准则：v1.3
- GitHub 操作规范：v1.0（2026-11-18 验证）

## 提交约定

```bash
git add -A
git commit -m "描述改了什么"
git push
```
