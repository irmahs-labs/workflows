# workflows

What every irmahs-labs repo shares on GitHub. New repos start from [irmahs-labs/template](https://github.com/irmahs-labs/template), which already calls these.

## App CI

`.github/workflows/app-ci.yml` holds the checks every app runs on a pull request, one job per check: **Lint and format**, **Type-check**, **Tests**, **Build** and **Docker build**. A repo's own `ci.yml` calls it, passes only what differs from the defaults, and adds its own jobs next to it:

```yaml
jobs:
  app:
    uses: irmahs-labs/workflows/.github/workflows/app-ci.yml@main
    with:
      node-version: "22"

  e2e:                       # anything only this app needs
    ...

  checks:                    # required by the branch rules
    name: checks
    if: always()
    needs: [app, e2e]
    runs-on: ubuntu-24.04
    steps:
      - if: contains(needs.*.result, 'failure') || contains(needs.*.result, 'cancelled') || contains(needs.*.result, 'skipped')
        run: exit 1
```

| Input | Default | |
|---|---|---|
| `node-version` | `24` | |
| `lint` | `npm run check` | Ultracite |
| `typecheck` | `npm run typecheck` | |
| `test` | `npm test` | |
| `build` | `npm run build` | |
| `smoke` | `""` | smoke test of the built app, run in the Build job after the build |
| `browser-files` | `""` | folder of built files sent to browsers (`dist`, `.next/static`), checked after the build for Google Fonts and secrets |
| `compose-check` | `docker compose config --quiet` | runs before the Docker build |
| `docker-image` | `app` | tag for `docker build` |

Set a command to `""` to skip its job. To start the built app and check it answers, pass the commands as `smoke` rather than skipping `build` for a job of your own, so the check is still called **Build** like everywhere else:

```yaml
    with:
      smoke: |
        node .next/standalone/server.js &
        for _ in $(seq 30); do curl -s localhost:3000 >/dev/null && break; sleep 0.5; done
        test "$(curl -s -o /dev/null -w '%{http_code}' localhost:3000/)" = 200
```

`browser-files` is the compliance checks' safety net (irmahs-labs/template's CLAUDE.md): the Build job fails if a built file loads a font from `fonts.googleapis.com` or `fonts.gstatic.com`, or holds a private key, a database address with a password, or an API key or token (OpenRouter, Anthropic, OpenAI, GitHub, AWS, Google, Slack). Point it at the files the browser downloads only, not the server's bundle, which may hold its own settings:

```yaml
    with:
      browser-files: dist
```

Every repo uses `@main`, so a change here reaches all of them on their next run. Check it on one repo's pull request (point its `uses:` at your branch) before merging it here.

## CodeQL

`.github/workflows/codeql.yml` runs [CodeQL](https://codeql.github.com/) code scanning: GitHub's security analysis of the repo's TypeScript and its GitHub Actions workflows. Findings show in the repo's **Security** tab and on pull requests. A repo calls it from its own `.github/workflows/codeql.yml`, on each pull request, each push to `main` and once a week:

```yaml
name: CodeQL

on:
  pull_request:
  push:
    branches: [main]
  schedule:
    - cron: "17 4 * * 1"

jobs:
  codeql:
    uses: irmahs-labs/workflows/.github/workflows/codeql.yml@main
    permissions:
      actions: read
      contents: read
      security-events: write
```

| Input | Default | |
|---|---|---|
| `languages` | `["actions", "javascript-typescript"]` | JSON list; `["actions"]` for a repo with no TypeScript |

Code scanning is free on public repos only: a private repo on the free plan leaves this file out.

## Claude Code hooks

`hooks/` holds the Claude Code hooks the apps share, so no app keeps its own copy:

| Hook | Runs | What it does |
|---|---|---|
| `session-start.sh` | when a session starts | downloads the other shared hooks; in cloud sessions, also runs `npm ci --ignore-scripts` |
| `ultracite.sh` | after Claude writes or edits a file | Ultracite on that file, then the typecheck; what it can't fix goes back to Claude |

An app has no scripts of its own, only this `.claude/settings.json`:

```json
{
  "hooks": {
    "SessionStart": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "d=\"$HOME/.cache/irmahs-labs-hooks\"; mkdir -p \"$d\"; t=$(mktemp \"$d/.start.XXXXXX\"); curl -fsSL --max-time 15 \"https://raw.githubusercontent.com/irmahs-labs/workflows/${IRMAHS_HOOKS_REF:-main}/hooks/session-start.sh\" -o \"$t\" && mv -f \"$t\" \"$d/session-start.sh\" || rm -f \"$t\"; bash \"$d/session-start.sh\""
          }
        ]
      }
    ],
    "PostToolUse": [
      {
        "matcher": "Write|Edit",
        "hooks": [
          {
            "type": "command",
            "command": "h=\"$HOME/.cache/irmahs-labs-hooks/ultracite.sh\"; [ -f \"$h\" ] || { echo \"The shared Ultracite hook was never downloaded (irmahs-labs/workflows, hooks/), so this edit was not checked. Run npm run check and npm run typecheck yourself.\" >&2; exit 2; }; bash \"$h\"",
            "timeout": 120,
            "statusMessage": "Ultracite: oxlint, anti-slop, oxfmt, typecheck"
          }
        ]
      }
    ]
  }
}
```

Each session downloads them from `main` into `~/.cache/irmahs-labs-hooks`, so a change here reaches every app at its next session. If the download fails, the last copy is used; if there never was one, Claude is told its edit was not checked.

To try a change before merging it, start Claude Code in an app with `IRMAHS_HOOKS_REF=<your branch>` set. The cache is shared by every app on the machine, so start a session without it afterwards to go back to `main`.

An app that needs something else (`tournament-leaderboard`, with its Java backend) keeps its own hooks.

## Dependabot

Each repo has a `.github/dependabot.yml` (the template's is the model): npm packages and GitHub Actions, checked once a month. Minor and patch updates come grouped in one pull request per ecosystem; a major version comes on its own, since it can break things. Docker images are left out on purpose: their tags are major versions (`node:24-alpine`, `postgres:17-alpine`), which pick up fixes on every rebuild, and a major image upgrade (above all Postgres) is a deliberate change. For the same reason `@types/node` never moves a major on its own: it follows the Node version in the Dockerfile and `node-version`.
