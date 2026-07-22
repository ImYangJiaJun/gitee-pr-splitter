---
name: gitee-pr-splitter
description: Split the A-Uisic YANG branch into reviewable Gitee PR branches from D:\Code\PR\a-usic. Use when the user asks for "拆 PR", "YANG 拆分", "创建 Gitee PR", "PR 计划模式", or "gitee-pr-splitter". Always reconcile current open PRs and current main first, isolate shared shell changes, then split by the smallest reviewable behavior instead of by directory.
---

# Gitee PR Splitter

Use this skill only for the dedicated split workspace at `D:\Code\PR\a-usic`.

## Operating Contract

- Read `D:\Code\PR\a-usic\.pr-work\config.json` before doing anything.
- Start every run by updating both local source branches: fast-forward local `main` from `origin/main` and local `YANG` from `origin/YANG` before reading PR inventory, analyzing diffs, or creating review branches.
- If the worktree is dirty, or either local source branch cannot fast-forward cleanly, stop and report the blocker instead of continuing from stale branch state.
- Treat `origin/main` as the root base of every split plan.
- Treat `origin/YANG` as the development branch to split.
- The default execution mode is plan mode.
- Plan mode may create local branches and local commits, but must stop before push or remote PR mutation until the user approves.
- There are two approval gates:
  - Local split approval for the locally created review branches and commits.
  - PR description approval before any push, PR creation, or PR closing.
- Before both approval gates pass, do not push branches, create Gitee PRs, close existing PRs, or mutate remote PR state.
- Never commit `.opencode/`, `.pr-work/`, token-bearing config, run reports, or this Codex skill.
- Never run `git add .` or any staging command that could include `.opencode/` or `.pr-work/`; stage explicit files only.
- Never create submission branches with `codex/` or `opencode/` prefixes.
- Name submission branches only as `feat/<slug>` for new features or `fix/<slug>` for bug fixes.
- Every planned Gitee PR must target `main`. Do not plan or create a Gitee PR whose target/base branch is another feature or fix branch.
- Every branch that will be submitted as a Gitee PR must end as exactly one commit on top of `main`, so that merging it into `main` contributes a single commit. If a prepared PR branch has multiple commits relative to `main`, squash/rebuild it locally before push or PR creation.
- Read the Gitee private token from `.pr-work/config.json` field `accessToken`; never print it or copy it into reports, commits, or PR bodies.
- Append to `.pr-work/prs.jsonl`; do not rewrite old records unless the user explicitly asks.
- `.opencode/skills/gitee-pr-splitter/` is the source of truth; if the Codex copy is updated, keep it aligned with the project-local skill.

## Split Quality Rules

- Do not force false independence. If a change needs another unmerged PR to run normally, keep that dependency explicit in title/body/review notes and merge order, but still target `main`.
- Do not hide mixed behavior behind a broad title or body. If an open PR currently mixes multiple behaviors, plan superseding smaller branches instead of only rewriting the PR description.
- Split by behavior, not by directory. A good split is something a reviewer can explain in one sentence with one main verb.
- A PR is too coarse if it mixes two or more user-visible behaviors that can be reviewed and reverted separately.
- A PR is also too coarse if it mixes behavior work with support plumbing such as package changes, image assets, import-meta type declarations, registry wiring, or other prerequisite files.
- Support plumbing that multiple candidate PRs need should move into a tiny shell or fixup PR first.
- If `origin/main` already references symbols or files that do not exist on `origin/main` but do exist in YANG or another open PR, treat that as a broken-base signal and isolate the missing support into a tiny prerequisite PR instead of burying it inside a larger feature PR.
- Do not create Gitee PRs for documentation-only changes, including branches such as `fix/websocket-docs-cleanup`, unless the user explicitly asks to submit docs. Mark pure-documentation slices as skipped in the review package instead of preparing PR copy for them.

## Mandatory Decomposition Pass

Before creating any local review branch, do a dedicated decomposition pass for each candidate slice.

1. List the concrete behaviors in plain language.
2. Mark each item as one of:
   - `behavior`: a user-visible capability or bug fix
   - `support`: shared prerequisite, shell wiring, assets, package manifests, image module declarations, registry entries, auth/session plumbing
3. If the same candidate contains more than one `behavior`, split again unless the behaviors are inseparable in review and rollback.
4. If a candidate contains both `behavior` and `support`, extract the support first unless it is tiny and only meaningful inside that single behavior.
5. If the branch still feels broad, run one more pass and ask: "Can this become two smaller PRs without duplicating code or hiding runtime dependency?"

