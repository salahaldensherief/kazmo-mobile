# Database backup that proves it restores

The previous backup archive failed its integrity check, and that is why production is
frozen (PR #92). This is the replacement: a two-job workflow (`backup` and `drill`) that
captures the database, then loads the captured file into a throwaway database before the
run counts as successful. A backup nobody has restored is a guess; this one is proven
against a real restore before it is kept.

Nothing here writes to the live database. `pg_dump` only.

## Where it runs

GitHub Actions, in this repository, `.github/workflows/db-backup.yml` on `main`, manual
**`workflow_dispatch`** only (no cron schedule). This is deliberate: production is
frozen, and nothing may dump the database on its own. Adding a schedule is a decision
for after the freeze lifts, not a bug.

> **Branch warning:** `main` is the branch that carries this split two-job,
> manual-only workflow. `dev` still carries an older single-job version with a daily
> `schedule: cron '17 1 * * *'`. Do **not** merge `dev` into `main` over this file;
> doing so would re-arm an automatic dump against the frozen database and revert the
> split-jobs fix from PR #117.

The repository is public, so GitHub-hosted runner minutes are free and unmetered.

## Where the durable copy lives

GitHub Actions artifacts expire after 14 days, and this repository is **public**, so
**nothing may ever be published to a GitHub Release, a public bucket, a Gist, or a
branch**. A release asset on a public repo can be downloaded by anyone with its URL
without signing in.

The durable copy lives privately in **two places** controlled by Salah (Option A):

- **OneDrive:** `%OneDrive%\KAZMO\db-backups\`
- **Local PC copy:** `D:\PlaySpotWork\backups\durable\`

Each backup is stored as `ps-backup-<YYYYMMDDTHHMMSSZ>.tar.gz.age` beside its
plaintext `ps-backup-<YYYYMMDDTHHMMSSZ>.sha256`. A copy only lands there after the
`drill` job passes on GitHub Actions. Older archives are never overwritten or deleted
automatically.

To automate landing after future manual runs, `tool/pull-db-backup.ps1` runs via the
Windows scheduled task **`KAZMO db-backup pull`** (daily at 06:00 local time). It pulls
only the newest *successful* `db-backup` run on `main`, verifies the `.sha256`, copies
the archive and checksum into both destinations, re-hashes after each copy, skips runs
already present (idempotent), and logs one line per run to
`D:\PlaySpotWork\backups\pull.log`.

To list what exists:

```powershell
Get-ChildItem "$env:OneDrive\KAZMO\db-backups"
Get-ChildItem 'D:\PlaySpotWork\backups\durable'
```

## What a run does

The workflow is split into two jobs so the secret decryption key is never in the same
job as the database connection string:

1. **Job `backup` — Capture** (`backup.sh`) dumps roles, schema and data with the
   Supabase CLI, records every table's row count and a set of schema object counts from
   live, and packs all of it into one tar.
2. **Job `backup` — Encrypt** the tar with `age` to a public key. The key that can open
   it is not in the repository. The archive is uploaded as a workflow artifact (14 days)
   next to a plaintext `.sha256`.
3. **Job `drill` — Fetch it back** with `download-artifact`, so what gets tested is the
   copy that came out of storage, not the copy still sitting on the runner's disk.
4. **Job `drill` — Restore** (`verify.sh`): check the sha256, decrypt, start a throwaway
   local Postgres (`supabase db start`), load roles, then schema and data in one
   transaction with `ON_ERROR_STOP` and triggers off for the load.
5. **Job `drill` — Prove it is the captured database**, not just a database: every
   table's row count is compared with the counts captured from live, the schema object
   counts (tables, views, sequences, functions, triggers, policies, indexes, constraints)
   must match live, and every foreign key in `public` and `private` is re-created
   against the restored rows so orphaned data fails the run.

Any failure makes the run red, which emails you, and opens (or comments on) an issue
titled `db-backup failed`. The drill report is kept as an artifact either way.

## What it costs

- **GitHub Actions: $0.** Standard runners are free and unmetered on public repositories.
  A run is roughly 10-15 minutes, mostly pulling the local Supabase images.
- **Artifact storage:** counts against the account's GitHub storage (Free plan: 500 MB).
  The first run prints the archive size in its log; if 14 days of archives does not fit,
  lower `retention-days` in the workflow or keep only weekly archives.
- **Supabase: $0, no plan change.** The alternative is the Pro plan at $25/month, which
  includes 7 days of daily backups made by Supabase. That is worth having for a product
  that handles money, and it still does not prove a restore. This job does, so the two
  are complements, not substitutes.

## Setup, once

1. **Key pair.**
   ```bash
   age-keygen -o playspot-backup-key.txt
   ```
   It prints the public key (`age1...`) and stores the secret key in that file. Put the
   secret key in a password manager now, then:
   - repository secret `BACKUP_AGE_IDENTITY` = the whole content of `playspot-backup-key.txt`
   - repository secret `BACKUP_AGE_RECIPIENT` = the `age1...` public key
   - delete `playspot-backup-key.txt` from the machine, or keep it in the password manager only.

   Lose that key and every archive is unreadable. That is the point of the encryption,
   and the reason the key is not in the repository.

   **Custody:** the working `age` identity lives in Salah's password manager (iCloud
   Keychain note `KAZMO db backup age identity`) plus an offline copy, and on this PC
   only at `D:\PlaySpotWork\backups\keys\kazmo-backup-age-identity.txt` (restricted to
   his Windows account, outside every git worktree). Never commit it, never put it in
   the repo, and never print it.

2. **Connection string.** In the Supabase dashboard: **Connect** -> **Session pooler**,
   not the direct connection (the direct host is IPv6-only and GitHub runners have no
   IPv6). It looks like
   `postgresql://postgres.<ref>:<password>@aws-<n>-<region>.pooler.supabase.com:5432/postgres`.
   Store it as repository secret `SUPABASE_DB_URL`.

   A dedicated role is better than the `postgres` password: a login role with
   `pg_read_all_data` plus `CONNECT` is enough for this job. `pg_dump` still needs to
   read the `auth` schema for `auth.users`, which `pg_read_all_data` covers.

3. **Run it by hand once** from the Actions tab (**db-backup** -> **Run workflow**) on a
   branch, and keep running it until the drill is green. Two things may need a nudge the
   first time:
   - **Extensions in the wrong schema.** The stack image may already have `postgis` and
     `btree_gist` in `extensions`, so `CREATE EXTENSION IF NOT EXISTS` leaves them there.
     The restore still loads; step 0 of `supabase/baseline/README.md` describes the fix if
     the drill complains about PostGIS-owned relations.
   - **`roles.sql` collisions.** The local stack already has the platform roles. The drill
     runs `roles.sql` tolerantly and logs how many statements failed; anything other than
     "already exists" is worth reading in `roles.log`.

4. **`main` is the branch that carries this workflow.** `dev` still holds an older
   scheduled single-job version (`schedule: cron '17 1 * * *'`) that must not be merged
   over `main`. If a `dev` PR ever needs this workflow, bring `main`'s file onto `dev`
   in a separate PR first.

## How you actually recover

If live is lost:

1. Clone the repo, `supabase init`, `supabase db start` (or create a fresh Supabase
   project).
2. Take the newest archive from the durable copy (`%OneDrive%\KAZMO\db-backups\` or
   `D:\PlaySpotWork\backups\durable\`), check it against its `.sha256`, and decrypt it
   with the identity held outside GitHub:
   `age -d -i D:\PlaySpotWork\backups\keys\kazmo-backup-age-identity.txt -o backup.tar.gz ps-backup-<ts>.tar.gz.age`
3. `tar -xzf backup.tar.gz` and load, in this order, against the empty database:
   `psql -v ON_ERROR_STOP=1 --single-transaction --file roles.sql --file schema.sql \
      --command 'SET session_replication_role = replica' --file data.sql`
4. Compare `psql -f counts_query.sql` with `counts.txt` in the archive: same rows, same
   tables. Then run `fk_check.sql`.
5. Point the app at the new project, re-issue the API keys, and redeploy the edge
   functions.

This is the same sequence the `drill` job runs, so it is exercised by CI rather than
remembered in an emergency.

## What this backup does not cover

- **Storage file bytes.** The dump carries `storage` metadata, not the files in your 13
  buckets. Losing the project loses the images unless they are copied separately
  (`supabase storage cp -r ss:///bucket ./dir`). Worth adding once the database side is
  trusted.
- **Cron job definitions and edge function config/secrets.** Live has 12 active cron jobs;
  review whether they land in the dump, and keep the function secrets somewhere real.
- **Anything since the last run.** While the workflow is manual-only during the freeze,
  only runs triggered by hand are captured. Once a schedule is re-enabled after the
  freeze, one backup a day means up to 24 hours of loss. Point in time recovery is the
  Pro-plan answer; this job is the free-plan answer.
- **A paused project.** Free-plan projects pause after a week of inactivity; a paused
  project fails the dump, and the run goes red instead of silently doing nothing. While
  there is no daily schedule, keep an eye on project activity separately.

## Known limits

- The archive is temporarily uploaded as a workflow artifact on a public repository,
  encrypted. Anyone with read access can download only after signing in (GitHub Actions
  artifacts require auth), and only the age key opens the ciphertext. Never publish an
  archive to a GitHub Release, public bucket, or branch, do not write plaintext dumps
  anywhere in the repository, and never commit `data.sql`.
- GitHub Actions artifacts expire after 14 days. The durable copy lives in
  `%OneDrive%\KAZMO\db-backups\` and `D:\PlaySpotWork\backups\durable\`, populated by
  `tool/pull-db-backup.ps1` via the `KAZMO db-backup pull` Windows scheduled task.
- **Option A puller limits:** automatic landing depends on this PC being turned on,
  OneDrive running/syncing, and `gh` staying authenticated on this PC. If the PC is off
  for more than 14 days after a run, that run's GitHub artifact expires and only the
  last pulled archive survives.
- **Account-loss limit:** OneDrive and the local PC copy protect against bad syncs and
  GitHub artifact expiry, not losing your Microsoft account and PC together. A current
  second physical offline copy (USB drive/printout stored separately) is the only thing
  that survives losing the accounts.
- The drill proves the archive restores into a *local* Supabase stack, not into a live
  Supabase project. That is deliberate: nothing touches live.
