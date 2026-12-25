// Unit checks only. These mocked requests do not replace tests/api.mjs.
import { test } from 'node:test';
import assert from 'node:assert/strict';

let handler;
globalThis.Deno = {
  env: { get: name => ({ SUPABASE_URL: 'http://local', SUPABASE_ANON_KEY: 'anon', SUPABASE_SERVICE_ROLE_KEY: 'service-secret' })[name] },
  serve: fn => { handler = fn; },
};
await import('../supabase/functions/child-account/index.ts');
const reply = (value, status = 200) => new Response(JSON.stringify(value), { status });
const invoke = (body, authorization = 'Bearer caller') => handler(new Request('http://local/function', {
  method: 'POST', headers: { authorization, 'content-type': 'application/json' }, body: JSON.stringify(body),
}));
const good = { action: 'create', username: 'synth_child', name: 'Synthetic', password: 'synthetic-password' };

test('rejects a caller who is not a parent before making admin requests', async () => {
  const calls = [];
  globalThis.fetch = async url => {
    calls.push(url);
    return url.endsWith('/auth/v1/user') ? reply({ id: 'parent' }) : reply([]);
  };
  const result = await invoke(good);
  assert.equal(result.status, 403);
  assert.equal(calls.length, 2);
});

test('marks child identity before linking and does not return secrets', async () => {
  const calls = [];
  globalThis.fetch = async (url, init = {}) => {
    calls.push({ url, init });
    if (url.endsWith('/auth/v1/user')) return reply({ id: 'parent' });
    if (url.includes('/rest/v1/parents?')) return reply([{ id: 'parent' }]);
    if (url.endsWith('/auth/v1/admin/users')) return reply({ id: 'child' });
    if (url.endsWith('/rest/v1/rpc/link_child')) return reply(null);
    throw new Error('unexpected request');
  };
  const result = await invoke(good);
  assert.equal(result.status, 201);
  assert.deepEqual(await result.json(), { child_id: 'child' });
  const created = calls.find(c => c.url.endsWith('/auth/v1/admin/users'));
  assert.equal(JSON.parse(created.init.body).app_metadata.wallet_role, 'child');
  assert.equal(JSON.parse(created.init.body).email, 'synth_child@children.wallet.invalid');
  const link = calls.find(c => c.url.endsWith('/rest/v1/rpc/link_child'));
  assert.equal(JSON.parse(link.init.body).p_parent, 'parent');
});

test('failed linking attempts to remove the unlinked account', async () => {
  const calls = [];
  globalThis.fetch = async (url, init = {}) => {
    calls.push({ url, init });
    if (url.endsWith('/auth/v1/user')) return reply({ id: 'parent' });
    if (url.includes('/rest/v1/parents?')) return reply([{ id: 'parent' }]);
    if (url.endsWith('/auth/v1/admin/users')) return reply({ id: 'child' });
    if (url.endsWith('/rest/v1/rpc/link_child')) return reply({ error: 'failure' }, 500);
    if (url.endsWith('/auth/v1/admin/users/child') && init.method === 'DELETE') return reply({});
    throw new Error('unexpected request');
  };
  assert.equal((await invoke(good)).status, 500);
  assert.ok(calls.some(c => c.url.endsWith('/auth/v1/admin/users/child') && c.init.method === 'DELETE'));
});

test('reset does not call admin API when child is not associated', async () => {
  const calls = [];
  globalThis.fetch = async url => {
    calls.push(url);
    if (url.endsWith('/auth/v1/user')) return reply({ id: 'parent' });
    if (url.includes('/rest/v1/parents?')) return reply([{ id: 'parent' }]);
    if (url.includes('/rest/v1/children?')) return reply([]);
    throw new Error('unexpected request');
  };
  const result = await invoke({ action: 'reset_password', child_id: '20000000-0000-0000-0000-000000000001', password: 'synthetic-password' });
  assert.equal(result.status, 404);
  assert.equal(calls.length, 3);
});
