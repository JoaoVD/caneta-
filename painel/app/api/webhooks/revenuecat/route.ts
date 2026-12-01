import { timingSafeEqual } from "node:crypto";
import { uuidValido } from "../../../../dados/pacientes";
import { sincronizarLoja } from "../../../../dados/revenuecat";

export async function POST(pedido: Request) {
  const segredo = process.env.REVENUECAT_WEBHOOK_SECRET;
  if (!segredo) return new Response(null, { status: 503 });
  const esperado = Buffer.from(`Bearer ${segredo}`);
  const recebido = Buffer.from(pedido.headers.get("authorization") ?? "");
  if (recebido.length !== esperado.length || !timingSafeEqual(recebido, esperado)) {
    return new Response(null, { status: 401 });
  }

  let evento: { type?: string; environment?: string; app_user_id?: unknown; transferred_from?: unknown[]; transferred_to?: unknown[] } | undefined;
  try {
    evento = (await pedido.json())?.event;
  } catch {
    return new Response(null, { status: 400 });
  }
  if (!evento || typeof evento.type !== "string") return new Response(null, { status: 400 });
  const ambiente = process.env.REVENUECAT_AMBIENTE === "sandbox" ? "SANDBOX" : "PRODUCTION";
  if (evento.type === "TEST" || (evento.environment && evento.environment !== ambiente)) {
    return new Response(null, { status: 204 });
  }
  const ids = new Set([
    evento.app_user_id,
    ...(Array.isArray(evento.transferred_from) ? evento.transferred_from : []),
    ...(Array.isArray(evento.transferred_to) ? evento.transferred_to : []),
  ].filter((id): id is string => typeof id === "string" && uuidValido(id)));
  try {
    await Promise.all([...ids].map(sincronizarLoja));
    return new Response(null, { status: 204 });
  } catch {
    return new Response(null, { status: 503 });
  }
}
