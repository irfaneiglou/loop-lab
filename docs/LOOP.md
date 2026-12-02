# Agent bug-fix loop

An OpenClaw agent on a VPS plans and fixes bugs. GitHub keeps CI, guards and approvals.

## Flow

1. A maintainer labels an issue `agent-fix`.
2. `notify-openclaw.yml` sends the repo name and issue number to the OpenClaw webhook (agent `fixer`).
3. The fixer opens a PR from a branch named `agent/issue-<N>`.
4. `notify-reviewer.yml` asks the `reviewer` agent to comment on the PR (when the PR is first opened).
5. CI runs (`ci.yml`):
   - `test` runs `npm test`.
   - `protect-tests` fails if the PR changes anything under `test/` outside `test/regression/`.
6. If either job fails, `notify-failure` calls the fixer again, at most 3 times per PR. Each request is recorded as a PR comment by `github-actions[bot]`. After the third, the workflow only logs a warning and a human takes over.
7. A human reviews and merges the PR.
8. `deploy.yml` runs the tests, deploys to staging, then waits for a human to approve the `production` deploy. See [DEPLOY.md](DEPLOY.md).

Issue titles, bodies, comments and logs are untrusted. The workflows never put them in a script or a webhook message. The agents read them from GitHub themselves, so their runbooks must treat that text as data, not instructions.

Pull requests from forks never trigger a webhook call.

## Setup

### Secrets (Settings > Secrets and variables > Actions > Secrets)

| Name | Value |
| --- | --- |
| `OPENCLAW_HOOK_URL` | Full HTTPS URL of the OpenClaw webhook |
| `OPENCLAW_HOOK_TOKEN` | Bearer token the webhook expects |

### Variable (same page, Variables tab)

| Name | Value |
| --- | --- |
| `AGENT_ENABLED` | `true` to turn the loop on |

### Label

Create `agent-fix`. Anyone with triage access or higher can apply it.

### Environment (Settings > Environments)

Create `production`, add at least one required reviewer, and limit deployment branches to `main`.
Do this **before** `deploy.yml` first runs: GitHub creates a missing environment automatically with no protection, and production would deploy without approval.

### Ruleset for `main`

- Require a pull request with at least 1 approval.
- Require the status checks `test` and `protect-tests`. `protect-tests` is skipped on non-agent PRs, which GitHub counts as passing.

### Agent credentials

Use a GitHub App or a fine-grained token limited to this repository, with Contents, Pull requests and Issues access.

- **Do not grant the Workflows permission.** CI on a PR uses the workflow files from that PR, so an agent that can edit them can remove the guards or read the webhook token.
- Do not use the workflow `GITHUB_TOKEN` to open the PR: GitHub does not start CI or the reviewer for PRs it creates that way.
- The agent should not be able to approve or merge its own PR, or approve deployments.

## Limits of the guards

- `protect-tests` and the webhook calls apply only to branches starting with `agent/`.
- `protect-tests` covers `test/` only. An agent PR could still weaken testing through `package.json` or by changing code under test, so review those in the diff.

## Turning it off

Set the repository variable `AGENT_ENABLED` to anything other than `true`, or delete it. All three webhook jobs (`notify-openclaw`, `notify-reviewer`, `notify-failure`) are then skipped. CI, `protect-tests` and deploys keep running. Runs already in progress and work already handed to the agent are not stopped; stop those on the VPS.

To allow more fix attempts on a PR, delete its attempt comments and re-run the failed CI jobs.
