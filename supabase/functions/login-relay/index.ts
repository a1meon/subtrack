// SubTrack sign-in relay. Deploy with "Verify JWT" OFF: the link is opened by
// a plain phone browser.
//
//   GET  /login-relay/<request id>?code=<PKCE code>   opened from the email
//   POST /login-relay  {"request": "<request id>"}    polled by the Mac
//
// The code is useless without the PKCE verifier, which never leaves the Mac
// that requested the email. Never log request URLs or codes here.

const TTL_MS = 10 * 60 * 1000;
const MAX_ROWS = 500;
const REQUEST = /^[0-9a-f]{32}$/;
const CODE = /^[0-9a-zA-Z-]{16,128}$/;

const env = (name: string): string => Deno.env.get(name) ?? "";

function serviceKey(): string {
  try {
    const keys = JSON.parse(env("SUPABASE_SECRET_KEYS"));
    if (typeof keys?.default === "string") return keys.default;
  } catch {
    // Not set on projects that still use the service role key.
  }
  return env("SUPABASE_SERVICE_ROLE_KEY");
}

function table(query: string, init: RequestInit = {}): Promise<Response> {
  const key = serviceKey();
  const headers: Record<string, string> = {
    apikey: key,
    "content-type": "application/json",
    ...(init.headers as Record<string, string>),
  };
  // New secret keys are not JWTs and go in `apikey` only.
  if (key.startsWith("eyJ")) headers.authorization = `Bearer ${key}`;
  return fetch(`${env("SUPABASE_URL")}/rest/v1/login_relay${query}`, {
    ...init,
    headers,
  });
}

// Same number as LoginRelayRequest.number in the app.
const number = (request: string): string =>
  String(1000 + (parseInt(request.slice(0, 8), 16) % 9000));

const text = (body: string, status = 200): Response =>
  new Response(body, {
    status,
    headers: {
      "content-type": "text/plain; charset=utf-8",
      "cache-control": "no-store",
      "referrer-policy": "no-referrer",
      "x-content-type-options": "nosniff",
    },
  });

const json = (body: unknown, status = 200): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", "cache-control": "no-store" },
  });

const cutoff = (): string =>
  encodeURIComponent(new Date(Date.now() - TTL_MS).toISOString());

async function confirm(url: URL): Promise<Response> {
  const request = url.pathname.split("/").filter(Boolean).pop() ?? "";
  const code = url.searchParams.get("code") ?? "";
  // Supabase reports an expired link in the fragment, which never gets here.
  if (!REQUEST.test(request) || !CODE.test(code)) {
    return text(
      "这个登录链接已失效或已被用过。\n\n请回到 Mac 上的 SubTrack 重新发送登录邮件，并点最新一封。",
      400,
    );
  }
  await table(`?created_at=lt.${cutoff()}`, { method: "DELETE" });
  const rows = await table(`?select=request_id&limit=${MAX_ROWS}`);
  if (!rows.ok) throw new Error("relay storage unavailable");
  if ((await rows.json()).length >= MAX_ROWS) {
    return text("登录请求过多，请稍后重新发送登录邮件。", 503);
  }
  // The first click wins; a repeated one changes nothing.
  const saved = await table("", {
    method: "POST",
    headers: { prefer: "resolution=ignore-duplicates,return=minimal" },
    body: JSON.stringify({ request_id: request, auth_code: code }),
  });
  if (!saved.ok) throw new Error("relay storage unavailable");
  return text(
    `已确认，请回到 Mac 上的 SubTrack。\n\n编号 ${number(request)}\n\n` +
      "Mac 会在几秒内自动登录。如果 Mac 上的编号与此不同，或者这次登录不是你发起的，" +
      "说明有人在用你的邮箱登录，请不要再点这类邮件。",
  );
}

async function collect(req: Request): Promise<Response> {
  const body = await req.json().catch(() => null);
  const request = body?.request;
  if (typeof request !== "string" || !REQUEST.test(request)) {
    return json({ error: "invalid_request" }, 400);
  }
  // Delete and return in one statement, so a code is handed out once.
  const taken = await table(
    `?request_id=eq.${request}&created_at=gte.${cutoff()}&select=auth_code`,
    { method: "DELETE", headers: { prefer: "return=representation" } },
  );
  if (!taken.ok) throw new Error("relay storage unavailable");
  const row = (await taken.json())[0];
  return json({ code: row?.auth_code ?? null });
}

Deno.serve(async (req: Request) => {
  try {
    if (req.method === "GET") return await confirm(new URL(req.url));
    if (req.method === "POST") return await collect(req);
    return text("", 405);
  } catch {
    return req.method === "POST"
      ? json({ error: "unavailable" }, 503)
      : text("暂时无法完成登录，请稍后重新发送登录邮件。", 503);
  }
});