### Frontend App-Shell Defaults

For frontend app-shell or profile/settings work, default to testing these split axes separately:

- profile data loading and async hydration
- settings cache controls or persistence management
- toast, copy feedback, or generic user-notification capability
- icon/image assets and related type declarations
- auth retry, token refresh, or session-resilience plumbing

Do not merge these axes into one PR unless there is a strong reason they truly form one inseparable behavior.

## Hotspot and Dependency Rules

- Default strategy is "shell PRs first, then main-targeted dependent features".
- Hotspot shell PRs should absorb changes to shared conflict-prone files such as:
  - app entry and module registries like `src-backend/app.module.ts`
  - package manifests and lockfiles
  - shared event, enum, registry, config, or global entry files
  - shared image/type-support files needed by multiple feature PRs
- All planned PRs target `main`, including runtime-dependent PRs.
- Do not use parent feature/fix branches as planned PR target bases. If a prepared dependent branch cannot be represented as one commit on `main`, rebuild, squash, defer, or intentionally collapse it before PR creation.
- When a change has runtime dependencies on one or more planned branches, record every dependency explicitly in the review package while keeping the target base as `main`.

## Merge Order Independence Rules

- Do not accept a split only because every branch merges cleanly into the current `origin/main` by itself. The local branch set prepared for PR submission must be merge-order independent: if the corresponding PRs are submitted or merged in any order, later PRs must not hit Git conflicts caused by earlier PRs.
- Before creating local review branches, inspect overlapping changed files, shared integration files, and hotspot files across candidate slices. If two planned PRs touch the same line range or the same conflict-prone wiring surface, extract a shell/fixup PR, split more finely, collapse inseparable work, or rebuild the slices until order-dependent conflicts are removed.
- Runtime dependencies may still be documented when one PR needs another to run normally, but runtime dependency must not be used as an excuse for Git merge-order conflict. If a dependency also creates a merge-order conflict, fix the split before local split approval.
- If a planned slice conflicts with an already open PR and the user wants the open PR folded into the current run, treat the open PR as superseded: fold its intended changes into the replacement branch, record the replacement mapping in the review package, and close the remote PR during the PR-mutation stage instead of leaving both branches open.
- After all local review branches are created, run a second order-independence check across the prepared branch set. At minimum, verify each branch against current `main` and verify pairwise branch combinations with `git merge-tree` or an equivalent deterministic merge simulation. If any pair conflicts, report the exact branch pair and hotspot file, then revise the split instead of asking for approval.

## User-Facing Chinese Language Rules

- Use Chinese for every user-facing communication during this workflow, including progress updates, questions, blocker reports, approval requests, review packages, PR creation previews, run summaries, final summaries, and `流程外问题复盘`.
- All generated documents or previews that are handed to the user for review must write explanatory prose in Chinese, including split plans, PR creation previews, run summaries, replacement mappings, dependency notes, skipped-slice explanations, checks run, checks deferred, and approval prompts.
- Keep technical identifiers literal when clarity depends on exact spelling, including branch names, file paths, commands, SHAs, PR numbers, placeholders, API fields, code symbols, and copied command output.
- If a template, script, or prior artifact emits English headings, labels, or explanatory sentences into a user-facing message or review-facing document, translate them to Chinese before presenting them for approval or discussion.
- Internal commands, scripts, API field names, and copied raw command output may stay in their original language, but the surrounding explanation must be Chinese.

## Windows PowerShell and Helper Fallback Rules

