# Laravel Go Production Starter on Railway

[Laravel for Go](https://laravel.com/go/docs) is the Go implementation of the Laravel framework: routing, an ORM, migrations, queues, scheduling, sessions and Inertia, all in idiomatic Go. This starter deploys a **Laravel for Go application with the production pieces already wired**: one web service that runs the migrations and serves the app, a queue worker, a scheduler, and Postgres. There is **nothing to fill in at deploy time**: every secret is generated per deployment, and every setting is either derived from the platform or baked into the image.

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.app/new?github_url=https://github.com/lNamelessl/laravel-go-railway-template)

**What is pinned:** the official `laravel/go` application skeleton at commit `6dd8bd22` (branch `0.x`, 2026-12-04), the framework `go.laravel.com` at tag **v0.2.0** (published 2026-12-04), Go 1.27.4, Node 22.23.5 and PostgreSQL 18.7. **Beta software:** Laravel for Go is pre-1.0, and its own documentation warns that releases before 1.0 may include breaking changes. v0.2.0 was its fourth tagged release in three days, so this template builds one exact version instead of tracking the development branch.

## After deploying — see it working in five steps

There are no deploy-form prompts. Four services come up: **web**, **worker**, **scheduler** and **Postgres**.

1. **Wait for the web service to go green.** Railway requests `GET /up` before it marks a deployment successful, so a green web service means the migrations ran and the application is answering.
2. **Open the web service's public URL.** You get the skeleton's welcome page: an Inertia page rendered by Go, with React, TypeScript and Tailwind assets that were built during the Docker build.
3. **See the scheduler work.** Open the **scheduler** service's Deploy Logs. Once a minute it lists one task: `jobs.RecordDemoRun`. To see the schedule itself, connect to that service with `railway ssh -s scheduler` and run `./app schedule:list`.
4. **See the worker work.** Open the **worker** service's Deploy Logs. Right after each scheduler line, the worker reports the same job and how long it took, for example `jobs.RecordDemoRun 12.3ms`. Every run is stored as a row in the `demo_runs` table in Postgres.
5. **Take the code, and turn the demo off** when you start building. Both are described below.

If a service shows a problem, read its Deploy Logs first. A service that cannot reach Postgres prints the database's own error and what to check. Once you fix the variable, Railway redeploys the service and it recovers.

## What ships

| Service | Source | What it does |
|---|---|---|
| **web** | This repository, built by its `Dockerfile` | Waits for Postgres, runs `migrate --force`, then serves on Railway's port. It has the public domain, the health check `up`, and a volume at `/app/storage` for uploaded files. |
| **worker** | The same build | Waits for Postgres and for the migrations, then runs `queue:work` on the `database` queue. |
| **scheduler** | The same build | Waits for Postgres and for the migrations, then runs `schedule:work`, which runs due tasks at the start of every minute. |
| **Postgres** | `ghcr.io/railwayapp-templates/postgres-ssl` 18, pinned by digest | Private to the project, with a persistent volume. |

Only the web service runs migrations. The worker and the scheduler start once none are pending, so a fresh deployment never reads a table that does not exist yet.

## Variables (all automatic — nothing to fill in at deploy time)

| Setting | Value | Where it comes from |
|---|---|---|
| `APP_KEY` | 32 random characters, different in every deployment | Generated on **web** at deploy time. **worker** and **scheduler** reference the web service's value, so all three encrypt and decrypt with the same key. |
| `APP_URL` | The public URL of the web service | Derived from the Railway domain at deploy time |
| `DATABASE_URL` | The private Postgres URL | Wired to the Postgres service |
| `POSTGRES_PASSWORD` | 32 random characters per deployment | Generated at deploy time |
| `PGDATA`, `PGHOST`, `PGPASSWORD` | Volume path, private hostname, password | Derived by Railway |
| `APP_ENV`, `APP_DEBUG` | `production`, `false` | Baked into the image |
| `SESSION_DRIVER`, `CACHE_STORE`, `QUEUE_CONNECTION` | `database` | Baked into the image. Sessions, cache and queued jobs all live in Postgres, so no Redis is needed and every service sees the same data. |
| `STARTER_DEMO` | `true` | Baked into the image. Set it to `false` on the **scheduler** service to stop the demo job. |
| Listen address and port | All interfaces, Railway's `PORT` | Handled by `entrypoint.sh` |

Keep `APP_KEY` as it is. It encrypts session cookies and encrypted model columns: replacing it logs everyone out and makes everything encrypted with the old key unreadable.

## Honest limits (measured on Railway, not marketing)

| Limit | Reality |
|---|---|
| Idle memory | web, worker and scheduler idle at about 10 to 30 MB each, and Postgres at about 80 to 100 MB. The four services idle at roughly 130 to 190 MB in total. |
| Cold build | About 75 seconds for a build with nothing cached: Node installs 160 packages and builds 661 modules, Go downloads the module graph and compiles one binary. A build that can reuse cached layers took 57 to 68 seconds. Three services build the same image in parallel. |
| Framework status | Laravel for Go is in beta, before 1.0. Treat an upgrade of `go.laravel.com` as a change to review, not a routine bump, and read the framework's upgrade guide first. |
| Version label | The welcome page and `GET /api/version` report the framework version as `0.1.0`. That is upstream's own version constant, which has not been bumped. The compiled framework is v0.2.0. |
| What the application does | It is a skeleton. It ships the welcome page and an unauthenticated `GET /api/version`. It has no sign-up, log in or log out pages yet: add them from the framework's [authentication guide](https://laravel.com/go/docs/authentication). |
| The demo | While `STARTER_DEMO` is on, the scheduler queues one job a minute and the worker writes one row to `demo_runs`. Rows older than seven days are deleted, so the table stays small. Turn it off once you have your own tasks. |
| File storage | Files saved to the `local` disk (the default, at `storage/app/private`) and the `public` disk live on the web service's volume and survive redeploys. The worker and the scheduler do **not** share that volume: a job that must read an uploaded file needs object storage, such as an S3-compatible bucket. |
| Volume size | Railway creates the web volume at its default size of 5 GB. Check Railway's current pricing for how volume storage is billed, and shrink or detach the volume in the web service's settings if you will not upload files. |
| Email | Mail is written to the log, not sent (`MAIL_MAILER=log`). Set `MAIL_MAILER` and the provider's variables before you rely on email. |
| Custom domain | In production the framework only answers requests for the host in `APP_URL`. After you add a custom domain in Railway, set `APP_URL` to the new `https` address on the web service. |
| Queue throughput | One worker processes one job at a time. Add replicas of the worker service, or change its start command to `/app/entrypoint.sh worker --concurrency=4`, when jobs queue up. |
| Queue lag | An idle worker on the `database` driver polls every three seconds, so a job usually starts within about three seconds of being queued. |
| Probes | Only the web service has an HTTP health check. The worker, the scheduler and Postgres have none, because they serve no HTTP route. |

## Take the code with you

A starter is only useful if you own the code.

1. Fork this repository on GitHub, or click **Use this template**.
2. In your Railway project, open the **web** service and edit its **Source** setting so it points at your fork and its `main` branch.
3. Do the same for **worker** and **scheduler**. All three build the same image from your fork. Their variables, start commands and the health check stay as they are.
4. Push a change. Railway rebuilds the three services and redeploys them.

Inside the repository, `bootstrap/app.go` wires the application, `routes/` holds the routes, `jobs/` the queued jobs, and `commands/schedule.go` the schedule. The [Laravel for Go documentation](https://laravel.com/go/docs) covers each of them.

## Run it locally

You need Go 1.27 or later, Node.js 22.18, 24.11 or later, and a local Postgres. Run `go run . key:generate` to create the `.env` file with a key, point `DATABASE_URL` in it at your database, run `go run . migrate`, then start the development server with `npm run dev`. The [installation guide](https://laravel.com/go/docs/installation) walks through the same steps with the Laravel CLI.

## What we changed

Everything outside this list is the upstream skeleton, byte for byte.

- `bootstrap/app.go`: trust Railway's edge proxy (`100.64.0.0/10`), so the visitor's address, HTTPS and the public host are read from the forwarded headers.
- `entrypoint.sh` (new): copies Railway's `PORT` to the framework's `SERVER_PORT`, waits for Postgres in a bounded loop, runs the migrations on the web service, and hands a mounted volume to the application's user.
- `Dockerfile` and `.dockerignore` (new): a three-stage build with every base image pinned by digest, a non-root application user, and the production settings baked in.
- The demo: `jobs/record_demo_run.go`, `models/demo_run.go`, the migration that creates `demo_runs`, the schedule entry in `commands/schedule.go`, and the `STARTER_DEMO` setting in `services/services.go`.
- `tests/feature/demo_test.go` (new), and `STARTER_DEMO` in `.env.example`.
- `README.md` replaced and `NOTICE.md` added. The upstream `go.mod` is untouched, so the framework stays at `v0.2.0`.

# Deploy and Host

## About Hosting

Four services are provisioned in one Railway project:

- **web** builds the repository with a multi-stage Dockerfile. A Node 22.23.5 stage runs `npm ci` and `npm run build` into `public/build`, a Go 1.27.4 stage runs `go mod download` and compiles one static binary, and an Alpine 3.24.4 runtime holds the binary, `public/`, `storage/` and `entrypoint.sh`. The three base images are pinned by digest, recorded in the Dockerfile.
- **worker** and **scheduler** use the same build with the start commands `/app/entrypoint.sh worker` and `/app/entrypoint.sh scheduler`.
- **Postgres** runs Railway's PostgreSQL 18 image with TLS, pinned by digest to `sha256:30211510960bf1d7cf027579847a8c3f5fe55f8a95c1728c4e571561f6976780`, with a persistent volume at `/var/lib/postgresql/data`. It has no public domain.

The web service answers `GET /up` with a 200 once the application has started. The route answers before any middleware runs, so Railway's health check needs no session and works on any host. A redeploy runs `migrate --force` again, which applies only the migrations that have not run yet.

## Why Deploy

- **One click, zero prompts.** The framework's own deployment guide has you build the assets, compile the binary, generate a key, attach a database, run the migrations, and start a worker and a scheduler. This template does all of it from one page, with a different `APP_KEY` and database password in every deployment.
- **The production shape, not a demo.** Sessions, cache and queued jobs use Postgres, so the three application services agree with each other and no Redis is needed. A volume keeps uploaded files across redeploys.
- **The worker and the scheduler are already running.** Laravel Cloud leaves them as toggles to find and switch on. Here the scheduler queues a job every minute and a worker processes it, so you can watch the pipeline before you write a line of code.
- **Pinned and inspectable.** The framework tag, the skeleton commit and the base image digests are recorded here and in `NOTICE.md`, so you can rebuild exactly what runs.
- **Health-gated deploys.** Railway only calls a web deployment successful after `/up` answers.

## Common Use Cases

- The starting point for a new full-stack application written in Go: add models, migrations, Inertia pages and jobs to a project that already has its database, queue and schedule wired.
- A server-rendered React front end through Inertia, with the API routes on the same service.
- An API with background work: routes under `/api`, queued jobs for slow tasks, and scheduled tasks for recurring ones.
- A working reference for how a Laravel for Go application is configured for production: listen address, trusted proxy, application key, migrations, worker and scheduler.

## Dependencies for

- A **Railway account**. The four services idle at well under a quarter of a gigabyte of memory.
- **A local Postgres** only if you run the application on your own machine.
- Nothing else at deploy time: no API keys, no SMTP credentials, no Redis. Optional after deploy: an S3-compatible bucket for files that jobs must read, and a mail provider once the application sends email.

### Deployment Dependencies

- Laravel for Go framework `go.laravel.com` v0.2.0 (MIT, https://github.com/laravel/go-framework), required by the skeleton's `go.mod` and compiled into the binary together with its own dependencies.
- Laravel for Go application skeleton `laravel/go` at commit `6dd8bd22b9d335e55b190aa16f3271e73c97cd25` (MIT, https://github.com/laravel/go). See `NOTICE.md`.
- Base images by digest: `node:22-alpine3.24` at `sha256:1314fb30ec37592d5845e5a160d522c0e680972aa534549940b8d73bde88481a`, `golang:1.27.4-alpine3.24` at `sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280`, and `alpine:3.24.4` at `sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf`.
- Railway private networking between the three application services and Postgres. Postgres is not exposed publicly.
