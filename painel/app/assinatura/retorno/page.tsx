import Link from "next/link";

export default function RetornoAssinatura() {
  return <section className="cartao formulario">
    <h1>Assinatura Caneta+</h1>
    <p><Link href="/assinatura">Ver minha assinatura no site</Link></p>
    <p>Volte ao app e toque em <strong>Atualizar acesso</strong>. Se você concluiu o pagamento, o Premium será liberado quando a confirmação chegar.</p>
  </section>;
}
