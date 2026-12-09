import Link from "next/link";
import { redirect } from "next/navigation";
import { contaAutenticada } from "../dados/supabase";
import { sair } from "./acoes";

export default async function Inicio() {
  const { cliente, id } = await contaAutenticada();
  const { data: perfil, error } = await cliente.from("perfis").select("nome,papel").eq("id", id).maybeSingle();
  if (error || !perfil) return <p role="alert">Não foi possível carregar sua conta.</p>;
  if (perfil.papel === "admin") redirect("/admin");
  return <section className="cartao">
    <h1>Olá, {perfil.nome}</h1>
    <p>O acompanhamento do Caneta+ acontece no app. Por aqui você cuida da sua conta.</p>
    <ul>
      <li><Link href="/assinatura" prefetch={false}>Caneta+ Premium</Link></li>
      <li><Link href="/conta/excluir" prefetch={false}>Excluir minha conta</Link></li>
    </ul>
    <form action={sair}><button className="secundario">Sair</button></form>
  </section>;
}
