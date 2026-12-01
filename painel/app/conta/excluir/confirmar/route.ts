import { NextResponse, type NextRequest } from "next/server";
import { clienteServidor } from "../../../../dados/supabase";

export async function GET(pedido: NextRequest) {
  const codigo = pedido.nextUrl.searchParams.get("code");
  if (codigo) {
    const cliente = await clienteServidor();
    const { error } = await cliente.auth.exchangeCodeForSession(codigo);
    if (!error) return NextResponse.redirect(new URL("/conta/excluir", pedido.url));
  }
  return NextResponse.redirect(new URL("/conta/excluir?resultado=login", pedido.url));
}
