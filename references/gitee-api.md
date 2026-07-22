# Gitee API 摘要

Base URL: `https://gitee.com/api/v5`

所有请求均需传 `access_token`（Query 参数或 Header），从 `.pr-work/config.json` 的 `accessToken` 字段读取，不得打印或写入运行报告。

## 列出 PR

`GET /repos/{owner}/{repo}/pulls`

用于盘点仓库内所有 PR，支持按状态、分支过滤。

| 参数 | 类型 | 必填 | 默认值 | 说明 |
|------|------|------|--------|------|
| `state` | string | 否 | `open` | `open` / `closed` / `merged` / `all` |
| `base` | string | 否 | - | 目标分支；独立或 shell PR 通常填 `main`，stack PR 填父分支 |
| `head` | string | 否 | - | 源分支，格式 `branch` 或 `username:branch` |
| `sort` | string | 否 | `created` | `created` / `updated` / `popularity` / `long-running` |
| `direction` | string | 否 | `desc` | `asc` / `desc` |
| `page` | int | 否 | `1` | 页码 |
| `per_page` | int | 否 | `20` | 每页数量，最大 100 |

返回 `PullRequest[]`，关键字段：

| 字段 | 类型 | 说明 |
|------|------|------|
| `number` | int | PR 序号（仓库内唯一，用于后续 API 调用） |
| `state` | string | `open` / `closed` / `merged` |
| `title` | string | PR 标题 |
| `body` | string | PR 描述正文 |
| `head.ref` | string | 源分支名 |
| `head.sha` | string | 源分支最新 commit SHA |
| `base.ref` | string | 目标分支名 |
| `merged_at` | string | 合并时间，`null` 表示未合并 |
| `html_url` | string | PR 页面地址 |
| `commits_url` | string | 该 PR 的提交列表 API 地址 |
| `commits` | int | 提交数 |
| `changed_files` | int | 变更文件数 |
| `additions` | int | 新增行数 |
| `deletions` | int | 删除行数 |
| `user.login` | string | PR 创建者登录名 |

## 获取单个 PR 详情

`GET /repos/{owner}/{repo}/pulls/{number}`

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `number` | int | 是（路径） | PR 序号 |

返回单个 `PullRequest` 对象，字段同上。

## 获取 PR 的提交列表

`GET /repos/{owner}/{repo}/pulls/{number}/commits`

用于了解某个 PR 包含的所有变更提交，辅助对账和拆分分析。

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `number` | int | 是（路径） | PR 序号 |

注意：此端点不支持分页，最多返回 250 条 commit。

返回 `PullRequestCommits[]`，关键字段：

| 字段 | 类型 | 说明 |
|------|------|------|
| `sha` | string | Commit SHA |
| `commit.message` | string | Commit 消息 |
| `commit.author.name` | string | Git 作者名 |
| `commit.author.date` | string | 提交时间（ISO 8601） |
| `author.login` | string | Gitee 用户登录名 |
| `html_url` | string | Commit 页面地址 |
| `parents` | array | 父 commit 列表（用于判断 merge commit） |

## 创建 PR

`POST /repos/{owner}/{repo}/pulls`

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `title` | string | 是 | PR 标题 |
| `head` | string | 是 | 源分支名 |
| `base` | string | 是 | 目标分支名；独立或 shell PR 通常填 `main`，stack PR 填父分支 |
| `body` | string | 否 | PR 描述正文 |
| `labels` | string | 否 | 标签，逗号分隔 |
| `assignees` | string | 否 | 审查人，逗号分隔 |
| `testers` | string | 否 | 测试人，逗号分隔 |
| `prune_source_branch` | bool | 否 | 合并后自动删除源分支 |

PR 正文应使用简洁中文，只写这个 PR 改了什么、做了什么，并写清功能正常运行依赖哪个 PR（如果有依赖关系）；没有依赖时直接写 `无依赖`。如果这是 stacked PR，`base` 应填写父分支而不是 `main`。不要默认加入长背景、未包含内容、审核重点、完整验证矩阵或风险回滚段落；除非用户明确要求。

Only create PRs after both approvals pass: first approval for the local review branches, then a separate approval for the planned PR titles and descriptions.

## 关闭 PR

`PATCH /repos/{owner}/{repo}/pulls/{number}`

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `number` | int | 是（路径） | PR 序号 |
| `state` | string | 是 | 传 `"closed"` 关闭 PR |

关闭前必须等待用户确认。关闭后追加记录到 `.pr-work/prs.jsonl`。

## 常用 cURL 示例

```bash
# 列出仓库内所有 open PR
curl "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls?state=open&per_page=100&access_token=TOKEN"

# 仅列出目标 main 分支的 open PR
curl "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls?state=open&base=main&per_page=100&access_token=TOKEN"

# 获取单个 PR 详情
curl "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls/42?access_token=TOKEN"

# 获取 PR 的提交列表
curl "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls/42/commits?access_token=TOKEN"

# 创建 shell / 独立 PR（目标 main）
curl -X POST "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls" \
  -d "access_token=TOKEN&title=feat: xxx&head=feat/xxx&base=main&body=..."

# 创建 stacked PR（目标父分支）
curl -X POST "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls" \
  -d "access_token=TOKEN&title=feat: xxx&head=feat/xxx-child&base=feat/xxx-parent&body=..."

# 关闭 PR
curl -X PATCH "https://gitee.com/api/v5/repos/{owner}/{repo}/pulls/42" \
  -d "access_token=TOKEN&state=closed"
```