- In this Windows/PowerShell workspace, read and write every user-facing Markdown artifact and skill document with explicit UTF-8 encoding, for example `Get-Content -Encoding UTF8` and `Set-Content -Encoding UTF8`. Before presenting generated Chinese prose, do a UTF-8 readback check so PowerShell's default encoding cannot turn the document into mojibake.
- Prefer `scripts/gitee-pr-workflow.ps1` for deterministic Gitee API actions when it exists. Use `inventory`, `get`, `commits`, `create`, and `close` commands instead of retyping ad-hoc API calls; keep its JSON output in UTF-8 and never print `.pr-work/config.json` tokens.
- If `scripts/gitee-pr-workflow.ps1`, `references/a-usic-workflow.md`, or `references/gitee-api.md` is absent, record the missing helper as a `流程外问题复盘` item, then continue with deterministic direct commands or direct Gitee API calls based on the operating contract. Do not block the split only because a helper file is missing.
- If direct PowerShell Gitee API calls are necessary, run `Add-Type -AssemblyName System.Net.Http` before constructing `[System.Net.Http.HttpClient]`, then read response bytes and decode with `[System.Text.Encoding]::UTF8.GetString(...)` before `ConvertFrom-Json`.
- In PowerShell scripts or one-liners, avoid piping directly after a closing `foreach` / `for` script block when collecting objects, because it can raise `An empty pipe element is not allowed.` Assign results to a variable first, then pipe the variable to `Format-Table`, `ConvertTo-Json`, or `Set-Content`.
- After any temporary verification branch or no-commit merge check, leave the repository in a clean switchable state before continuing: run `git merge --abort` when a merge is active, use `git merge --quit` only when there are no index/worktree changes to preserve, confirm `git status --short` is clean, and delete temporary branches such as `tmp/verify-*`.

## Self-Evolution Gate

- At the end of every run, include a short `流程外问题复盘` in the final Chinese summary. Cover tooling, shell, environment, encoding, API, helper-script, or workflow-rule gaps that forced an ad-hoc workaround outside this documented flow, such as `bash` command failures in a PowerShell workspace.
- For each issue, state the symptom, likely cause, temporary workaround used, and the proposed permanent skill rule or helper change. If no such issue occurred, say `本次没有发现需要沉淀到 skill 的流程外问题。`
- Ask the user whether to permanently fix the listed issues. Do not edit any skill, helper, or durable workflow rule until the user explicitly agrees.
- When the user agrees, update `.opencode/skills/gitee-pr-splitter/` first because it is the source of truth, then synchronize the Codex copy at `C:\Users\Administrator\.codex\skills\gitee-pr-splitter\`. Keep the change narrow, run a quick search or diff check to verify both copies contain the new rule, and report the exact files changed.
- Do not treat ordinary split results as self-evolution items. Branch dependencies, skipped slices, merge-order checks, and superseded PR mappings belong in the normal review package unless they exposed a missing workflow rule or recurring operational hazard.

## PR Title and Runtime Dependency Notes

- If a planned PR depends on another not-yet-merged planned PR, expose that dependency in the dependent PR title with the prerequisite PR number, for example `feat: 新增管理端 GP 预览绑定流程（依赖 #123）`.
- During review preview, use stable placeholders for unknown PR numbers, for example `#SCORE_SOURCE` or `#FRONTEND_DEPS`, and replace them with the actual Gitee PR numbers immediately after the prerequisite PRs are created.
- Do not use old, closed, or superseded PR numbers as dependency numbers.
- In PR bodies, include `运行依赖` only for dependencies on not-yet-merged PRs. If the dependency is already in `main`, do not mention it.
- If there is no runtime PR dependency, omit the entire `运行依赖` line.
- When `运行依赖` is present, write both the prerequisite PR number and branch, for example `运行依赖：#123（feat/backend-score-source-shell）。`
- For multiple runtime dependencies, list each PR number with its branch, for example `运行依赖：#123（fix/frontend-package-runtime-deps）、#124（feat/backend-score-source-shell）。`

## Freshness Rules

- Always synchronize the local base branch and development branch before analyzing or updating a split plan:
  1. `git fetch origin --prune`
  2. `git switch main`
  3. `git pull --ff-only origin main`
  4. `git switch YANG`
  5. `git pull --ff-only origin YANG`
  6. `git fetch origin --prune`
- Never hide local changes with an unapproved stash or reset just to complete the sync step.
- If `main` or `YANG` cannot fast-forward, stop and explain the exact branch and command that failed.
- After the sync completes and before any inventory or split analysis, delete every other local branch except `main` and `YANG`, but only if the worktree is clean and the branch is not currently checked out. Do not delete a branch that still contains unmerged work the user has asked to keep.
- Always refresh open PR inventory from Gitee; do not trust only local branches or old run reports.
- Treat remote PR API state as authoritative and local `.pr-work/prs.jsonl` as matching hints.
- If `main` or an open PR moved since the previous run, discard the old split assumptions and recompute.

## Self-Review Gate

Before finalizing the split plan, challenge every planned PR with this checklist:

- Does it contain exactly one main behavior?
- If not, why can it not be split further?
- Does it carry unrelated support files that should be isolated first?
- Is there any package, asset, or entrypoint churn hiding inside it?
- Can it be merged and reverted without dragging an unrelated behavior with it?
- If this PR is merged before or after any other prepared PR, will the remaining PRs still merge without Git conflicts?
- If it depends on another PR, is that dependency explicit in the review base, PR title, and runtime notes when applicable?

