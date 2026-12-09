"use server";

import { redirect } from "next/navigation";
import { clienteServidor } from "../dados/supabase";

const campo = (form: FormData, nome: string) => String(form.get(nome) ?? "").trim();

export async function entrar(form: FormData) {
  const cliente = await clienteServidor();
  const { error } = await cliente.auth.signInWithPassword({
    email: campo(form, "email"),
    password: String(form.get("senha") ?? ""),
  });
  if (error) redirect("/entrar?erro=1");
  redirect("/");
}

export async function sair() {
  const cliente = await clienteServidor();
  await cliente.auth.signOut({ scope: "local" });
  redirect("/entrar");
}
