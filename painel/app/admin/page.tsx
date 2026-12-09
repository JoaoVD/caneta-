import Link from "next/link";
import { redirect } from "next/navigation";
import { contaAutenticada } from "../../dados/supabase";
import { sair } from "../acoes";

export default async function Admin() {
  const { cliente } = await contaAutenticada();
  const { data: admin } = await cliente.rpc("e_admin");
  if (!admin) redirect("/");
  return <>
    <div className="linha cabecalho"><h1>Painel do admin</h1><form action={sair}><button className="secundario">Sair</button></form></div>
    <ul>
      <li><Link href="/admin/conteudo" prefetch={false}>Revisão de conteúdo</Link></li>
    </ul>
  </>;
}
