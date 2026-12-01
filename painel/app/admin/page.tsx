import Link from "next/link";
import { redirect } from "next/navigation";
import { contaAutenticada } from "../../dados/supabase";
import { sair, verificarMedico } from "../acoes";

type Medico = {
  id: string;
  crm: string;
  uf: string;
  especialidade: string;
  status: string;
};

export default async function Admin({ searchParams }: { searchParams: Promise<{ erro?: string }> }) {
  const { cliente } = await contaAutenticada();
  const { data: admin } = await cliente.rpc("e_admin");
  if (!admin) redirect("/");
  const { data: medicos, error } = await cliente.from("medicos")
    .select("id,crm,uf,especialidade,status").eq("status", "pendente").order("uf").order("crm").limit(100);
  const lista = (medicos ?? []) as Medico[];
  const ids = lista.map((medico) => medico.id);
  const perfis = ids.length
    ? (await cliente.from("perfis").select("id,nome").in("id", ids)).data ?? []
    : [];
  const nomes = new Map(perfis.map((p) => [p.id, p.nome]));
  const { erro } = await searchParams;
  return <>
    <div className="linha cabecalho"><h1>Verificação de CRM</h1><form action={sair}><button className="secundario">Sair</button></form></div>
    <p><Link href="/admin/conteudo">Revisão de conteúdo</Link></p>
    {erro && <p className="erro" role="alert">Não foi possível atualizar o cadastro.</p>}
    {error && <p role="alert">Não foi possível carregar os cadastros.</p>}
    {!error && lista.length === 0 && <p>Nenhum CRM aguardando verificação.</p>}
    {lista.map((medico) => <article className="cartao linha" key={medico.id}>
      <div><h2>{nomes.get(medico.id) ?? "Cadastro médico"}</h2><p>CRM {medico.crm}/{medico.uf.trim()} · {medico.especialidade}</p></div>
      <form action={verificarMedico} className="linha">
        <input type="hidden" name="medico" value={medico.id} />
        <button name="decisao" value="recusar" className="secundario">Recusar</button>
        <button name="decisao" value="aprovar">Aprovar</button>
      </form>
    </article>)}
  </>;
}
