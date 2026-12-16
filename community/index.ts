// Public desktop gateway. All database rights stay on the server.
Deno.serve(async (req) => {
  const origin = req.headers.get("origin") || "";
  if (origin && !/^http:\/\/127\.0\.0\.1:\d+$/.test(origin))
    return new Response(null, { status: 403 });
  const headers = {
    "Access-Control-Allow-Origin": origin || "null",
    "Access-Control-Allow-Headers": "content-type, apikey",
    "Access-Control-Allow-Methods": "POST, OPTIONS",
    Vary: "Origin",
    "Cache-Control": "no-store",
  };
  if (req.method === "OPTIONS")
    return new Response(null, { status: 204, headers });
  const exit = (error: string, status = 400) =>
    Response.json({ error }, { headers, status });
  if (
    req.method !== "POST" ||
    Number(req.headers.get("content-length")) > 46000
  )
    return exit("Requête incorrecte.");
  try {
    const raw = await req.text();
    if (raw.length > 46000) return exit("Contenu trop volumineux.");
    const payload = JSON.parse(raw);
    if (!/^[a-f0-9]{64}$/.test(payload?.key)) return exit("Identité requise.");
    // Only the ingress IP header. Never accept a client-provided IP in JSON or X-Forwarded-For.
    const gateway_ip = req.headers.get("cf-connecting-ip") || "";
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const reply = await fetch(
      Deno.env.get("SUPABASE_URL") + "/rest/v1/rpc/vi_studio_gateway",
      {
        method: "POST",
        headers: {
          apikey: service,
          Authorization: "Bearer " + service,
          "content-type": "application/json",
        },
        body: JSON.stringify({ payload, gateway_ip }),
      },
    );
    if (!reply.ok) return exit("Service temporairement indisponible.", 503);
    const result = await reply.json();
    if (payload.op === "access") result.network = !!gateway_ip;
    return Response.json(result, { headers });
  } catch {
    return exit("Requête impossible.");
  }
});
