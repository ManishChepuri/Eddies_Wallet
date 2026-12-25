-- Local fictional-money simulator. Amounts are integer cents; no real money moves.
create table public.parents (
  id uuid primary key references auth.users(id) on delete cascade
);
create table public.children (
  id uuid primary key references auth.users(id) on delete cascade,
  parent_id uuid not null references public.parents(id),
  username text not null unique check (username ~ '^[a-z0-9_]{3,32}$'),
  display_name text not null check (length(trim(display_name)) between 1 and 100),
  balance_cents bigint not null default 0 check (balance_cents >= 0)
);
create table public.goals (
  id uuid primary key default gen_random_uuid(),
  child_id uuid not null references public.children(id),
  name text not null check (length(trim(name)) between 1 and 100),
  target_cents bigint not null check (target_cents > 0),
  saved_cents bigint not null default 0 check (saved_cents >= 0),
  removed_at timestamptz
);
create table public.loans (
  id uuid primary key default gen_random_uuid(),
  child_id uuid not null references public.children(id),
  principal_cents bigint not null check (principal_cents > 0),
  remaining_cents bigint not null check (remaining_cents >= 0 and remaining_cents <= principal_cents),
  interest_rate numeric not null check (interest_rate >= 0 and interest_rate < 'Infinity'::numeric),
  created_at timestamptz not null default now(),
  paid_at timestamptz
);
create unique index one_active_loan on public.loans(child_id) where paid_at is null;
create table public.chores (
  id uuid primary key default gen_random_uuid(),
  child_id uuid not null references public.children(id),
  name text not null check (length(trim(name)) between 1 and 100),
  reward_cents bigint not null check (reward_cents >= 0),
  completed_at timestamptz
);
create table public.wallet_activity (
  id bigint generated always as identity primary key,
  child_id uuid not null references public.children(id),
  actor_id uuid not null references auth.users(id),
  kind text not null,
  wallet_delta_cents bigint not null,
  goal_id uuid references public.goals(id),
  loan_id uuid references public.loans(id),
  chore_id uuid references public.chores(id),
  created_at timestamptz not null default now()
);
create table public.operation_receipts (
  actor_id uuid not null references auth.users(id),
  request_id uuid not null,
  request jsonb not null,
  result jsonb not null,
  primary key (actor_id, request_id)
);

alter table public.parents enable row level security;
alter table public.children enable row level security;
alter table public.goals enable row level security;
alter table public.loans enable row level security;
alter table public.chores enable row level security;
alter table public.wallet_activity enable row level security;
alter table public.operation_receipts enable row level security;
revoke all on public.parents, public.children, public.goals, public.loans, public.chores, public.wallet_activity, public.operation_receipts from anon, authenticated;
grant select on public.parents, public.children, public.goals, public.loans, public.chores, public.wallet_activity to authenticated;
create policy own_parent on public.parents for select to authenticated using (id = (select auth.uid()));
create policy family_child on public.children for select to authenticated using (id = (select auth.uid()) or parent_id = (select auth.uid()));
create policy family_goal on public.goals for select to authenticated using (exists (select 1 from public.children c where c.id = child_id));
create policy family_loan on public.loans for select to authenticated using (exists (select 1 from public.children c where c.id = child_id));
create policy family_chore on public.chores for select to authenticated using (exists (select 1 from public.children c where c.id = child_id));
create policy family_activity on public.wallet_activity for select to authenticated using (exists (select 1 from public.children c where c.id = child_id));

create function public.register_parent() returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or exists (select 1 from public.children where id = auth.uid())
     or exists (select 1 from auth.users where id = auth.uid() and raw_app_meta_data->>'wallet_role' = 'child')
     or coalesce((select email from auth.users where id = auth.uid()), '') ilike '%@children.wallet.invalid' then
    raise exception 'parent account required' using errcode = '42501';
  end if;
  insert into public.parents(id) values (auth.uid()) on conflict do nothing;
end $$;
revoke all on function public.register_parent() from public, anon;
grant execute on function public.register_parent() to authenticated;

-- The identity service alone calls this after provisioning the Auth user.
create function public.link_child(p_parent uuid, p_child uuid, p_username text, p_name text) returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from auth.users where id = p_child and raw_app_meta_data->>'wallet_role' = 'child'
                 and email = p_username || '@children.wallet.invalid')
     or exists (select 1 from public.parents where id = p_child) then
    raise exception 'child identity required';
  end if;
  insert into public.children(id, parent_id, username, display_name) values (p_child, p_parent, p_username, p_name);
end $$;
revoke all on function public.link_child(uuid, uuid, text, text) from public, anon, authenticated;
grant execute on function public.link_child(uuid, uuid, text, text) to service_role;

-- Child usernames are login identifiers, so Auth email changes must not silently
-- sever the username-to-account mapping. Password updates remain supported.
create function public.protect_child_login() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if old.raw_app_meta_data->>'wallet_role' = 'child' and new.email is distinct from old.email then
    raise exception 'child login identifier cannot be changed';
  end if;
  return new;
end $$;
revoke all on function public.protect_child_login() from public, anon, authenticated;
create trigger protect_child_login before update of email on auth.users
for each row execute function public.protect_child_login();

