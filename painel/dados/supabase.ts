import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";

export function configuracao() {
  const url = process.env.SUPABASE_URL;
  const chave = process.env.SUPABASE_PUBLISHABLE_KEY;
  if (!url || !chave) throw new Error("Configure a URL e a chave pública do Supabase.");
  return { url, chave };
}

export async function clienteServidor() {
  const jar = await cookies();
  const { url, chave } = configuracao();
  return createServerClient(url, chave, {
    global: { fetch: (input, init) => fetch(input, { ...init, cache: "no-store" }) },
    cookies: {
      getAll: () => jar.getAll(),
      setAll: (dados) => {
        try {
          for (const { name, value, options } of dados) jar.set(name, value, options);
        } catch {
          // No Server Component, o proxy já atualizou os cookies da sessão.
        }
      },
    },
  });
}

export async function contaAutenticada() {
  const cliente = await clienteServidor();
  const { data, error } = await cliente.auth.getClaims();
  if (error || !data?.claims.sub) redirect("/entrar");
  return { cliente, id: data.claims.sub };
}
