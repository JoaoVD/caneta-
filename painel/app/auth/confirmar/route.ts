import { type EmailOtpType } from "@supabase/supabase-js";
import { NextResponse, type NextRequest } from "next/server";
import { clienteServidor } from "../../../dados/supabase";

export async function GET(pedido: NextRequest) {
  const consulta = pedido.nextUrl.searchParams;
  const token = consulta.get("token_hash");
  const tipo = consulta.get("type");
  const codigo = consulta.get("code");
  const cliente = await clienteServidor();
  if (token && (tipo === "signup" || tipo === "email")) {
    const { error } = await cliente.auth.verifyOtp({ token_hash: token, type: tipo as EmailOtpType });
    if (!error) return NextResponse.redirect(new URL("/", pedido.url));
  }
  if (codigo) {
    const { error } = await cliente.auth.exchangeCodeForSession(codigo);
    if (!error) return NextResponse.redirect(new URL("/", pedido.url));
  }
  return NextResponse.redirect(new URL("/entrar?erro=1", pedido.url));
}
