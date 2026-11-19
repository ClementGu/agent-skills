---
name: GitHub 操作规范
version: 1.1
type: environment-operations-spec
applies_to: 所有需要操作 GitHub 的智能体
authority: 本机 GitHub 操作的唯一权威说明
location: /Users/apple/Documents/多智能体协作文件夹/Skills/GitHub操作规范.md
last_verified: 2026-11-19
---

# GitHub 操作规范 v1.1

> **本文件是全公共路径下唯一的一份**：所有智能体都从这里读取，不在各自环境复制副本，避免出现版本分裂。
> 机器实际连通状态会变，**每次动手前先按"第 4 节 动手前自检"实测一遍**，不要凭本文件的记录直接开干。

---

## 一、本机现状（Mac，2026-11-19 实测）

> 本节只描述**可写环境**（主人本机）。其他环境（云端 / 远程执行机）的权限与分工见规则 5，不要拿本节结论套到那些环境上。

| 项 | 实际值 |
|---|---|
| GitHub 账号 | **ClementGu** |
| 认证方式 | **SSH 密钥**（本机**没有** Personal Access Token） |
| 私钥 | `~/.ssh/id_ed25519`（411 字节，权限 `600`，创建于 2026-04-09） |
| 公钥 | `~/.ssh/id_ed25519.pub`（ED25519，指纹 `SHA256:uyxVlvyGtePtR0hfTzz8PKvC8ZNVELvHxqhNt/k0CdY`） |
| 公钥注释 | `gujun0305@126.com`（**仅标签，不参与认证**，与提交邮箱不一致不影响推送） |
| `user.name` | `ClementGu` |
| `user.email` | `865460375@qq.com` |
| SSH 连通性 | ✅ `Hi ClementGu! You've successfully authenticated...` |

**结论：本机可以用 SSH 直接读写 GitHub，无需任何 token。**

---

## 二、五条硬规则（不可违反）

### 规则 1｜认证只走 SSH，永久禁用 HTTPS+token

- 克隆地址一律 `git@github.com:ClementGu/<repo>.git`
- **本机没有 token**，任何 `https://github.com/...` 形式的远程都会认证失败
- 如果发现现有仓库的 remote 是 HTTPS 形式，**必须先改掉再操作**，不要尝试用 token 硬过

### 规则 2｜动手前先验连通性

```bash
ssh -T -o BatchMode=yes -o ConnectTimeout=10 git@github.com
```

- 期望输出：`Hi ClementGu! You've successfully authenticated, but GitHub does not provide shell access.`
- 该命令正常返回码是 **1**（GitHub 不提供 shell），**不要当成失败**
- 返回 `Permission denied (publickey)` → 公钥没生效或被移除，停下来告诉主人，不要重试多遍

### 规则 3｜推送前必须校验 remote 是 SSH 形式

```bash
git remote get-url origin
```

- 必须是 `git@github.com:ClementGu/<repo>.git`
- 不是就改正：

```bash
git remote set-url origin git@github.com:ClementGu/<repo>.git
```

- **先改再推。** 不允许"先推一下看看"，因为失败一次不会有副作用，但会浪费时间并制造混乱判断

### 规则 4｜提交身份固定

```bash
git config --global user.name  "ClementGu"
git config --global user.email "865460375@qq.com"
```

- 只写本机全局配置，**不要在仓库里另设一套**
- 提交前可核对：`git config --get user.name` / `git config --get user.email`

### 规则 5｜多环境写入分工：Mac 唯一写入，其他环境只读

**同一仓库可能被多个环境访问，但只有一个环境负责写。**

| 环境类型 | 典型认证 | 权限 | 职责 |
|---|---|---|---|
| 主人自己的机器（账号级 SSH 密钥） | 账号级 SSH | **读写** | **唯一写入点**：所有 commit / push 都在这里做 |
| 云端 / 远程执行环境（仓库级 Deploy Key） | 仓库级 Deploy Key | **只读**（可认证、可 pull、push 被拒） | 只执行 `git pull`，**禁止 commit / push** |

判定某环境能不能写，**不要猜，实测一次**：

```bash
# 能认证 ≠ 能写。认证通过只说明密钥被接受
ssh -T git@github.com
# 能写要单独验证：试推一个空提交，或直接看 push 的错误措辞
```

**错误措辞就是判据**：`Please make sure you have the correct access rights and the repository exists.` 在「认证已通、能 pull」的前提下出现，就是 **Deploy Key 只读**，不是密钥坏了、不是网络问题。此时**不要重试、不要换地址、不要改 remote**，该环境就是没有写权限。

在只读环境产生了修改，正确做法是把改动带回可写环境提交：

```bash
# 只读环境：改动留在工作区，不提交；或用 patch 带走
git diff > /tmp/change.patch
#   若已误提交：git reset --soft origin/main   # 撤提交、保留文件改动，且不产生 push

# 可写环境：取回改动再提交推送
git apply /tmp/change.patch
git add -A && git commit -m "<说明>" && git push

# 只读环境：同步
git pull --rebase
```

**开启写权限属于主人的网页操作**（Deploy Key 条目上的 `Allow write access`），智能体不得代替执行。若主人决定不开，就按只读环境对待，不要反复试探。

---

## 三、标准操作流程

### 3.1 克隆仓库

```bash
# 前置：先验连通性（规则 2）
git clone git@github.com:ClementGu/<repo>.git
```

