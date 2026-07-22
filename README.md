# Gitee PR Splitter

一个面向 [A-Uisic](https://gitee.com/a-usic/a-usic) 的 Codex skill，用于把 `YANG` 开发分支拆成可独立审查、可安全合并的 Gitee Pull Request。

该 skill 针对 `D:\Code\PR\a-usic` 工作区设计。它会先同步 `main` 与 `YANG`、盘点当前开放 PR，再按最小可审查行为拆分变更，并检查共享壳层、运行依赖和合并顺序冲突。

## 主要能力

- 先对账 `origin/main`、`origin/YANG` 与开放 PR，避免基于过期状态拆分。
- 按用户可见行为拆分，而不是按目录或文件机械切分。
- 将包依赖、入口注册、共享资源等支撑改动提取为独立 shell/fixup PR。
- 要求每个提交分支基于 `main`，且相对 `main` 只包含一个 commit。
- 使用 `git merge-tree` 等方式检查多个待提交分支的合并顺序独立性。
- 在推送、创建 PR、关闭旧 PR 前设置两道用户审批门。
- 生成中文审查材料，并显式记录运行依赖、替代关系和验证结果。

## 安装

将仓库克隆到 Codex 的 skills 目录。Windows PowerShell 示例：

```powershell
$codexHome = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $HOME ".codex" }
git clone git@github.com:ImYangJiaJun/gitee-pr-splitter.git (Join-Path $codexHome "skills\gitee-pr-splitter")
```

重新启动 Codex 或刷新 skills 后即可使用。

## 使用

在 Codex 中明确调用：

```text
使用 $gitee-pr-splitter 拆分 D:\Code\PR\a-usic 的 YANG 分支，先生成本地审查方案，不要推送。
```

也可以使用“拆 PR”“YANG 拆分”“创建 Gitee PR”或“PR 计划模式”等表述触发。

默认流程只会准备本地分支、commit 和审查方案。以下远程操作必须在本地拆分方案和 PR 文案分别获得批准后执行：

- 推送分支；
- 创建 Gitee PR；
- 关闭被替代的旧 PR。

## 工作区要求

目标工作区默认为 `D:\Code\PR\a-usic`，并需要：

- Git 与 PowerShell；
- `origin/main` 和 `origin/YANG`；
- `.pr-work/config.json` 中的 Gitee 仓库信息和私人令牌；
- 干净、可安全切换分支的工作树。

配置示例：

```json
{
  "owner": "a-usic",
  "repo": "a-usic",
  "baseBranch": "main",
  "devBranch": "YANG",
  "accessToken": "<gitee-private-token>"
}
```

不要提交 `.pr-work/config.json`，也不要把 `accessToken` 输出到日志、运行报告、commit 或 PR 正文中。

## 辅助脚本

[`scripts/gitee-pr-workflow.ps1`](scripts/gitee-pr-workflow.ps1) 封装了常用 Gitee API 操作：

```powershell
# 盘点开放 PR，并把结果写入本次运行目录
.\scripts\gitee-pr-workflow.ps1 inventory

# 获取单个 PR
.\scripts\gitee-pr-workflow.ps1 get-pr -Number 198

# 获取 PR 的 commit 列表
.\scripts\gitee-pr-workflow.ps1 pr-commits -Number 198
```

`create-pr` 和 `close-pr` 会修改远程状态，只应由 skill 在审批门通过后调用。

## 目录结构

```text
gitee-pr-splitter/
├── SKILL.md                         # skill 主流程与约束
├── agents/openai.yaml               # Codex 展示与默认提示词
├── references/a-usic-workflow.md    # A-Uisic 工作区约定
├── references/gitee-api.md          # Gitee API 摘要
└── scripts/gitee-pr-workflow.ps1    # Gitee API PowerShell helper
```

## 适用范围

当前版本包含 A-Uisic 专用路径、分支和审查规则，不是通用 Gitee PR 拆分器。若要用于其他仓库，应先把工作区、分支、远程仓库和验证命令参数化，并重新审查安全约束。
