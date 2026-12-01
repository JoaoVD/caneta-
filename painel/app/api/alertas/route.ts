import { createClient } from "@supabase/supabase-js";
import { cronAutorizado } from "../../../dados/cron";

export const dynamic = "force-dynamic";

type Resumo = { medico_id: string; email: string; dia: string };

export async function GET(pedido: Request) {
  if (!cronAutorizado(pedido)) {
    return new Response(null, { status: 401 });
  }
  const { SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, RESEND_API_KEY, ALERTAS_DE, PAINEL_URL } = process.env;
  if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY || !RESEND_API_KEY || !ALERTAS_DE || !PAINEL_URL) {
    return new Response(null, { status: 503 });
  }

  const cliente = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, {
    auth: { autoRefreshToken: false, persistSession: false },
  });
  const { error: erroGeracao } = await cliente.rpc("gerar_alertas");
  if (erroGeracao) return new Response(null, { status: 503 });
  const { data, error } = await cliente.rpc("resumos_alertas_pendentes");
  if (error) return new Response(null, { status: 503 });
  let enviados = 0;
  let falhas = 0;
  for (const resumo of (data ?? []) as Resumo[]) {
    try {
      const resposta = await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${RESEND_API_KEY}`,
          "Content-Type": "application/json",
          "Idempotency-Key": `caneta-alertas/${resumo.medico_id}/${resumo.dia}`,
        },
        signal: AbortSignal.timeout(10_000),
        body: JSON.stringify({
          from: ALERTAS_DE,
          to: [resumo.email],
          subject: "Você tem alertas no Caneta+",
          text: `Entre no painel médico para revisar os alertas disponíveis.\n\n${new URL("/", PAINEL_URL)}`,
        }),
      });
      if (!resposta.ok) {
        falhas++;
        continue;
      }
      const { error: erro } = await cliente.rpc("registrar_resumo_alertas_enviado", {
        p_medico: resumo.medico_id, p_dia: resumo.dia,
      });
      if (erro) falhas++;
      else enviados++;
    } catch {
      falhas++;
    }
  }
  return Response.json({ enviados, falhas }, { status: falhas ? 503 : 200 });
}
