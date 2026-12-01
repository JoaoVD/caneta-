import { createClient } from "@supabase/supabase-js";
import { cronAutorizado } from "../../../dados/cron";

export const dynamic = "force-dynamic";

export async function GET(pedido: Request) {
  if (!cronAutorizado(pedido)) return new Response(null, { status: 401 });

  const { SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY } = process.env;
  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) return new Response(null, { status: 503 });
  const cliente = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data, error } = await cliente.from("exclusoes_pendentes")
    .select("usuario_id").order("solicitado_em").limit(25);
  if (error) return new Response(null, { status: 503 });

  let concluidas = 0;
  for (const { usuario_id } of data) {
    try {
      const { error: erroAuth } = await cliente.auth.admin.deleteUser(usuario_id);
      if (erroAuth && erroAuth.code !== "user_not_found" && erroAuth.status !== 404) continue;

      const { error: erroFila } = await cliente.from("exclusoes_pendentes")
        .delete().eq("usuario_id", usuario_id);
      if (!erroFila) concluidas++;
    } catch {
      // A fila permanece disponível para a próxima execução.
    }
  }
  const pendentes = data.length - concluidas;
  return Response.json({ concluidas, pendentes }, {
    status: pendentes ? 503 : 200,
    headers: { "Cache-Control": "private, no-store" },
  });
}
