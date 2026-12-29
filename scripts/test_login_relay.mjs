// node --experimental-strip-types scripts/test_login_relay.mjs
import assert from "node:assert/strict";
let handler; const env = { SUPABASE_URL: "https://db.test", SUPABASE_SERVICE_ROLE_KEY: "eyJtest" };
globalThis.Deno = { env: { get: (k) => env[k] }, serve: (h) => { handler = h; } };
let rows = []; let down = false;
globalThis.fetch = async (raw, init = {}) => {
  if (down) return new Response("", { status: 500 });
  const u = new URL(raw), q = u.searchParams, method = init.method ?? "GET";
  assert.equal(init.headers.authorization, "Bearer eyJtest");
  if (method === "GET") return Response.json(rows);
  if (method === "POST") {
    const r = JSON.parse(init.body);
    if (!rows.some((x) => x.request_id === r.request_id)) rows.push({ ...r, created_at: new Date() });
    return new Response(null, { status: 201 });
  }
  const [op, at] = [q.get("created_at").split(".")[0], new Date(q.get("created_at").replace(/^[a-z]+\./, ""))];
  const id = q.get("request_id")?.slice(3);
  const hit = (x) => (id ? x.request_id === id : true) && (op === "lt" ? x.created_at < at : x.created_at >= at);
  const out = rows.filter(hit); rows = rows.filter((x) => !hit(x));
  return Response.json(out);
};
await import("../supabase/functions/login-relay/index.ts");
const id = "0123456789abcdef0123456789abcdef", code = "0a1b2c3d-0a1b-2c3d-4e5f-0a1b2c3d4e5f";
const get = (p) => handler(new Request("https://f.test/login-relay" + p));
const poll = (request) => handler(new Request("https://f.test/login-relay", { method: "POST", body: JSON.stringify({ request }) }));
assert.deepEqual(await (await poll(id)).json(), { code: null });
const ok = await get(`/${id}?code=${code}`);
assert.equal(ok.status, 200);
const shown = await ok.text();
assert.match(shown, new RegExp(`编号 ${1000 + (0x01234567 % 9000)}`)); assert(!shown.includes(code));
await get(`/${id}?code=${"f".repeat(36)}`); // the first click wins
assert.deepEqual(await (await poll("f".repeat(32))).json(), { code: null });
assert.deepEqual(await (await poll(id)).json(), { code });
assert.deepEqual(await (await poll(id)).json(), { code: null }); // handed out once
await get(`/${id}?code=${code}`); rows[0].created_at = new Date(Date.now() - 11 * 60e3);
assert.deepEqual(await (await poll(id)).json(), { code: null }); // expired
for (const p of [`/${id}`, `/x?code=${code}`, `/${id}?code=a%20b`, ""]) assert.equal((await get(p)).status, 400);
assert.equal((await poll("eq.x&or=1")).status, 400);
rows = Array.from({ length: 500 }, () => ({ created_at: new Date() }));
assert.equal((await get(`/${id}?code=${code}`)).status, 503);
down = true; assert.equal((await poll(id)).status, 503); assert.equal((await get(`/${id}?code=${code}`)).status, 503);
console.log("login relay: ok");
