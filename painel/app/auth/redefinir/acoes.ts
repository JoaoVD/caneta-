"use server";

import { createClient } from "@supabase/supabase-js";
import { redirect } from "next/navigation";
import { configuracao } from "../../../dados/supabase";

export async function redefinirSenha(dados: FormData) {
  const token = dados.get("token");
  const senha = dados.get("senha");
  if (typeof token !== "string" || !/^[a-zA-Z0-9_-]{16,256}$/.test(token)) {
    redirect("/auth/redefinir?resultado=expirado");
  }
  if (typeof senha !== "string" || senha.length < 8 || senha.length > 128 || senha !== dados.get("confirmacao")) {
    redirect(`/auth/redefinir?token_hash=${encodeURIComponent(token)}&resultado=senha`);
  }

  const { url, chave } = configuracao();
  const cliente = createClient(url, chave, {
    auth: { persistSession: false, autoRefreshToken: false, detectSessionInUrl: false },
  });
  const { error: erroToken } = await cliente.auth.verifyOtp({ token_hash: token, type: "recovery" });
  if (erroToken) redirect("/auth/redefinir?resultado=expirado");

  const { error: erroSenha } = await cliente.auth.updateUser({ password: senha });
  await cliente.auth.signOut({ scope: "global" });
  redirect(erroSenha ? "/auth/redefinir?resultado=falha" : "/auth/redefinir?resultado=pronto");
}
