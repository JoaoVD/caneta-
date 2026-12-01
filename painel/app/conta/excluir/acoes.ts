"use server";

import { redirect } from "next/navigation";
import { clienteServidor } from "../../../dados/supabase";

const pagina = "/conta/excluir";

export async function entrarParaExcluir(dados: FormData) {
  const cliente = await clienteServidor();
  const { error } = await cliente.auth.signInWithPassword({
    email: String(dados.get("email") ?? "").trim(),
    password: String(dados.get("senha") ?? ""),
  });
  redirect(error ? `${pagina}?resultado=login` : pagina);
}

export async function entrarComProvedor(dados: FormData) {
  const provedor = dados.get("provedor");
  const base = process.env.PAINEL_URL;
  if (!base || (provedor !== "apple" && provedor !== "google")) {
    redirect(`${pagina}?resultado=login`);
  }
  const cliente = await clienteServidor();
  const { data, error } = await cliente.auth.signInWithOAuth({
    provider: provedor,
    options: { redirectTo: new URL(`${pagina}/confirmar`, base).href },
  });
  if (error || !data.url) redirect(`${pagina}?resultado=login`);
  redirect(data.url);
}

export async function sairDaExclusao() {
  await (await clienteServidor()).auth.signOut({ scope: "local" });
  redirect(pagina);
}

export async function solicitarExclusao(dados: FormData) {
  const cliente = await clienteServidor();
  const confirmacao = dados.get("confirmacao");
  if (confirmacao !== "EXCLUIR") redirect(`${pagina}?resultado=confirmacao`);
  const { data, error: erroSessao } = await cliente.auth.getClaims();
  if (erroSessao || !data?.claims.sub || data.claims.sub !== dados.get("conta")) {
    redirect(`${pagina}?resultado=login`);
  }
  const { error } = await cliente.rpc("excluir_minha_conta", { p_confirmacao: confirmacao });
  if (error) redirect(`${pagina}?resultado=falha`);

  await cliente.auth.signOut({ scope: "global" });
  redirect(`${pagina}?resultado=solicitada`);
}
