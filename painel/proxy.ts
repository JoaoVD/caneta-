import { createServerClient } from "@supabase/ssr";
import { NextResponse, type NextRequest } from "next/server";
import { configuracao } from "./dados/supabase";

export async function proxy(pedido: NextRequest) {
  let resposta = NextResponse.next({ request: pedido });
  const { url, chave } = configuracao();
  const cliente = createServerClient(url, chave, {
    cookies: {
      getAll: () => pedido.cookies.getAll(),
      setAll: (dados) => {
        for (const { name, value } of dados) pedido.cookies.set(name, value);
        resposta = NextResponse.next({ request: pedido });
        for (const { name, value, options } of dados) resposta.cookies.set(name, value, options);
      },
    },
  });
  await cliente.auth.getClaims();
  resposta.headers.set("Cache-Control", "private, no-store");
  return resposta;
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|plus-jakarta-sans|api/).*)"],
};
