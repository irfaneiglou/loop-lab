# Deployment

`deploy.yml` deploys over SSH to a Linux server where PM2 runs the app. Staging goes first; production waits for approval.

## What a deploy does

1. Runs `npm test`.
2. Packages `package.json`, `src/` and `deploy/` with the commit SHA in a `REVISION` file.
3. Copies the package to the server and runs `deploy/remote-deploy.sh`.
4. The script unpacks a new release, points `current` at it and restarts the app with PM2.
5. It requests `http://127.0.0.1:<APP_PORT>/health` and expects `{"status":"ok","version":"<SHA>"}`.
6. If that fails, it switches back to the previous release and the job fails.

The restart causes a short interruption. The app listens on `127.0.0.1` only; put a reverse proxy in front of it if it must be reachable from outside. The package does not run `npm install`, so adding a dependency means extending the deploy.

## Server setup

Needs Linux with `bash`, `tar`, `curl`, Node.js 22 and PM2 (`npm install --global pm2@7`). `node` and `pm2` must be on `PATH` for non-interactive SSH commands; a Node installed through nvm usually is not.

1. Create a deploy user without root or sudo. Do not use the account the OpenClaw agent runs as.
2. Create one directory per environment, owned by that user, for example `/srv/loop-lab/staging` and `/srv/loop-lab/production`.
3. Create a separate SSH key pair for each environment, without a passphrase, and add the public keys to the deploy user's `~/.ssh/authorized_keys`.
4. Run `pm2 startup` as the deploy user and follow its instructions, so the apps return after a reboot.

Staging and production on one server under one user are not isolated from each other: the staging key can change production. Use separate users or servers if the approval gate must protect production from staging.

## GitHub setup

Create the environments `staging` and `production`. Limit both to the `main` branch, and keep the required reviewer on `production`.

Add these **to each environment**, not to the repository:

| Kind | Name | Value |
| --- | --- | --- |
| Secret | `SSH_PRIVATE_KEY` | Private key for this environment |
| Secret | `SSH_KNOWN_HOSTS` | The server's host key line, as in `known_hosts`. Verify its fingerprint on the server |
| Variable | `SSH_HOST` | Host name or IPv4 address |
| Variable | `SSH_USER` | Deploy user |
| Variable | `SSH_PORT` | Optional, default `22` |
| Variable | `APP_DIR` | This environment's directory |
| Variable | `APP_PORT` | Local port, different for each environment on the same server, for example `3001` and `3000` |

The PM2 process names are `loop-lab-staging` and `loop-lab-production`.

Then set the **repository** variable `DEPLOY_ENABLED` to `true`. Until then, a push to `main` only runs the tests. After enabling, start a deploy from Actions > Deploy > Run workflow.

## Review before approving

Everything under `src/` and `deploy/` runs on the server. Read changes there, especially in agent PRs, before merging or approving production.

## Manual rollback

Revert the commit on `main` through a pull request. The deploy workflow then ships the reverted code.
