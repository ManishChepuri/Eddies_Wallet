// Local simulator only. The service key must remain on the server.
// Supabase verifies the caller's token; we also resolve it with Auth before use.
const url = Deno.env.get("SUPABASE_URL");
const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store" },
  });

Deno.serve(async (request) => {
  if (request.method !== "POST") return json({ error: "Method not allowed" }, 405);
  if (!url || !anonKey || !serviceKey) return json({ error: "Server configuration missing" }, 500);
  const authorization = request.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) return json({ error: "Authentication required" }, 401);

  try {
    const userResponse = await fetch(`${url}/auth/v1/user`, {
      headers: { apikey: anonKey, authorization },
    });
    if (!userResponse.ok) return json({ error: "Authentication required" }, 401);
    const user = await userResponse.json();
    const parentResponse = await fetch(`${url}/rest/v1/parents?id=eq.${encodeURIComponent(user.id)}&select=id`, {
      headers: { apikey: anonKey, authorization },
    });
    if (!parentResponse.ok) throw new Error("Could not verify parent");
    if ((await parentResponse.json()).length !== 1) return json({ error: "Parent account required" }, 403);

    const input = await request.json();
    if (typeof input.password !== "string" || input.password.length < 6 || input.password.length > 72) {
      return json({ error: "Password must contain 6 to 72 characters" }, 400);
    }
    const adminHeaders = {
      apikey: serviceKey,
      authorization: `Bearer ${serviceKey}`,
      "content-type": "application/json",
    };
    if (input.action === "create") {
      if (typeof input.username !== "string" || !/^[a-z0-9_]{3,32}$/.test(input.username) ||
          typeof input.name !== "string" || input.name.trim().length < 1 || input.name.trim().length > 100) {
        return json({ error: "Invalid username or name" }, 400);
      }
      // Usernames are globally unique within this local simulator.
      const email = `${input.username}@children.wallet.invalid`;
      const created = await fetch(`${url}/auth/v1/admin/users`, {
        method: "POST", headers: adminHeaders,
        body: JSON.stringify({ email, password: input.password, email_confirm: true, app_metadata: { wallet_role: "child" } }),
      });
      if (!created.ok) return json({ error: "Could not create child account; username may already be in use" }, 409);
      const child = await created.json();
      let linked = false;
      try {
        const link = await fetch(`${url}/rest/v1/rpc/link_child`, {
          method: "POST", headers: adminHeaders,
          body: JSON.stringify({ p_parent: user.id, p_child: child.id, p_username: input.username, p_name: input.name.trim() }),
        });
        linked = link.ok;
      } finally {
        if (!linked) {
          // A failed or interrupted association must not leave a usable login.
          try {
            const removed = await fetch(`${url}/auth/v1/admin/users/${encodeURIComponent(child.id)}`, {
              method: "DELETE", headers: adminHeaders,
            });
            if (!removed.ok) console.error("Failed to clean up unlinked synthetic account", child.id);
          } catch {
            console.error("Failed to clean up unlinked synthetic account", child.id);
          }
        }
      }
      if (!linked) return json({ error: "Could not link child account" }, 500);
      return json({ child_id: child.id }, 201);
    }
    if (input.action === "reset_password") {
      if (typeof input.child_id !== "string" || !/^[0-9a-f-]{36}$/i.test(input.child_id)) {
        return json({ error: "Invalid child ID" }, 400);
      }
      // RLS plus parent_id prevent resetting another parent's child or oneself.
      const childResponse = await fetch(`${url}/rest/v1/children?id=eq.${encodeURIComponent(input.child_id)}&parent_id=eq.${encodeURIComponent(user.id)}&select=id`, {
        headers: { apikey: anonKey, authorization },
      });
      if (!childResponse.ok) throw new Error("Could not verify child");
      if ((await childResponse.json()).length !== 1) return json({ error: "Child not found" }, 404);
      const updated = await fetch(`${url}/auth/v1/admin/users/${encodeURIComponent(input.child_id)}`, {
        method: "PUT", headers: adminHeaders, body: JSON.stringify({ password: input.password }),
      });
      if (!updated.ok) throw new Error("Could not reset password");
      return json({ ok: true });
    }
    return json({ error: "Unknown action" }, 400);
  } catch {
    return json({ error: "Request failed" }, 500);
  }
});
