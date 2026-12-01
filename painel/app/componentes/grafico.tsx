type Ponto = { rotulo: string; valor: number };

export function Grafico({ titulo, pontos, unidade }: { titulo: string; pontos: Ponto[]; unidade: string }) {
  if (pontos.length < 2) return null;
  const valores = pontos.map((p) => p.valor);
  const minimo = Math.min(...valores);
  const maximo = Math.max(...valores);
  const amplitude = Math.max(maximo - minimo, 1);
  const largura = 480;
  const altura = 136;
  const X = (i: number) => 16 + (i / (pontos.length - 1)) * (largura - 32);
  const Y = (p: Ponto) => altura - 16 - (p.valor - minimo) / amplitude * (altura - 32);
  return <figure className="grafico">
    <figcaption>{titulo} · {unidade}</figcaption>
    <svg viewBox={`0 0 ${largura} ${altura}`} role="img"
      aria-label={`${titulo}: mínimo ${minimo} ${unidade}, máximo ${maximo} ${unidade}.`}>
      <polyline points={pontos.map((p, i) => `${X(i)},${Y(p)}`).join(" ")}
        fill="none" stroke="currentColor" strokeWidth={3} strokeLinejoin="round" />
      {pontos.map((p, i) => <circle key={`${p.rotulo}${i}`} cx={X(i)} cy={Y(p)} r={3} fill="currentColor">
        <title>{p.rotulo} · {p.valor} {unidade}</title>
      </circle>)}
    </svg>
  </figure>;
}
