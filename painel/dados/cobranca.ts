import { createClient } from "@supabase/supabase-js";
import { configuracao } from "./supabase";

export function bancoCobranca() {
  const { url } = configuracao();
  const chave = process.env.SUPABASE_SERVICE_ROLE_KEY;
  if (!chave) throw new Error("Serviço de cobrança indisponível");
  return createClient(url, chave, { auth: { persistSession: false, autoRefreshToken: false } });
}

export async function usuarioDaCobranca(pedido: Request) {
  const jwt = pedido.headers.get("authorization")?.match(/^Bearer (\S+)$/i)?.[1];
  if (!jwt) return null;
  const { url, chave } = configuracao();
  const cliente = createClient(url, chave, { auth: { persistSession: false, autoRefreshToken: false } });
  const { data, error } = await cliente.auth.getUser(jwt);
  return error ? null : data.user;
}

export function respostaCobranca(corpo: object, status = 200) {
  return Response.json(corpo, { status, headers: { "Cache-Control": "private, no-store" } });
}
