import Link from "next/link";
import { clienteServidor } from "../../../dados/supabase";
import { entrarComProvedor, entrarParaExcluir, sairDaExclusao, solicitarExclusao } from "./acoes";

const mensagens = new Map([
  ["login", "Não foi possível identificar a conta. Entre novamente."],
  ["confirmacao", "Digite EXCLUIR para confirmar."],
  ["falha", "Não foi possível solicitar a exclusão. Tente novamente."],
]);

export default async function ExclusaoWeb({ searchParams }: { searchParams: Promise<{ resultado?: string }> }) {
  const { resultado } = await searchParams;
  if (resultado === "solicitada") return <section className="cartao formulario">
    <h1>Excluir conta do Caneta+</h1>
    <p role="status">Recebemos seu pedido. Seus registros foram removidos e o acesso à conta está em processo de exclusão.</p>
  </section>;

  const cliente = await clienteServidor();
  const { data } = await cliente.auth.getClaims();
  const conta = data?.claims.sub;
  const mensagem = mensagens.get(resultado ?? "");
  return <section className="cartao formulario">
    <h1>Excluir conta do Caneta+</h1>
    <p>Você pode solicitar a exclusão por aqui ou abrir Perfil, Privacidade e Excluir minha conta no aplicativo.</p>
    <p>A exclusão remove seu perfil, registros de acompanhamento, preferências e vínculos. Registros de consentimento e de assinatura podem ser retidos de forma pseudonimizada conforme as obrigações aplicáveis.</p>
    <p>Para evitar novas cobranças, confira a renovação diretamente com o serviço usado na compra.</p>
    <ul>
      <li><Link href="/assinatura">Assinatura pela AbacatePay</Link></li>
      <li><a href="https://apps.apple.com/account/subscriptions">Assinaturas da App Store</a></li>
      <li><a href="https://play.google.com/store/account/subscriptions">Assinaturas do Google Play</a></li>
    </ul>
    {mensagem && <p role="alert" className="erro">{mensagem}</p>}
    {conta ? <>
      {typeof data.claims.email === "string" && <p>Conta atual: <strong>{data.claims.email}</strong></p>}
      <form action={solicitarExclusao}>
        <input type="hidden" name="conta" value={conta} />
        <label>Digite EXCLUIR para confirmar
          <input name="confirmacao" autoComplete="off" spellCheck={false} required />
        </label>
        <button>Excluir minha conta</button>
      </form>
      <form action={sairDaExclusao}><button className="secundario">Sair da conta</button></form>
    </> : <>
      <form action={entrarParaExcluir}>
        <p>Entre com a conta que você usa no Caneta+.</p>
        <label>E-mail<input type="email" name="email" autoComplete="email" required /></label>
        <label>Senha<input type="password" name="senha" autoComplete="current-password" required /></label>
        <button>Entrar</button>
      </form>
      {process.env.PAINEL_URL && <form action={entrarComProvedor} className="linha">
        <button className="secundario" name="provedor" value="google">Entrar com Google</button>
        <button className="secundario" name="provedor" value="apple">Entrar com Apple</button>
      </form>}
    </>}
  </section>;
}
