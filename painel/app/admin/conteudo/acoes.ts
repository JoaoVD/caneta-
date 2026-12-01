"use server";

import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { contaAutenticada } from "../../../dados/supabase";

export async function publicarConteudo(dados: FormData) {
  const categoria = dados.get("categoria");
  const codigo = dados.get("codigo");
  const publicar = dados.get("publicar");
  if (typeof categoria !== "string" || typeof codigo !== "string" || !["sim", "nao"].includes(String(publicar))) {
    redirect("/admin/conteudo?erro=1");
  }
  const { cliente } = await contaAutenticada();
  const { error } = await cliente.rpc("admin_publicar_conteudo", {
    p_tabela: categoria, p_codigo: codigo, p_publicar: publicar === "sim",
  });
  revalidatePath("/admin/conteudo");
  redirect(`/admin/conteudo?categoria=${encodeURIComponent(categoria)}${error ? "&erro=1" : ""}`);
}
