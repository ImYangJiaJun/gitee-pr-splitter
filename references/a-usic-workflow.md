# A-Uisic PR Split Workspace

- Workspace: `D:\Code\PR\a-usic`
- Root base branch: `main`
- Development branch: `YANG`
- Remote: `origin`
- Gitee owner/repo: `a-usic/a-usic`
- Local config: `.pr-work/config.json`
- Local ledger: `.pr-work/prs.jsonl`
- Run reports: `.pr-work/runs/<YYYYMMDD>-<HHMMSS>/`

`config.json` contains the Gitee private token in `accessToken`. Do not print it, commit it, or copy it into reports.

## Expected Config

```json
{
  "owner": "a-usic",
  "repo": "a-usic",
  "baseBranch": "main",
  "devBranch": "YANG",
  "accessToken": "<gitee-private-token>"
}
```

## Default Split Strategy

- Refresh `origin/main`, `origin/YANG`, and open PR inventory first.
- Isolate shell or prerequisite changes before feature slicing.
- Then split by the smallest reviewable behavior.
- If a behavior still depends on another unmerged branch, keep that dependency explicit as a stack.

## Frontend App-Shell Split Cues

When a YANG change touches profile, settings, home, room shell, or generic UI support, test these axes separately before keeping anything together:

- profile data loading and async hydration
- settings cache controls
- toast, copy feedback, or generic notification support
- icon or image assets and related type declarations
- auth retry, token refresh, or session-resilience plumbing

If a candidate PR mixes two or more of those axes, split again unless the user-facing behavior is inseparable.

## Mixed PR Smells

Treat these as warnings that the split is still too coarse:

- the PR title or body reads like "A, B, and C"
- the same PR changes both behavior files and support files
- the same PR changes package manifests, image assets, or import-meta declarations together with a feature
- the same PR touches `request.ts`, user/profile stores, settings UI, and toast support together
- `origin/main` already imports or references files that only exist on YANG or another open PR

When a smell appears, either:

- extract a tiny shell or fixup PR first, or
- split the mixed behavior into smaller PRs and mark superseded open PRs explicitly

## Hotspot File Cues

Common shell PR candidates include:

- `src-backend/app.module.ts`
- `package.json` and lockfiles
- shared event or registry files
- global entrypoints
- shared icon assets or import-meta type declarations required by multiple feature PRs

These files should not silently hitchhike inside a behavior PR if more than one candidate slice needs them.

## Review Package Requirements

Each planned PR should include:

- branch name
- target base branch
- shell, fixup, independent, or stacked classification
- changed files
- one-sentence behavior summary
- why it is the right size and why it was not split further
- local commit SHA and commit message
- planned PR title
- concise Chinese PR body
- runtime dependencies
- superseded PR mapping
- checks run and checks deferred

## Validation Commands

```bash
npm run build
npm run test:run
cd src-backend && npm run build
cd src-backend && npm test
```

Run the narrowest useful checks for each slice. If a check is too expensive or blocked, say so in the review package.