-- All mutations serialize on the child's row. request_id is an idempotency key,
-- bound to both actor and complete request, including the operation and arguments.
create function public.wallet_command(request_id uuid, command jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  actor uuid := auth.uid(); c public.children%rowtype; g public.goals%rowtype;
  l public.loans%rowtype; h public.chores%rowtype; prior public.operation_receipts%rowtype;
  op text := command->>'op'; amount bigint; item uuid; delta bigint := 0;
  result jsonb := '{}'::jsonb; activity_kind text;
begin
  if actor is null or request_id is null or jsonb_typeof(command) <> 'object' then
    raise exception 'authenticated request and idempotency key required' using errcode = '42501';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(actor::text || request_id::text, 0));
  select * into prior from public.operation_receipts r where r.actor_id = actor and r.request_id = wallet_command.request_id;
  if found then
    if prior.request <> command then raise exception 'idempotency key reused with different request'; end if;
    return prior.result;
  end if;
  select * into c from public.children where id = (command->>'child_id')::uuid for update;
  if not found or (actor <> c.id and actor <> c.parent_id) then
    raise exception 'child not found or access denied' using errcode = '42501';
  end if;
  if op in ('deposit', 'withdraw', 'assign_loan', 'repay_loan', 'create_chore', 'complete_chore') then
    if actor <> c.parent_id then raise exception 'parent required' using errcode = '42501'; end if;
  elsif op in ('create_goal', 'edit_goal', 'remove_goal', 'save', 'unsave') then
    if actor <> c.id then raise exception 'child required' using errcode = '42501'; end if;
  else raise exception 'unknown command'; end if;
  if op in ('deposit', 'withdraw', 'assign_loan', 'repay_loan', 'save', 'unsave') then
    amount := (command->>'amount_cents')::bigint;
    if amount is null or amount <= 0 then raise exception 'amount must be positive'; end if;
  end if;
  if op in ('save', 'unsave', 'edit_goal', 'remove_goal') then
    select * into g from public.goals where id = (command->>'goal_id')::uuid and child_id = c.id and removed_at is null for update;
    if not found then raise exception 'goal not found'; end if;
  end if;
  if op = 'deposit' then delta := amount; activity_kind := op;
  elsif op = 'withdraw' then
    if amount > c.balance_cents then raise exception 'insufficient available balance; consider discussing a parent-assigned loan'; end if;
    delta := -amount; activity_kind := op;
  elsif op = 'create_goal' then
    insert into public.goals(child_id, name, target_cents) values (c.id, command->>'name', (command->>'target_cents')::bigint) returning id into item;
    result := jsonb_build_object('goal_id', item);
  elsif op = 'edit_goal' then
    update public.goals set name = command->>'name', target_cents = (command->>'target_cents')::bigint where id = g.id;
  elsif op = 'remove_goal' then
    update public.goals set saved_cents = 0, removed_at = now() where id = g.id;
    delta := g.saved_cents; activity_kind := op;
  elsif op = 'save' then
    if amount > c.balance_cents then raise exception 'insufficient available balance'; end if;
    update public.goals set saved_cents = saved_cents + amount where id = g.id;
    delta := -amount; activity_kind := op;
  elsif op = 'unsave' then
    if amount > g.saved_cents then raise exception 'insufficient goal balance'; end if;
    update public.goals set saved_cents = saved_cents - amount where id = g.id;
    delta := amount; activity_kind := op;
  elsif op = 'assign_loan' then
    insert into public.loans(child_id, principal_cents, remaining_cents, interest_rate) values (c.id, amount, amount, (command->>'interest_rate')::numeric) returning * into l;
    delta := amount; activity_kind := op; result := jsonb_build_object('loan_id', l.id);
  elsif op = 'repay_loan' then
    select * into l from public.loans where child_id = c.id and paid_at is null for update;
    if not found then raise exception 'active loan not found'; end if;
    if amount > c.balance_cents or amount > l.remaining_cents then raise exception 'repayment exceeds available balance or remaining debt'; end if;
    update public.loans set remaining_cents = remaining_cents - amount, paid_at = case when remaining_cents = amount then now() else null end where id = l.id;
    delta := -amount; activity_kind := op;
  elsif op = 'create_chore' then
    insert into public.chores(child_id, name, reward_cents) values (c.id, command->>'name', (command->>'reward_cents')::bigint) returning id into item;
    result := jsonb_build_object('chore_id', item);
  elsif op = 'complete_chore' then
    select * into h from public.chores where id = (command->>'chore_id')::uuid and child_id = c.id for update;
    if not found or h.completed_at is not null then raise exception 'incomplete chore not found'; end if;
    update public.chores set completed_at = now() where id = h.id;
    if h.reward_cents > 0 then delta := h.reward_cents; activity_kind := op; end if;
  end if;
  if activity_kind is not null then
    update public.children set balance_cents = balance_cents + delta where id = c.id;
    insert into public.wallet_activity(child_id, actor_id, kind, wallet_delta_cents, goal_id, loan_id, chore_id)
      values (c.id, actor, activity_kind, delta, g.id, l.id, h.id);
  end if;
  insert into public.operation_receipts(actor_id, request_id, request, result) values (actor, request_id, command, result);
  return result;
end $$;
revoke all on function public.wallet_command(uuid, jsonb) from public, anon;
grant execute on function public.wallet_command(uuid, jsonb) to authenticated;
