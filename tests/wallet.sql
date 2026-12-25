-- Run after migrations against a disposable local database. All fixtures roll back.
begin;
create function pg_temp.check_result(ok boolean, message text) returns void language plpgsql as $$
begin if not coalesce(ok, false) then raise exception 'assertion failed: %', message; end if; end $$;
insert into auth.users(id, email) values
 ('10000000-0000-0000-0000-000000000001', 'parent@example.invalid'),
 ('10000000-0000-0000-0000-000000000002', 'other@example.invalid'),
 ('20000000-0000-0000-0000-000000000001', 'one@children.wallet.invalid'),
 ('20000000-0000-0000-0000-000000000002', 'two@children.wallet.invalid'),
 ('20000000-0000-0000-0000-000000000003', 'three@children.wallet.invalid'),
 ('20000000-0000-0000-0000-000000000004', 'changed@example.invalid');
update auth.users set raw_app_meta_data = '{"wallet_role":"child"}' where id = '20000000-0000-0000-0000-000000000004';
do $$ begin
  begin update auth.users set email = 'other@example.invalid' where id = '20000000-0000-0000-0000-000000000004'; raise exception 'child email unexpectedly changed';
  exception when raise_exception then if sqlerrm not like '%child login identifier cannot be changed%' then raise; end if; end;
end $$;
insert into public.parents values ('10000000-0000-0000-0000-000000000001'), ('10000000-0000-0000-0000-000000000002');
insert into public.children(id, parent_id, username, display_name) values
 ('20000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'one', 'One'),
 ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', 'two', 'Two'),
 ('20000000-0000-0000-0000-000000000003', '10000000-0000-0000-0000-000000000002', 'three', 'Three');
set local role authenticated;
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000004","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000004', true);
do $$ begin
  begin perform public.register_parent(); raise exception 'unlinked child became parent'; exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
select public.wallet_command('30000000-0000-0000-0000-000000000001', '{"op":"deposit","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":1000}');
select public.wallet_command('30000000-0000-0000-0000-000000000001', '{"op":"deposit","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":1000}');
select pg_temp.check_result((select balance_cents=1000 from public.children where username='one'), 'deposit retry must not double credit');
select pg_temp.check_result((select count(*)=2 from public.children), 'parent sees only own children');
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000001', true);
select public.wallet_command('30000000-0000-0000-0000-000000000002', '{"op":"create_goal","child_id":"20000000-0000-0000-0000-000000000001","name":"Bike","target_cents":1000}');
select public.wallet_command('30000000-0000-0000-0000-000000000003', jsonb_build_object('op','save','child_id','20000000-0000-0000-0000-000000000001','goal_id',(select id from public.goals),'amount_cents',500));
select pg_temp.check_result((select balance_cents=500 from public.children), 'available after saving');
select pg_temp.check_result((select saved_cents=500 from public.goals), 'goal pot after saving');
do $$ begin
  begin perform public.wallet_command(gen_random_uuid(), '{"op":"deposit","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":1}'); raise exception 'child deposit unexpectedly succeeded'; exception when insufficient_privilege then null; end;
  begin update public.children set balance_cents=9999; raise exception 'direct update unexpectedly succeeded'; exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000002","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000002', true);
select pg_temp.check_result((select count(*)=0 from public.goals), 'sibling cannot view goal');
do $$ begin
  begin perform public.wallet_command(gen_random_uuid(), '{"op":"create_goal","child_id":"20000000-0000-0000-0000-000000000001","name":"intrusion","target_cents":1}'); raise exception 'cross-child command unexpectedly succeeded'; exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claims', '{"sub":"10000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '10000000-0000-0000-0000-000000000001', true);
do $$ begin
  begin perform public.wallet_command(gen_random_uuid(), '{"op":"withdraw","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":800}'); raise exception 'excess withdrawal unexpectedly succeeded'; exception when raise_exception then if sqlerrm not like '%consider discussing%' then raise; end if; end;
  begin perform public.wallet_command('30000000-0000-0000-0000-000000000001', '{"op":"deposit","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":1}'); raise exception 'mismatched retry unexpectedly succeeded'; exception when raise_exception then if sqlerrm not like '%idempotency key reused%' then raise; end if; end;
end $$;
select pg_temp.check_result((select balance_cents=500 from public.children where username='one'), 'rejected withdrawal unchanged');
select public.wallet_command('30000000-0000-0000-0000-000000000004', '{"op":"assign_loan","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":800,"interest_rate":10}');
select public.wallet_command('30000000-0000-0000-0000-000000000005', '{"op":"repay_loan","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":300}');
select pg_temp.check_result((select remaining_cents=500 and paid_at is null from public.loans), 'partial principal repayment');
select public.wallet_command('30000000-0000-0000-0000-000000000006', '{"op":"repay_loan","child_id":"20000000-0000-0000-0000-000000000001","amount_cents":500}');
select pg_temp.check_result((select remaining_cents=0 and paid_at is not null from public.loans), 'loan paid off');
select set_config('request.jwt.claims', '{"sub":"20000000-0000-0000-0000-000000000001","role":"authenticated"}', true);
select set_config('request.jwt.claim.sub', '20000000-0000-0000-0000-000000000001', true);
select public.wallet_command('30000000-0000-0000-0000-000000000007', jsonb_build_object('op','remove_goal','child_id','20000000-0000-0000-0000-000000000001','goal_id',(select id from public.goals)));
select pg_temp.check_result((select balance_cents=1000 from public.children), 'removed goal funds returned');
select pg_temp.check_result((select count(*)=1 from public.wallet_activity where kind='remove_goal' and wallet_delta_cents=500), 'goal return visible');
rollback;
