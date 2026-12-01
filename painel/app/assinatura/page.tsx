import { clienteServidor } from "../../dados/supabase";
import { assinar, entrarParaAssinar, pararRenovacao, sairDaAssinatura } from "./acoes";

const nomes: Record<string, string> = { mensal: "Mensal", trimestral: "Trimestral", anual: "Anual" };
const moeda = new Intl.NumberFormat("pt-BR", { style: "currency", currency: "BRL" });
const mensagens: Record<string, string> = {
  login: "Não foi possível entrar. Confira seu e-mail e sua senha.",
  checkout: "Não foi possível abrir o checkout. Confira o estado da assinatura e tente de novo.",
  cancelada: "Renovação cancelada. Você mantém o acesso até o fim do período pago.",
  cancelamento: "Não foi possível cancelar a renovação. Tente de novo.",
};

export default async function AssinaturaWeb({ searchParams }: {
  searchParams: Promise<{ resultado?: string }>;
}) {
  const cliente = await clienteServidor();
  const { data: sessao } = await cliente.auth.getClaims();
  const { resultado } = await searchParams;
  const mensagem = resultado ? mensagens[resultado] : undefined;
  const logado = Boolean(sessao?.claims.sub);
  const { data: atual } = logado ? await cliente.rpc("meu_status_assinatura") : { data: null };
  const { data: precos } = atual ? await cliente.from("precos").select("plano,valor_centavos").order("meses") : { data: null };
  const checkout = process.env.ABACATEPAY_CHECKOUT_HABILITADO === "true";

  return <section className="cartao formulario">
    <h1>Caneta+ Premium</h1>
    {mensagem && <p role="status">{mensagem}</p>}
    {!logado ? <form action={entrarParaAssinar}>
      <p>Entre com a conta que você usa no aplicativo.</p>
      <label>E-mail<input type="email" name="email" autoComplete="email" required /></label>
      <label>Senha<input type="password" name="senha" autoComplete="current-password" required /></label>
      <button>Entrar</button>
    </form> : <>
      {!atual ? <p>Conclua seu cadastro no aplicativo para consultar os planos.</p> : <>
        {atual.valida_ate && <p>Seu Caneta+ Premium está ativo.</p>}
        {atual.renovacao_abacate && <form action={pararRenovacao}>
          <p>Ao cancelar, você mantém o acesso até o fim do período pago.</p>
          <button className="secundario">Cancelar renovação pela AbacatePay</button>
        </form>}
        {!atual.valida_ate && !atual.renovacao_abacate && (
          checkout && precos?.length ? <form action={assinar}>
            <label>Plano<select name="plano" defaultValue={atual.pedido_abacate ?? "trimestral"}>
              {precos.filter((preco) => !atual.pedido_abacate || preco.plano === atual.pedido_abacate)
                .map((preco) => <option key={preco.plano} value={preco.plano}>
                  {nomes[preco.plano]} · {moeda.format(preco.valor_centavos / 100)}
                </option>)}
            </select></label>
            <p>O plano renova automaticamente pelo valor selecionado até você cancelar.</p>
            <button>Continuar para a AbacatePay</button>
          </form> : <p>As assinaturas pelo site estão indisponíveis no momento.</p>
        )}
      </>}
      <form action={sairDaAssinatura}><button className="secundario">Sair da conta</button></form>
    </>}
  </section>;
}
