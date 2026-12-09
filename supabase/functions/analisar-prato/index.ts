// Edge Function `analisar-prato`: recebe a foto do prato (base64), analisa
// com o Gemini na Vertex AI e devolve os itens com a proteína pela TACO.
// Configuração (secrets das Edge Functions):
//   GOOGLE_SERVICE_ACCOUNT  JSON da conta de serviço com "Vertex AI User"
//   GOOGLE_PROJECT_ID       projeto do Google Cloud
//   GOOGLE_LOCATION         região da Vertex AI (padrão southamerica-east1)
//   GEMINI_MODELO           modelo (padrão gemini-3.8-flash)
// SUPABASE_URL e SUPABASE_ANON_KEY já vêm do ambiente do Supabase.

import { reconhecedorVertex, tokenDoGoogle } from "./google.ts";
import { bancoPostgrest, criarServico } from "./servico.ts";

function exigir(nome: string): string {
  const valor = Deno.env.get(nome);
  if (!valor) throw new Error(`configuração ausente: ${nome}`);
  return valor;
}

// O token do Google vale 1 hora; renova 5 minutos antes.
let tokenGuardado: { valor: string; ate: number } | null = null;
async function token(): Promise<string> {
  if (tokenGuardado && tokenGuardado.ate > Date.now()) return tokenGuardado.valor;
  const valor = await tokenDoGoogle(exigir("GOOGLE_SERVICE_ACCOUNT"));
  tokenGuardado = { valor, ate: Date.now() + 55 * 60 * 1000 };
  return valor;
}

const servico = criarServico({
  banco: bancoPostgrest({
    url: exigir("SUPABASE_URL"),
    chavePublica: exigir("SUPABASE_ANON_KEY"),
  }),
  reconhecer: reconhecedorVertex({
    projeto: exigir("GOOGLE_PROJECT_ID"),
    local: Deno.env.get("GOOGLE_LOCATION") ?? "southamerica-east1",
    modelo: Deno.env.get("GEMINI_MODELO") ?? "gemini-3.8-flash",
    token,
  }),
});

Deno.serve(servico);
