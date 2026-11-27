# agent-skills

个人智能体协作规范与技能库。私有仓库，版本化管理日常使用的行为准则、方法论技能和操作规范，供多个智能体共用同一套标准。

**本仓库是唯一真相源。** 各环境的技能目录通过符号链接指向 `skills/` 下的对应子目录，改这里即全局生效。

## 仓库结构

```
agent-skills/
├── rules/
│   ├── 主人工作准则.md          # 最高效力行为准则 v1.3（现行）
│   └── history/
│       └── 主人工作准则_v1.0.md  # 已停止维护的历史版本，只增不改
├── skills/
│   ├── master-work-rules/
│   │   └── SKILL.md             # 准则的技能化形式，供智能体加载
│   ├── clarify-before-acting/
│   │   └── SKILL.md             # 前置澄清方法论（准则第 1.5 步的支撑）
│   └── host-rules/
│       └── SKILL.md             # 会签主持人岗位技能（只裁定不代做）
└── docs/
    ├── GitHub操作规范.md        # 本机 SSH 配置与推送流程 v1.1
    └── protocol-envelope-v1.md  # 多智能体会签信封协议 v1.3a（唯一协议正文）
```

## 各文件说明

| 文件 | 作用 | 何时读 |
|---|---|---|
| `rules/主人工作准则.md` | 六条工作准则 + 优先级冲突裁决 + 标准执行流 + 绝对禁止 + 自检清单 | 任何任务开始前、交付前 |
| `skills/master-work-rules/SKILL.md` | 准则的技能封装，含 frontmatter 便于智能体自动加载 | 智能体启动时 |
| `skills/clarify-before-acting/SKILL.md` | 任务有歧义或缺参数时，如何提出最多 3 个带选项的问题 | 判断该不该先问时 |
| `docs/GitHub操作规范.md` | 本机 SSH 已打通，克隆/推送/自检的完整流程与故障对照表 | 涉及 GitHub 操作时 |
| `skills/host-rules/SKILL.md` | 主持人岗位边界、T/R/DONE 收发规则、状态机与升级规则 | 需要主持会签线程或封签时 |
| `docs/protocol-envelope-v1.md` | 信封协议正文：字段骨架、四类词表、机械校验、例外规则 | 写/校任何 T、R、DONE 前 |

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

## 多环境写入分工（2026-11-19 实测定稿）

**只有一台机器负责写，其余环境只读。**

| 环境 | 认证方式 | 权限 | 职责 |
|---|---|---|---|
| Mac（本地） | 账号级 SSH 密钥 | **读写** | **唯一写入点**：所有修改、提交、推送在这里做 |
| 云端（vm） | 仓库级 Deploy Key | **只读**（认证可过、可 pull、push 被拒） | 只执行 `git pull`，**禁止在云端 commit / push** |

云端 Deploy Key 的 `Allow write access` 实际未生效，实测推送返回 `Please make sure you have the correct access rights`。**该权限位不支持在此环境修改，因此维持只读，不作为缺陷处理。**

在云端要改准则时的正确做法：

```bash
# 云端：改完不提交，只保留工作区改动（或用 patch 带走）
git diff > /tmp/change.patch
# 回 Mac：取回改动并提交推送
git apply /tmp/change.patch && git add -A && git commit -m "..." && git push
# 云端再拉取
git pull --rebase
```

若在云端误提交了，不要 push，用 `git reset --soft origin/main` 撤回提交、保留文件改动，再按上面把改动带回 Mac。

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

## 技能路径：哪些真会被加载

平台的技能根目录列表里可能列出多处路径，但**只有两类会真正注册技能**，其余即使列出来也不生效。

| 类别 | 识别规则 | 用途 |
|---|---|---|
| 系统技能目录 | 路径含 `.skills`（且不含 `.user_skills`） | 平台安装的系统技能，不要往里放自定义技能 |
| 用户技能目录 | 路径含 `.user_skills` | **自定义技能唯一生效位置** |

**判定方法（不靠记路径）：**

1. 看会话里已加载技能的来源标注，形如 `S1/xxx` 或 `S2/xxx`：`S1` 对应系统技能目录，`S2` 对应用户技能目录。若某自定义技能的实际来源不是 `S2`，说明它没被用户目录接管。
2. 或直接实测：往候选路径放一个**独有命名**的测试技能，新开一个会话看它是否出现在技能列表。**本会话内改动不会生效**——技能在会话启动时扫描加载。

**已验证的反例**：某产品工作区自带的 `skills/` 目录会出现在技能根目录列表里，但平台配置并未登记它，已注册的自定义技能全部来自 `.user_skills`。把技能只放在该目录下等于没放；删除其中的文件不影响任何功能。

## 版本

- 准则：v1.3
- GitHub 操作规范：v1.1（2026-11-19 实测）
- 会签信封协议：v1.3a（2026-11-22 卡片配对与评分口径）
- 主持人技能：v1.3a

## 提交约定

```bash
git add -A
git commit -m "描述改了什么"
git push
```

<!-- md-only NA 验收样例：本次改动只含文档，ocr 不覆盖，应判 na 而不是通过或失败 -->
