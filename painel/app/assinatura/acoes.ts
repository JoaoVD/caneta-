"use server";

import { redirect } from "next/navigation";
import { abrirCheckout, cancelarRenovacao } from "../../dados/checkout-abacatepay";
import { clienteServidor } from "../../dados/supabase";

export async function entrarParaAssinar(dados: FormData) {
  const cliente = await clienteServidor();
  const { error } = await cliente.auth.signInWithPassword({
    email: String(dados.get("email") ?? "").trim(),
    password: String(dados.get("senha") ?? ""),
  });
  redirect(error ? "/assinatura?resultado=login" : "/assinatura");
}

export async function sairDaAssinatura() {
  await (await clienteServidor()).auth.signOut({ scope: "local" });
  redirect("/assinatura");
}

async function titular() {
  const { data, error } = await (await clienteServidor()).auth.getClaims();
  if (error || !data?.claims.sub) redirect("/assinatura?resultado=login");
  return data.claims.sub;
}

export async function assinar(dados: FormData) {
  const usuario = await titular();
  const resposta = await abrirCheckout(usuario, dados.get("plano"));
  const corpo = await resposta.json() as { url?: string };
  if (resposta.ok && corpo.url) redirect(corpo.url);
  redirect("/assinatura?resultado=checkout");
}

export async function pararRenovacao() {
  const resposta = await cancelarRenovacao(await titular());
  redirect(`/assinatura?resultado=${resposta.ok ? "cancelada" : "cancelamento"}`);
}
