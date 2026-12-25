# Local backend contract

This backend is for the fictional-money simulator only.
Run it only with local Supabase and synthetic data, not a hosted project or real child information.
It has no payment integration, allowance scheduler, credit account, interest accrual, offline submission, or production security claim.

## Identity

A signed-in parent calls `register_parent()` once, then invokes the `child-account` Edge Function with `{ "action": "create", "username": "...", "name": "...", "password": "..." }`.
Usernames are globally unique in the local simulator and consist of 3-32 lowercase ASCII letters, digits, or underscores.
A child signs in through Supabase Auth using the username mapped to `<username>@children.wallet.invalid` and their password.
The suffix is an internal synthetic login identifier, not an email address for sending mail.
To reset a child's password, the parent invokes the same function with `{ "action": "reset_password", "child_id": "...", "password": "..." }`.
The function checks the caller's Auth session and parent-child association before using its server-only service role key.
Never embed a service role key in a client.
Supabase Auth administrators mark child users in protected application metadata before linking them, so an unlinked child cannot register as a parent even if their email changes.
If Auth creation succeeds but linking fails, the function attempts to delete the new Auth user; an interrupted process or a failed cleanup can leave an orphan that a local administrator must inspect.

## Data and commands

Authenticated clients may select their permitted rows from `children`, `goals`, `loans`, `chores`, and `wallet_activity`.
Row-level security limits children to themselves and parents to their associated children.
Direct client writes are denied.
Amounts ending in `_cents` are integer fictional cents.
The loan `remaining_cents` is principal-only debt; clients should display it as a negative amount and explicitly say interest is not calculated.
`interest_rate` is informational and expressed as a percentage, such as `5` for 5%.
A goal is met when `saved_cents >= target_cents`.
Removed goals have `removed_at` set and remain as historical references; filter them out of active goal lists.

Mutations use the `wallet_command` RPC with `{ "request_id": "<UUID>", "command": { "op": "...", "child_id": "<UUID>", ... } }`.
Generate a new UUID per intended action and reuse it, with identical arguments and the same signed-in actor, when retrying that action.
A successful retry returns the original result without applying the action twice; reusing a key with different arguments is rejected.
Mutations for a child serialize on that child's wallet row, including the no-negative-balance checks.

| Actor | `op` | Additional command fields |
| --- | --- | --- |
| Parent | `deposit`, `withdraw`, `repay_loan` | `amount_cents` |
| Parent | `assign_loan` | `amount_cents`, `interest_rate` |
| Parent | `create_chore` | `name`, `reward_cents` |
| Parent | `complete_chore` | `chore_id` |
| Child | `create_goal`, `edit_goal` | `name`, `target_cents`; edit also requires `goal_id` |
| Child | `save`, `unsave` | `goal_id`, `amount_cents` |
| Child | `remove_goal` | `goal_id` |

Creation commands return `goal_id`, `loan_id`, or `chore_id` where applicable.
A zero-reward chore completion changes its status without a wallet activity entry.
Removing a goal returns its saved balance and records the return, including when the amount is zero.
Invalid source balances, loan repayments above available funds or debt, repeated chore completions under a new key, and a second active loan are rejected atomically.
An excessive withdrawal error suggests discussing a loan.
There is no operating interest or automatic recurring behavior.

## Verification

`tests/wallet.sql` exercises the migration and row policies using synthetic Auth rows and rolls its fixtures back.
Run it with `psql -v ON_ERROR_STOP=1 -f tests/wallet.sql` against a dedicated local database where the migration has already been applied.
This tests SQL behavior, not real Auth, HTTP, or Edge Functions.
`node --test tests/edge-unit.mjs` exercises the Edge Function handler with mocked HTTP dependencies and requires Node with built-in TypeScript stripping.
It is a unit test, not evidence of a running Auth or Edge service.

`tests/api.mjs` is a real HTTP integration test for an isolated local project with the migration applied and the `child-account` Edge Function served.
Set `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` from that project's local status, then run `node tests/api.mjs`.
The script refuses non-loopback URLs, creates uniquely named synthetic accounts, and intentionally leaves them in the isolated project.
It exercises signed-in parent and child access, the connected story, password reset, repeated operations, and concurrent withdrawals.
Do not run it against a shared project.

The implementation uses Supabase Auth admin operations and Postgres row-level security; see https://supabase.com/docs/reference/javascript/auth-admin-createuser and https://supabase.com/docs/guides/database/postgres/row-level-security.