If any answer is uncomfortable, split again before creating branches.

## Quick Workflow

1. Update source branches and clean local branches:
   - `git status --short --branch`
   - `git remote -v`
   - confirm `origin/main` and `origin/YANG` exist
   - `git fetch origin --prune`
   - if the worktree is dirty, stop and resolve that with the user before switching branches
   - `git switch main`
   - `git pull --ff-only origin main`
   - `git switch YANG`
   - `git pull --ff-only origin YANG`
   - `git fetch origin --prune`
   - record local `main`, local `YANG`, `origin/main`, and `origin/YANG` SHAs
   - delete every other local branch except `main` and `YANG` only after confirming the worktree is clean and the branch to delete is not checked out
2. Inventory PRs:
   - read `.pr-work/prs.jsonl` if present
   - call the Gitee list PR API for all open PRs in the repo
   - use `scripts/gitee-pr-workflow.ps1 inventory` when the helper exists
   - record open PR number, base, head, head SHA, title, body, and updated time
3. Analyze YANG:
   - compare `origin/main..origin/YANG`
   - subtract content already merged into `origin/main` or still covered by valid open PRs
   - identify hotspot files and broken-base support files first
   - map overlapping files and line ranges across candidate slices before branch creation
   - list candidate behaviors in plain language
4. Run the mandatory decomposition pass:
   - split mixed behavior candidates again
   - extract support-only shell PRs
   - map any mixed open PR to its superseding smaller branches
5. Create local review branches:
   - create every submitted PR branch from `origin/main`
   - do not create planned PR branches on top of parent feature/fix branches; if temporary helper branches are useful locally, rebuild the submitted branch back onto `main` before review
   - apply changes in this order:
     - whole-file changes: `git checkout origin/YANG -- <file>`
     - hunk-level splits: inspect `git diff origin/main..origin/YANG -- <file>`, then apply selected hunks manually or with `git apply`
     - avoid `git cherry-pick` because YANG commits may mix multiple behaviors
   - commit locally when each split is coherent
   - before any push or PR creation, verify each PR branch has exactly one commit relative to `main`; squash or rebuild branches with multiple commits
   - after all local review branches are created, re-check merge-order independence for the full branch set; use `git merge-tree` or equivalent simulation to confirm that pairwise branch merge order cannot create conflicts
   - if the post-creation order-independence check finds a conflict, revise or rebuild the affected branches before producing the review package
6. Produce the review package:
   - local branch name
   - target review base branch, which must be `main`
   - shell, fixup, independent, or stacked classification
   - changed files
   - one-sentence behavior summary
   - split rationale, including why it was not split further
   - skipped pure-documentation slices, if any, with the reason they are not being submitted
   - commit message
   - planned Gitee PR title, including dependency-number placeholders for dependent PRs
   - planned concise Chinese PR body, omitting empty `运行依赖` lines
   - runtime PR dependency status, including prerequisite branch plus PR number or placeholder when applicable
   - order-independence check result, including checked branch pairs and any conflict-free assumptions
   - superseded PRs and exact replacement mapping
   - checks run and checks deferred
   - write the plan to `.pr-work/runs/<YYYYMMDD>-<HHMMSS>/03-split-plan.md`
7. After local split approval, produce the PR creation preview and wait for PR description approval.
8. After PR description approval only:
   - push approved branches
   - create prerequisite PRs first, record their returned Gitee numbers, then create dependent PRs with title/body dependency placeholders replaced by actual numbers
   - close approved superseded PRs
   - use `scripts/gitee-pr-workflow.ps1 create` and `scripts/gitee-pr-workflow.ps1 close` when the helper exists; otherwise use direct Gitee API calls with explicit UTF-8 byte decoding
   - append created or closed records to `.pr-work/prs.jsonl`
9. Finish with the Self-Evolution Gate:
   - summarize any out-of-flow operational problems and workaround decisions
   - ask whether the user wants them permanently fixed in the skill
   - only after explicit approval, update the project-local skill and synchronize the Codex copy

## References

- Use `references/a-usic-workflow.md` for workspace conventions, split cues, and validation commands.
- Use `references/gitee-api.md` for API endpoints and request fields.
- Use `scripts/gitee-pr-workflow.ps1` for deterministic Gitee API operations after checking the arguments.
