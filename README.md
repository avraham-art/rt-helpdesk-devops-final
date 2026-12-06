# RT Helpdesk DevOps final project

A supplied Flask + PostgreSQL application for the Real Time College DevOps final project. Docker packaging and local Compose operation are implemented. All 36 tests and the runtime image build have passed in GitHub Actions, including recovery after a controlled test failure. **No Python, frontend or business-logic coding is required.**

Read [the final project assignment](docs/FINAL_PROJECT.md) first. It covers AWS, Terraform, Kubernetes, Docker, Jenkins, Git, GitHub Actions, Linux, Prometheus and Grafana.

## What is included

| Included and ready to use | Built by students during the project |
|---|---|
| Flask API, browser UI and PostgreSQL schema | AWS infrastructure in Terraform |
| Five fictional tickets and automated tests | Linux server configuration and automation |
| Container packaging brief and local Compose environment | Dockerfile, .dockerignore and container verification |
| Kubernetes and database initialization examples | Kubernetes manifests and environment configuration |
| Example GitHub Actions checks | Jenkins release and deployment pipeline |
| App metrics, Prometheus rules and Grafana dashboard | Kubernetes monitoring deployment and failure evidence |
| Local and Kubernetes backup helpers | One S3 backup and a verified restore |

This is an individual project targeting 70-90 hours, with one application namespace (`helpdesk`) plus monitoring. Bash/cloud-init cover server setup; Ansible is not required. The [reference solution and setup guide](reference/README.md) supply templates for the supported beginner path. Students use their own AWS accounts and available AWS credits, configure their own budgets, Jenkins agents and deployment credentials, connect the pipeline and verify each required outcome. The instructor supplies tested templates and guidance. The schedule allocates 74 planned hours plus up to 16 troubleshooting hours. The package has not been deployed to an AWS account.

## Docker packaging implementation

`Dockerfile` and `.dockerignore` are implemented. The original requirements are in [CONTAINER_PACKAGING.md](docs/CONTAINER_PACKAGING.md).

| Stage | Purpose |
|---|---|
| `runtime` | Uses Python 3.12, installs pinned runtime dependencies, copies `app/` and `gunicorn.conf.py`, and starts Gunicorn on port 8000 as UID/GID `10001:10001`. |
| `test` | Extends `runtime`, temporarily uses root to install test dependencies, copies the tests and pytest configuration, then returns to `10001:10001`. Runs `python -m pytest -q -p no:cacheprovider`. |
| `final` | Extends `runtime` as the last stage, making the application image the default build output. Separate verification of the default image remains pending below. |

Dependencies are installed before application source is copied, allowing source-only changes to reuse the dependency layer. The dedicated cache verification exercise has not yet been recorded. Tests run after building the image against a disposable PostgreSQL service.

Tests remain in the build context for the `test` target, but the runtime stage neither copies tests nor installs test dependencies. `.dockerignore` excludes local secrets, Git history, editor files, caches, backups and unnecessary documentation/infrastructure directories. `.gitignore` separately excludes local environment files, PEM keys, state, plans, kubeconfigs and backups from Git. These two exclusion mechanisms serve different purposes.

Passwords are supplied at runtime from the ignored local `.env`, rather than through image layers or build arguments. `APP_VERSION` is a non-secret build argument retained in the image. `PYTHONDONTWRITEBYTECODE=1` avoids bytecode writes; `PYTHONUNBUFFERED=1` supports immediate log output. Gunicorn logs go to standard output/error. The runtime supports a read-only filesystem with writable temporary storage at `/tmp`.

## Milestone 1 validation evidence

The following results were verified during project work. Earlier runtime and persistence checks were confirmed by the project owner; exact terminal transcripts for those checks are not included here.

| Check | Method | Verified result |
|---|---|---|
| Runtime image | Build the Docker `runtime` target | Build succeeded locally and in CI. |
| Non-root operation | Inspect runtime container identity | UID and GID were both `10001`. |
| Read-only operation | Run with `--read-only --tmpfs /tmp` | Check succeeded. |
| Local services | Start the Docker Compose stack | Application and PostgreSQL ran successfully. |
| Persistence | Restart application and database without deleting volumes, then inspect the existing ticket | Ticket data remained. No ticket identifier or row count is claimed here. |
| Local tests | `docker compose --profile test run --build --rm tests` | `36 passed in 0.99s`, exit code 0, no failures or skips. |
| GitHub Actions recovery | Pytest with a PostgreSQL service, followed by the runtime image build | `36 passed in 0.69s`; Docker build and workflow succeeded. |
| Git hygiene | Review staged files and ignore rules before the first commit | Local `.env` and `.vscode` were excluded; local secret values were not found in staged content. |

