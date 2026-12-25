// Real local Supabase/Auth/Edge integration. Never point this at a hosted project.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';

const { SUPABASE_URL: base, SUPABASE_ANON_KEY: anon, SUPABASE_SERVICE_ROLE_KEY: service } = process.env;
if (!base || !anon || !service || !['127.0.0.1', 'localhost', '::1'].includes(new URL(base).hostname)) {
  throw new Error('Set local-only SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY');
}
const suffix = randomUUID().replaceAll('-', '').slice(0, 12);
const password = `Synthetic-${randomUUID()}`;
async function call(path, { token, key = anon, body, method = body === undefined ? 'GET' : 'POST', ok = true } = {}) {
  const response = await fetch(`${base}${path}`, {
    method, headers: { apikey: key, authorization: `Bearer ${token ?? key}`, 'content-type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const raw = await response.text();
  let data; try { data = JSON.parse(raw); } catch { data = raw; }
  if (ok) assert.ok(response.ok, `${method} ${path}: ${response.status} ${raw}`);
  else assert.ok(!response.ok, `${method} ${path} unexpectedly succeeded`);
  return data;
}
async function parent(n) {
  const email = `parent${n}-${suffix}@example.invalid`;
  await call('/auth/v1/admin/users', { key: service, body: { email, password, email_confirm: true } });
  const session = await call('/auth/v1/token?grant_type=password', { body: { email, password } });
  await call('/rest/v1/rpc/register_parent', { token: session.access_token, body: {} });
  return session.access_token;
}
async function child(parentToken, name) {
  const username = `${name}_${suffix}`;
  const created = await call('/functions/v1/child-account', { token: parentToken, body: { action: 'create', username, name, password } });
  const login = await call('/auth/v1/token?grant_type=password', { body: { email: `${username}@children.wallet.invalid`, password } });
  return { id: created.child_id, token: login.access_token };
}
async function command(token, id, op, args = {}, request_id = randomUUID(), ok = true) {
  return call('/rest/v1/rpc/wallet_command', { token, body: { request_id, command: { op, child_id: id, ...args } }, ok });
}
async function rows(token, table, filter = '') { return call(`/rest/v1/${table}?select=*${filter}`, { token }); }

const p = await parent(1), otherParent = await parent(2);
const a = await child(p, 'alpha'), b = await child(p, 'bravo'), c = await child(otherParent, 'charlie');
assert.equal((await rows(p, 'children')).length, 2);
assert.deepEqual((await rows(b.token, 'children')).map(x => x.id), [b.id]);
await command(a.token, a.id, 'deposit', { amount_cents: 1 }, randomUUID(), false);
await call('/rest/v1/rpc/register_parent', { token: a.token, body: {}, ok: false });
await call(`/rest/v1/children?id=eq.${a.id}`, { token: a.token, method: 'PATCH', body: { balance_cents: 100000 }, ok: false });
await command(otherParent, a.id, 'deposit', { amount_cents: 1 }, randomUUID(), false);
await call('/functions/v1/child-account', { token: otherParent, body: { action: 'reset_password', child_id: a.id, password }, ok: false });
const key = randomUUID();
await Promise.all(Array.from({ length: 5 }, () => command(p, a.id, 'deposit', { amount_cents: 1000 }, key)));
assert.equal((await rows(a.token, 'children'))[0].balance_cents, 1000);
const goal = (await command(a.token, a.id, 'create_goal', { name: 'Bike', target_cents: 500 })).goal_id;
await command(a.token, a.id, 'save', { goal_id: goal, amount_cents: 500 });
assert.equal((await rows(a.token, 'children'))[0].balance_cents, 500);
assert.equal((await rows(p, 'goals'))[0].saved_cents, 500);
await command(a.token, a.id, 'edit_goal', { goal_id: goal, name: 'Bike renamed', target_cents: 400 });
assert.ok((await rows(a.token, 'goals'))[0].saved_cents >= (await rows(a.token, 'goals'))[0].target_cents);
await command(p, a.id, 'edit_goal', { goal_id: goal, name: 'Parent edit', target_cents: 1 }, randomUUID(), false);
assert.equal((await rows(b.token, 'goals')).length, 0);
await command(p, a.id, 'withdraw', { amount_cents: 800 }, randomUUID(), false);
await command(a.token, a.id, 'save', { goal_id: goal, amount_cents: 501 }, randomUUID(), false);
assert.equal((await rows(a.token, 'children'))[0].balance_cents, 500);
const loan = (await command(p, a.id, 'assign_loan', { amount_cents: 800, interest_rate: 10 })).loan_id;
await command(p, a.id, 'assign_loan', { amount_cents: 1, interest_rate: 0 }, randomUUID(), false);
await command(p, a.id, 'repay_loan', { amount_cents: 801 }, randomUUID(), false);
assert.equal((await rows(a.token, 'loans'))[0].remaining_cents, 800);
await command(p, a.id, 'withdraw', { amount_cents: 100 });
await command(p, a.id, 'repay_loan', { amount_cents: 300 });
await command(p, a.id, 'repay_loan', { amount_cents: 500 });
const paid = (await rows(a.token, 'loans', `&id=eq.${loan}`))[0];
assert.equal(paid.remaining_cents, 0); assert.ok(paid.paid_at);
await command(p, a.id, 'assign_loan', { amount_cents: 100, interest_rate: 0 });
await command(a.token, a.id, 'unsave', { goal_id: goal, amount_cents: 200 });
await command(a.token, a.id, 'remove_goal', { goal_id: goal });
assert.equal((await rows(a.token, 'wallet_activity')).filter(x => x.kind === 'remove_goal')[0].wallet_delta_cents, 300);
const chore = (await command(p, a.id, 'create_chore', { name: 'Dishes', reward_cents: 200 })).chore_id;
const completion = randomUUID();
await Promise.all(Array.from({ length: 5 }, () => command(p, a.id, 'complete_chore', { chore_id: chore }, completion)));
assert.equal((await rows(a.token, 'wallet_activity')).filter(x => x.chore_id === chore).length, 1);
await command(p, a.id, 'complete_chore', { chore_id: chore }, randomUUID(), false);
const zero = (await command(p, a.id, 'create_chore', { name: 'Read', reward_cents: 0 })).chore_id;
await command(p, a.id, 'complete_chore', { chore_id: zero });
assert.equal((await rows(a.token, 'wallet_activity')).filter(x => x.chore_id === zero).length, 0);
const replacement = `Synthetic-reset-${randomUUID()}`;
await call('/functions/v1/child-account', { token: p, body: { action: 'reset_password', child_id: a.id, password: replacement } });
await call('/auth/v1/token?grant_type=password', { body: { email: `alpha_${suffix}@children.wallet.invalid`, password: replacement } });
assert.equal((await rows(c.token, 'children')).length, 1);
await command(otherParent, c.id, 'deposit', { amount_cents: 100 });
const withdrawals = await Promise.allSettled([
  command(otherParent, c.id, 'withdraw', { amount_cents: 80 }),
  command(otherParent, c.id, 'withdraw', { amount_cents: 80 }),
]);
assert.equal(withdrawals.filter(x => x.status === 'fulfilled').length, 1);
assert.equal((await rows(c.token, 'children'))[0].balance_cents, 20);
console.log('Local Supabase API story and authorization checks passed; synthetic accounts remain in the isolated project.');
