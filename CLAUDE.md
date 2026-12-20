# CLAUDE.md

## Git branches

Always pull before making changes: run `git fetch origin` and start from the latest `origin/main` before the first edit.

- On a branch whose PR is open, bring it up to date with `origin/main` first
- On `main`, or on a branch whose PR is already merged, create a new branch from `origin/main` instead

Always name the branch after the feature or fix it contains, never a random or generated name.

- Format: `<type>/<feature-name>` in lowercase kebab-case
- Types: `feat`, `fix`, `chore`, `docs`, `refactor`
- Examples: `feat/e2e-job`, `fix/node-version-input`, `docs/claude-md`
- If the session assigns a generic branch (for example `claude/<random-words>`), create a feature-named branch instead and push there

## Pull requests

- Never push to `main`. Every change goes in through a pull request.
- Open the PR and stop there: never merge it, not even when CI is green. Irma reviews and clicks merge.
- Deploys run on merge to `main`. Re-run a deploy only when Irma asks.

## The context graph and the notes

Irma's notes on every irmahs.dev app are in her Obsidian notes, the repo irmahs/my-obsidian-notes (checked out at `~/Dev/my-obsidian-notes`), under `Self Hosted/`.

- Before starting work, read `Self Hosted/Context Graph.md` from that repo's `origin/main`: how irmahs.dev and every subdomain fit together (the proxy, the account service, which app talks to which, where each keeps its data). Without a checkout, read it with `gh api repos/irmahs/my-obsidian-notes/contents/Self%20Hosted/Context%20Graph.md -H "Accept: application/vnd.github.raw"`.
- When a change alters what the app is or does, update the notes too:
  - `Apps.md`, the app's section;
  - `Technologies.md`, if it adds, removes or changes a technology;
  - `Context Graph.md`, if it changes a subdomain, a redirect, a link between apps, who asks whom (sign-in, admin checks, internal calls), or where data lives. Update both the graph and the table.
- The notes go in through their own pull request, like any other change: a branch from the notes repo's `origin/main`, never their `main`. The local checkout is often left on an old branch, so work in a `git worktree` of `origin/main` rather than touching it. Link the app's PR in the notes PR.

## Checks before pushing

```sh
actionlint   # https://github.com/rhysd/actionlint; the checks job runs it on every pull request
shellcheck hooks/*.sh
```

## What this is

The CI workflows every irmahs-labs repo calls: `.github/workflows/app-ci.yml` (Lint and format, Type-check, Tests, Build, Docker build) and `.github/workflows/codeql.yml` (code scanning). `README.md` lists their inputs and shows how a repo calls them.

- Every repo calls it at `@main`, so a merge here changes every repo's next CI run at once. Before merging a change, point one repo's `uses:` at the branch in a draft pull request there and see it pass.
- Adding an input with a default is safe. Renaming or removing an input, or renaming a job, breaks or renames the checks in every repo that uses it: update their `ci.yml` in the same round.
- `hooks/` holds the Claude Code hooks the apps run, downloaded from `main` at the start of each session: a merge here runs on Irma's Mac and in every cloud session from then on. Try a change first with `IRMAHS_HOOKS_REF` (see `README.md`), and never rename or remove a hook an app's `.claude/settings.json` names.
