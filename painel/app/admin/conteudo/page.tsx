import Link from "next/link";
import { redirect } from "next/navigation";
import { contaAutenticada } from "../../../dados/supabase";
import { publicarConteudo } from "./acoes";

const categorias = {
  artigos: "Artigos",
  receitas: "Receitas",
  exercicios: "Exercícios",
  parametros: "Parâmetros",
  sinais_alarme: "Sinais de alarme",
} as const;

export default async function Conteudo({ searchParams }: {
  searchParams: Promise<{ categoria?: string; erro?: string }>;
}) {
  const { cliente } = await contaAutenticada();
  const { data: admin } = await cliente.rpc("e_admin");
  if (!admin) redirect("/");
  const consulta = await searchParams;
  const categoria = Object.keys(categorias).find((chave) => chave === consulta.categoria) ?? "artigos";
  const { data, error } = await cliente.rpc("admin_catalogo", { p_tabela: categoria });
  const itens = (data ?? []) as Record<string, unknown>[];
  return <>
    <p><Link href="/admin">Verificação de CRM</Link></p>
    <h1>Revisão de conteúdo</h1>
    <nav aria-label="Categorias" className="linha">
      {Object.entries(categorias).map(([chave, nome]) => <Link key={chave}
        href={`/admin/conteudo?categoria=${chave}`} aria-current={chave === categoria ? "page" : undefined}>{nome}</Link>)}
    </nav>
    {(error || consulta.erro) && <p className="erro" role="alert">Não foi possível concluir. Confira o item e tente de novo.</p>}
    {!error && itens.length === 0 && <p>Nenhum item nesta categoria.</p>}
    {itens.map((item) => {
      const codigo = String(item.codigo ?? item.chave);
      const revisado = item.status === "revisado";
      return <article className="cartao" key={codigo}>
        <h2>{String(item.titulo ?? item.nome ?? codigo)}</h2>
        <p>{revisado ? "Revisado" : "Rascunho"}</p>
        <details><summary>Conferir conteúdo</summary><pre style={{ whiteSpace: "pre-wrap", overflowWrap: "anywhere" }}>
          {JSON.stringify(item, null, 2)}
        </pre></details>
        <form action={publicarConteudo}>
          <input type="hidden" name="categoria" value={categoria} />
          <input type="hidden" name="codigo" value={codigo} />
          <button name="publicar" value={revisado ? "nao" : "sim"}>{revisado ? "Voltar a rascunho" : "Publicar conteúdo revisado"}</button>
        </form>
      </article>;
    })}
  </>;
}
