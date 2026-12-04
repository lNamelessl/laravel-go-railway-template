# Laravel Go Production Starter on Railway

[Laravel for Go](https://laravel.com/go/docs) is the Laravel framework written in Go: routing, an ORM, migrations, queues, scheduling, sessions and Inertia. This starter deploys a Laravel for Go app **with the production pieces already wired**: a web service that runs the migrations and serves the app, a queue worker, a scheduler and Postgres. **Nothing to fill in at deploy time.** Every secret is generated per deployment, and every setting is derived from the platform or baked into the image.

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.app/new?github_url=https://github.com/lNamelessl/laravel-go-railway-template)

**What is pinned:** the `laravel/go` skeleton at commit `6dd8bd22` and the framework `go.laravel.com` at tag **v0.2.0** (both 2026-12-04), Go 1.27.4, Node 22.23.5 and PostgreSQL 18.7. **Beta software:** Laravel for Go is pre-1.0 and may ship breaking changes before 1.0. v0.2.0 was its fourth tagged release in three days, so this template builds one exact version.

## After deploying — see it working in five steps

There are no deploy-form prompts. Four services come up: **web**, **worker**, **scheduler** and **Postgres**.

1. **Wait for the web service to go green.** Railway requests `GET /up` before it marks a deployment successful, so green means the migrations ran and the app is answering.
2. **Open the web service's public URL.** You get the skeleton's welcome page: an Inertia page rendered by Go, with React, TypeScript and Tailwind assets built during the Docker build.
3. **See the scheduler work.** In the **scheduler** service's Deploy Logs, one task is listed every minute: `jobs.RecordDemoRun`. For the schedule itself, run `./app schedule:list` over `railway ssh -s scheduler`.
4. **See the worker work.** In the **worker** service's Deploy Logs, the same job follows seconds later with its duration, for example `jobs.RecordDemoRun 12.3ms`. Each run is stored as a row in the `demo_runs` table.
5. **Take the code, and turn the demo off** when you start building. Both are described below.

If a service cannot reach Postgres, its Deploy Logs print the database's error and what to check. Fix the variable and Railway redeploys the service.

## Variables (all automatic)

| Setting | Value | Where it comes from |
|---|---|---|
| `APP_KEY` | 32 random characters, new in every deployment | Generated on **web** at deploy time. **worker** and **scheduler** reference it, so all three encrypt with the same key. |
| `APP_URL` | The public URL of the web service | Derived from the Railway domain |
| `DATABASE_URL` | The private Postgres URL | Wired to the Postgres service |
| `POSTGRES_PASSWORD`, `PGDATA`, `PGHOST`, `PGPASSWORD` | Random password, volume path, private hostname | Generated or derived by Railway on the Postgres service |
| `APP_ENV`, `APP_DEBUG` | `production`, `false` | Baked into the image |
| `SESSION_DRIVER`, `CACHE_STORE`, `QUEUE_CONNECTION` | `database` | Baked into the image. Sessions, cache and queued jobs live in Postgres, so no Redis is needed and every service sees the same data. |
| `STARTER_DEMO` | `true` | Baked into the image. Set it to `false` on **scheduler** to stop the demo job. |
| Listen address and port | All interfaces, Railway's `PORT` | Handled by `entrypoint.sh` |

Keep `APP_KEY` as it is. It encrypts session cookies and encrypted model columns: replacing it logs everyone out and makes anything encrypted with the old key unreadable.

## Honest limits (measured on Railway)

| Limit | Reality |
|---|---|
| Idle memory | web, worker and scheduler idle at about 10 to 30 MB each, Postgres at about 80 to 100 MB: roughly 130 to 190 MB in total. |
| Cold build | About 75 seconds with nothing cached, 57 to 68 seconds when cached layers are reused. Three services build the same image in parallel. |
| Framework status | Laravel for Go is in beta, before 1.0. Treat an upgrade of `go.laravel.com` as a change to review, and read the framework's upgrade guide first. |
| Version label | The welcome page and `GET /api/version` report the framework as `0.1.0`. That is upstream's own version constant, which has not been bumped. The compiled framework is v0.2.0. |
| What the app does | It is a skeleton with a welcome page and an unauthenticated `GET /api/version`. It has no sign-up, log in or log out pages yet: add them from the [authentication guide](https://laravel.com/go/docs/authentication). |
| The demo | While on, it writes one row to `demo_runs` a minute and deletes rows older than seven days. Turn it off once you have your own tasks. |
| File storage | Files on the `local` and `public` disks live on the web service's volume and survive redeploys. The worker and the scheduler do **not** share that volume: a job that must read an uploaded file needs object storage, such as an S3-compatible bucket. |
| Volume size | Railway creates the web volume at its default size of 5 GB. Check Railway's pricing for how volume storage is billed, and shrink or detach the volume if you will not upload files. |
| Email | Mail is written to the log, not sent (`MAIL_MAILER=log`). Configure a mail provider before you rely on email. |
| Custom domain | In production the framework only answers for the host in `APP_URL`. After you add a custom domain, set `APP_URL` to the new `https` address on the web service. |
| Queue throughput | One worker handles one job at a time and polls every three seconds when idle. Add worker replicas, or change its start command to `/app/entrypoint.sh worker --concurrency=4`, when jobs queue up. |
| Probes | Only the web service has an HTTP health check. The worker, the scheduler and Postgres serve no HTTP route. |

## Take the code with you

1. Fork this repository on GitHub, or click **Use this template**.
2. In your Railway project, open the **web** service and edit its **Source** setting so it points at your fork and its `main` branch.
3. Do the same for **worker** and **scheduler**. All three build the same image from your fork. Their variables, start commands and the health check stay as they are.
4. Push a change. Railway rebuilds and redeploys the three services.

`bootstrap/app.go` wires the application, `routes/` holds the routes, `jobs/` the queued jobs and `commands/schedule.go` the schedule. The [Laravel for Go documentation](https://laravel.com/go/docs) covers each of them and the local setup.

## What we changed

Everything outside this list is the upstream skeleton, byte for byte. The repository's first commit is the untouched upstream tree.

- `bootstrap/app.go`: trust Railway's edge proxy (`100.64.0.0/10`), so the visitor's address, HTTPS and the public host come from the forwarded headers.
- `entrypoint.sh` (new): copies Railway's `PORT` to the framework's `SERVER_PORT`, waits for Postgres in a bounded loop, runs the migrations on the web service, and hands a mounted volume to the application's user.
- `Dockerfile` and `.dockerignore` (new): a three-stage build with every base image pinned by digest, a non-root application user, and the production settings baked in.
- The demo: `jobs/record_demo_run.go`, `models/demo_run.go`, the migration that creates `demo_runs`, the schedule entry in `commands/schedule.go`, and `STARTER_DEMO` in `services/services.go` and `.env.example`.
- `tests/feature/demo_test.go`, `NOTICE.md`, and this README. The upstream `go.mod` is untouched, so the framework stays at `v0.2.0`.

# Deploy and Host

## About Hosting

Four services are provisioned in one Railway project:

- **web** builds the repository with a multi-stage Dockerfile: Node 22.23.5 runs `npm ci` and `npm run build`, Go 1.27.4 compiles one static binary, and an Alpine 3.24.4 runtime holds the binary, `public/`, `storage/` and `entrypoint.sh`. The base images are pinned by digest in the Dockerfile. The service has the public domain, the health check `up`, and a volume at `/app/storage`.
- **worker** and **scheduler** use the same build with the start commands `/app/entrypoint.sh worker` and `/app/entrypoint.sh scheduler`.
- **Postgres** runs Railway's PostgreSQL 18.7 image with TLS, pinned by digest to `sha256:30211510960bf1d7cf027579847a8c3f5fe55f8a95c1728c4e571561f6976780`, with a persistent volume. It has no public domain.

Only the web service runs migrations. The other two wait until none are pending, so a fresh deployment never reads a table that does not exist yet. `/up` answers before any middleware runs, so Railway's health check needs no session and works on any host. A redeploy applies only the migrations that have not run yet.

## Why Deploy

- **One click, zero prompts.** The framework's own deployment guide has you build the assets, compile the binary, generate a key, attach a database, run the migrations, and start a worker and a scheduler. This template does all of it from one page, with a new `APP_KEY` and database password in every deployment.
- **The production shape.** Sessions, cache and queued jobs use Postgres, so the three application services agree with each other and no Redis is needed. A volume keeps uploaded files across redeploys.
- **Worker and scheduler already running.** Laravel Cloud leaves them as toggles to find and switch on. Here you can watch the pipeline before you write a line of code.
- **Pinned and inspectable.** The framework tag, the skeleton commit and the base image digests are recorded here and in `NOTICE.md`.
- **Health-gated deploys.** Railway only calls a web deployment successful after `/up` answers.

## Common Use Cases

- The starting point for a new full-stack application in Go, with its database, queue and schedule already wired.
- A server-rendered React front end through Inertia, with API routes on the same service.
- An API with background work: queued jobs for slow tasks and scheduled tasks for recurring ones.
- A working reference for a production configuration of Laravel for Go.

## Dependencies for

- A **Railway account**. The four services idle at well under a quarter of a gigabyte of memory.
- **A local Postgres** only if you run the application on your own machine.
- Nothing else at deploy time: no API keys, no SMTP credentials, no Redis. Optional after deploy: an S3-compatible bucket for files that jobs must read, and a mail provider.

### Deployment Dependencies

- Laravel for Go framework `go.laravel.com` v0.2.0 (MIT, https://github.com/laravel/go-framework), required by the skeleton's `go.mod` and compiled into the binary.
- Laravel for Go application skeleton `laravel/go` at commit `6dd8bd22b9d335e55b190aa16f3271e73c97cd25` (MIT, https://github.com/laravel/go). See `NOTICE.md`.
- Base images by digest: `node:22-alpine3.24`, `golang:1.27.4-alpine3.24` and `alpine:3.24.4`, with the digests recorded in the Dockerfile.
- Railway private networking between the three application services and Postgres. Postgres is not exposed publicly.
