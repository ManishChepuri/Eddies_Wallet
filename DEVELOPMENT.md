# Local Supabase development

This setup is for the simulator-only learning MVP and synthetic data only.
Do not use real child details, connect this project to a hosted Supabase project, or treat its local keys as production secrets.
It provides infrastructure only; it does not implement the wallet or sign-in flows.

## Prerequisites

- Docker Desktop or another Supabase-supported Docker-compatible runtime, running locally.
- Node.js and npm, to run the pinned Supabase CLI without installing it globally.
- Network access to download the CLI and container images on first use, plus sufficient disk space.

The commands below run from the repository root and use Supabase CLI **2.122.1**, which reads `supabase/config.toml`.
The first start may take several minutes to download images.

## Check isolation before starting

The configured project ID, `eddies-wallet-local`, identifies Docker resources and retained data, not just this checkout.
Before starting or stopping, check that you own any existing resources with that ID; a different checkout using the same ID can share them.
Do not proceed if ownership is unclear.
For parallel checkouts, give each a distinct `project_id` and distinct, unused ports in its local `supabase/config.toml`; do not commit these checkout-specific changes.
Check all configured ports, including the shadow database, pooler and inspector ports, for conflicts before starting.
The configuration reserves ports 55420-55424 and 55427-55429 by default.

For example, inspect the names and labels of any matching containers, volumes and networks before deciding they belong to this checkout:

```sh
docker ps -a --filter 'name=eddies-wallet-local'
docker volume ls --filter 'name=eddies-wallet-local'
docker network ls --filter 'name=eddies-wallet-local'
```

Substitute the actual `project_id` if you changed it.
A name match alone is not proof of ownership; if resources already exist, verify their origin and data with their owner.
Use `docker inspect`, `docker volume inspect` or `docker network inspect` as appropriate, without modifying them.
Avoid running the local stack on an untrusted network: local development services and keys are not production security controls.

## Start and check

```sh
npx --yes supabase@2.122.1 start
npx --yes supabase@2.122.1 status
```

The CLI reports the API, database, Studio and local email testing URLs and local keys.
Keep the service-role key private, even in development, and do not commit the CLI output.
With the default ports, the API is at `http://127.0.0.1:55421`, Studio at `http://127.0.0.1:55423`, and the local email inbox at `http://127.0.0.1:55424`.
The CLI applies standard SQL migrations in `supabase/migrations/` on a fresh start; migrations and product data are owned by backend development.
No seed data is configured yet.

## Stop without deleting data

After confirming the configured ID and resource ownership as above, stop only that project:

```sh
npx --yes supabase@2.122.1 stop --project-id eddies-wallet-local
```

Replace the ID with the one used by your checkout if it differs.
This retains the project's data volumes for a later start.
Do not use `stop --all`, `stop --no-backup`, or a database reset unless you have explicitly confirmed ownership and intend to discard the affected synthetic data.
Never use these commands against another project's resources.