Compose exposes the application on `127.0.0.1:8000`; PostgreSQL stays inside the Compose network. Application data uses the named `pgdata` volume (`rt-helpdesk_pgdata` under the default project name). Container restarts preserve this volume. Tests use a separate disposable database.

### Controlled CI failure and recovery

The exercise used `test/ci-failure-check` and [Pull Request #1](https://github.com/avraham-art/rt-helpdesk-devops-final/pull/1). The PR was closed without merging. Application code and `main` were unchanged by the exercise.

1. Commit `194a747` changed only the expected `/healthz` status in `test_health_does_not_connect` from `ok` to `intentional-ci-failure`.
2. [Intentional failure run](https://github.com/avraham-art/rt-helpdesk-devops-final/actions/runs/46882969742): 35 tests passed and one failed at `tests/test_api.py:8`. The endpoint returned the correct `{"status": "ok"}`, differing from the deliberately incorrect expectation. Pytest exited with code 1, the workflow failed, and the Docker build was skipped.
3. Commit `b90120c` restored the original expectation. [Successful recovery run](https://github.com/avraham-art/rt-helpdesk-devops-final/actions/runs/47608783390): all 36 tests passed without skips, the runtime image build succeeded, and the workflow completed successfully.

The workflow runs on pull requests and pushes to `main`, and supports manual dispatch. A push to another branch alone does not trigger it; updating the open PR triggered recovery validation. JUnit results are uploaded as the `test-results` artifact even when tests fail. The runtime image is built without being published.

### Pending verification and open requirements

Milestone 1 is not claimed fully complete. These items remain open or lack recorded verification:

- Build and inspect the default image separately: verify the Gunicorn command and absence of pytest and test files. Directly inspect runtime image contents as required by the packaging checklist.
- Record unchanged-input build caching and the dedicated harmless source-change exercise showing reuse of the dependency-install layer.
- Record the baked `APP_VERSION` check and explicit `/readyz`, `/metrics` and `/version` checks; these are not inferred from the passing test suite.
- Complete and record the build-context exclusion review, including nested paths, test results and saved Terraform plans. A clean runtime image alone does not prove context exclusion.
- Add `terraform fmt -check` and `terraform validate` to CI with backend-disabled initialization. Terraform examples exist under `reference/terraform/`, but these checks are absent from the workflow. This requires a separate implementation task.
- Verify required-check settings where supported, or record successful checks before each merge. Independent approving reviews are not required for this individual project.
- Complete at least three meaningful PRs across the project, with diff review and a short checklist. The closed CI exercise PR provides evidence but does not establish completion of this requirement.
- The assignment requests an instructor-provided failing fixture. This exercise used an intentionally incorrect assertion; instructor acceptance of that substitution has not been recorded.

AWS deployment, Jenkins releases, Kubernetes operation, cloud monitoring and S3 recovery belong to later milestones and are not claimed complete here.

## Start locally

Use the implemented Docker packaging with the following steps.

Requirements: Docker Engine or Docker Desktop with Compose v2, Git, and Python 3.10+ for the helper scripts. Docker Desktop on Windows should use Linux containers. Run all commands from this folder. On Windows, use `py` if `python` is not available.

```sh
python scripts/setup_env.py
docker compose up --build -d
docker compose exec api flask --app app seed-db
```

Open **http://localhost:8000**. Create a ticket and close or reopen it. No login is needed in this lab.

The setup script generates three random passwords in `.env`. It will not overwrite an existing file. Do not commit `.env`. PostgreSQL is reachable only inside the Compose network, and web ports bind to localhost. Use fictional data. Public access and user authentication are outside this lab's default setup.

Initial startup creates the non-superuser `helpdesk_app` role, its schema, and the tickets table. The `migrate` service is a one-shot initialization step. It must finish successfully before the API starts. API restarts do not clear tickets or recreate the schema.

Useful commands:

```sh
docker compose ps -a
docker compose logs --tail 100 api migrate db
docker compose restart api
docker compose down
```

`docker compose down` keeps the data volume. `docker compose down -v` deletes volumes and their contents; use it only when you intentionally want a fresh lab. Changing passwords in `.env` does not change passwords in an existing PostgreSQL volume. Keep the original passwords, rotate them in PostgreSQL, or reset an expendable lab volume.

## Add Prometheus and Grafana

```sh
docker compose --profile monitoring up --build -d
python scripts/traffic.py --seconds 180
```

| Service | Local address |
|---|---|
| Helpdesk UI | http://localhost:8000 |
| App metrics | http://localhost:8000/metrics |
| Prometheus targets | http://localhost:9090/targets |
| Prometheus alerts | http://localhost:9090/alerts |
| Grafana | http://localhost:3000 |

Log into Grafana as `admin`, using `GRAFANA_ADMIN_PASSWORD` from `.env`. Open **Dashboards → DevOps Lab → RT Helpdesk**. The Prometheus datasource and dashboard are provisioned from files. Allow at least two scrapes for rates to appear. An error-rate panel showing zero with healthy traffic is expected.

Read [the monitoring lab](docs/MONITORING.md) for queries, alert exercises and Kubernetes requirements. Prometheus displays firing/resolved alerts. Email or chat notifications are not configured in this package.

## Tests

The following command uses a separate, disposable PostgreSQL test database. It does not test against the application's persistent database.

```sh
docker compose --profile test run --build --rm tests
docker compose --profile test stop test-db
docker compose --profile test rm -f test-db
```

For local Python development, install Python 3.12 and run:

```sh
python -m venv .venv
# Linux/macOS: source .venv/bin/activate
# Windows PowerShell: .venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
python -m pytest -q
```

Without `RUN_DB_TESTS=1`, database integration tests explicitly skip. To run them against your own disposable PostgreSQL, set `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`, `DB_SSLMODE` and `RUN_DB_TESTS=1`. `DB_NAME` must end in `_test`; these tests clear its tickets table. The test user must be able to create the `helpdesk` schema. Do not use a shared or live database.

`.github/workflows/ci.yml` runs all tests with a PostgreSQL service on pull requests and `main`. It also builds the runtime image without pushing it. The workflow is active in this repository. Require its check where your repository supports that feature. Otherwise record successful checks before merging. No independent PR approval is required for this individual project. Actions use version tags for readability; pin reviewed commit SHAs for a stronger supply-chain policy.

## Backup and restore locally

```sh
python scripts/db_backup.py --output backups/lab.dump
python scripts/db_restore.py backups/lab.dump --database helpdesk_restore_check1
```

The backup uses `pg_dump` custom format. Restore only accepts a **new** name beginning with `helpdesk_restore_`. It does not overwrite the live database and fails if the destination already exists. It prints a restored row count. Compare actual ticket values as well before declaring recovery successful.

Remove the temporary restore database after inspection:

```sh
docker compose exec db dropdb -U postgres helpdesk_restore_check1
```

If a restore fails, the newly created test database is left in place for diagnosis. Drop that disposable database explicitly before retrying. Backup archives contain ticket data; keep them private.

## API and deployment contract

See [API.md](docs/API.md) for requests and configuration. All web responses use port **8000**. Required paths are `/healthz`, `/readyz`, `/version` and `/metrics`.

Your runtime image must include Gunicorn, use UID/GID **10001**, write application logs to stdout and support a read-only root filesystem with writable `/tmp`. **Keep one Gunicorn worker per container** for correct metrics. Four threads serve requests; scale with Kubernetes replicas. Adding worker processes requires Prometheus multiprocess configuration that is not included here.

Build an image with an identifiable version:

```sh
docker build --target runtime --build-arg APP_VERSION=demo-v1 -t rt-helpdesk:demo-v1 .
```

In Jenkins, replace `demo-v1` with the exact checked-out Git commit SHA. Bake the version into the image and deploy the published image digest to the single `helpdesk` environment. `APP_ENV` is runtime configuration; normally do not override baked-in `APP_VERSION` in Kubernetes.

Before starting the app in a new Kubernetes environment, provision the database and `helpdesk` schema, then run the image once as a Job with:

```sh
flask --app app init-db
```

The initialization retries temporary connection failures up to ten times. `schema.sql` is the initial schema, not a general migration framework. App restarts do not execute DDL.

## Versions and verification

Python dependencies are pinned in `requirements.txt` and `requirements-dev.txt`. PostgreSQL uses the maintained `16-bookworm` tag; Python uses `3.12-slim-bookworm`. These tags can receive updates. Record resolved digests in your release evidence. Prometheus and Grafana use explicit versions in Compose. Review and scan versions before running a class.

See [VALIDATION.md](docs/VALIDATION.md) for the original package-preparation checks. The Milestone 1 evidence above records subsequent project work; the preparation report is not a current completion checklist.