私有仓库必须用 SSH 地址；公开仓库虽可用 HTTPS，但**统一用 SSH**，避免以后要推时才发现没权限。

### 3.2 日常提交与推送

```bash
git add -A
git commit -m "<说明这次改了什么>"
# 推送前校验远程（规则 3）
git remote get-url origin
git push
```

### 3.3 首次推送本地新仓库

```bash
git init                      # 若尚未初始化
git branch -M main            # 统一主分支名
git add -A
git commit -m "init"
git remote add origin git@github.com:ClementGu/<repo>.git
# 远程若已存在同名仓库且非空，先 pull --rebase 再推
git push -u origin main
```

**注意**：GitHub 上没有这个仓库时，`push` 会报 `Repository not found`。这时需要主人先去网页建一个空仓库（**不要勾选 README 初始化**，否则会和本地历史冲突），然后再推。**建仓库属于主人的操作，智能体不得代替执行。**

### 3.4 拉取与同步

```bash
git pull --rebase          # 优先 rebase，保持历史线性
```

出现冲突时**停下来报告冲突文件**，不要自作主张选择丢弃哪一边。

---

## 四、动手前自检（每次操作 GitHub 前跑一遍）

```
[ ] 1. ssh -T git@github.com 返回 "Hi ClementGu!"（返回码 1 属正常）
[ ] 2. git config --get user.name  = ClementGu
[ ] 3. git config --get user.email = 865460375@qq.com
[ ] 4. git remote get-url origin 是 git@github.com: 开头（推送前）
[ ] 5. 没有使用任何 HTTPS 地址或 token
[ ] 6. 当前环境是否具备写权限（规则 5）：只读环境只 pull，不在本地 commit 后push
```

六项有任何一项不符，**先修正再继续**，不要带着问题往下跑。

---

## 五、故障对照表

| 现象 | 原因 | 处置 |
|---|---|---|
| `Permission denied (publickey)` | 本机公钥未加到 GitHub，或用了别的密钥 | 停下报告主人；确认 `~/.ssh/id_ed25519.pub` 内容已在 GitHub → Settings → SSH keys |
| `Repository not found` | 仓库不存在，或账号无权限，或 remote 指向了别人 | 核对仓库名与账号 `ClementGu`；仓库不存在时请主人先建空仓库 |
| `Support for password authentication was removed` | remote 还是 HTTPS | 按规则 3 改成 SSH 地址 |
| `Host key verification failed` | 首次连接未收录 GitHub 主机指纹 | `ssh-keyscan github.com >> ~/.ssh/known_hosts`，或临时用 `-o StrictHostKeyChecking=accept-new` |
| 推送成功但提交作者不对 | 仓库内另设了 user.name/email | 检查 `git config --local user.email`，清掉本地覆盖 |
| `non-fast-forward` / 推送被拒 | 远程有新提交 | `git pull --rebase` 后再推 |
| `Please make sure you have the correct access rights...` **但认证已通、能 pull** | Deploy Key 只读（该环境不具备写权限） | 按规则 5：不在该环境提交，改动带回可写环境推送。**不要重试、不要改 remote** |

---

## 六、禁止事项

- ✗ 使用 HTTPS + token 方式认证（**本机没有 token**）
- ✗ 复制、拷贝、粘贴**私钥**到任何地方（换机器只搬公钥）
- ✗ 把私钥内容打进日志、提交记录、文档或对话
- ✗ 未经确认就 `push --force`（会覆盖远程历史，不可逆）
- ✗ 代替主人去 GitHub 网页创建仓库、改权限、加公钥
- ✗ 在 remote 未确认是 SSH 形式时直接 `git push`
- ✗ 遇到认证失败反复重试（重试不会成功，只会浪费时间）
- ✗ **在只读环境（如云端）commit 后尝试 push**（规则 5：那里没有写权限，改动应带回可写环境）

---

## 七、换机器 / 新环境怎么做

```bash
# 1. 生成新密钥（在本机做，不要拷贝旧私钥过来）
ssh-keygen -t ed25519 -C "865460375@qq.com"

# 2. 启动 ssh-agent 并加入
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519   # macOS 可加 --apple-use-keychain

# 3. 复制【公钥】内容，加到 GitHub → Settings → SSH and GPG keys
cat ~/.ssh/id_ed25519.pub

# 4. 验证
ssh -T git@github.com        # 期望 Hi ClementGu!

# 5. 设置提交身份
git config --global user.name  "ClementGu"
git config --global user.email "865460375@qq.com"
```

**核心原则：私钥不出本机。** 换机器 = 新生成一对密钥 + 只上传公钥，不是把旧私钥复制过去。

---

## 八、给智能体的一句话执行摘要

> 每次碰 GitHub：先 `ssh -T` 验 `Hi ClementGu!` → 克隆/推送一律 `git@github.com:ClementGu/<repo>.git` → 推送前 `git remote get-url origin` 校验不是 SSH 就先 `set-url` 改掉 → 提交身份 `ClementGu` / `865460375@qq.com` → **写操作只在有写权限的环境做，只读环境（云端 Deploy Key）只 `pull`，改动带回可写环境提交** → 全程不碰 HTTPS 和 token → 认证或推送失败就报错停下，不重试。

---

## 维护说明

- 本文件是全公共路径唯一副本，**不得在其他目录另存版本**
- 机器状态变化（换机、换密钥、加 token）后，由主人在此文件更新，并把 `last_verified` 改成当天日期
- 智能体只能提修订建议，**不得自行修改**
