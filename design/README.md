# Caneta+

**Caneta+ — Acompanhe sua caneta emagrecedora.** App para quem faz tratamento com canetas GLP-1 acompanhar aplicações, sintomas, água, alimentação e treino entre as consultas, com relatórios para o médico que prescreveu. Esta marca vale para o app do paciente (Flutter) e para o painel web do médico (Next.js).

Este é o primeiro sistema da marca, criado do zero a partir das escolhas de 30/11/2026: direção visual "Cuidado confiável", cor de destaque coral elétrico. Ainda não há componentes codificados aqui; eles nascem no app e no painel seguindo estes tokens.

## Essência

- **Proposta clara em um segundo.** O nome e o subtítulo dizem exatamente o que o app faz.
- **Cuidado confiável.** Precisa passar segurança ao médico que indica e acolhimento ao paciente que está começando, às vezes com náusea e inseguro.
- **Saúde, força e constância, nunca "secar".** A marca celebra hábito e cuidado, não números na balança.

## Nome e assinatura

- O nome é sempre **Caneta+**, com o + colado e sem espaço. Lê-se "Caneta Mais".
- Na loja de apps e em materiais: "Caneta+ — Acompanhe sua caneta emagrecedora".
- O + aparece como **selo**: um quadrado de cantos `radius-sm` em `accent`, com o + em `ink`. Assim ele é legível sobre qualquer fundo claro.
- Nunca usar nomes comerciais de medicamentos (Ozempic, Mounjaro, Wegovy etc.) no nome, no ícone ou em anúncios da marca. Dentro do app eles aparecem só como opção na lista de medicamentos do paciente.

## Cores

| Papel | Token | Uso |
|---|---|---|
| Marca | `primary` #0F766E | Ícone, botão principal (texto branco), progresso, navegação ativa |
| Destaque | `accent` #FF5A47 | Selo +, botões de ação com texto `ink`, barra de proteína |
| Fundos | `surface`, `card` | Telas em `surface`, cartões em `card` com borda `border` |
| Texto | `ink`, `ink-muted` | Principal e secundário |
| Alarme | `danger` + `danger-tint` | Só sinais de alarme e erros |

Regras:
- **Uma ação de destaque por tela.** O `accent` chama para agir ("Começar", "Registrar"); o resto usa `primary` ou botões secundários em `primary-tint`.
- `accent` **nunca** leva texto branco e nunca é cor de texto. Para coral legível como texto, use `accent-strong`.
- `danger` é bem mais escuro que `accent` e vem sempre com ícone e texto, para que um alarme nunca pareça um botão.
- Proporção aproximada numa tela: 70% `surface`/`card`, 20% `primary`, 10% `accent`.

## Tipografia

Plus Jakarta Sans (Google Fonts; no Flutter, pacote `google_fonts`), pesos 400, 500, 600, 700 e 800. Títulos em 800 com espaçamento levemente negativo; números de dose, peso e meta sempre em `title-2` ou `body-strong`, com vírgula decimal (0,5 mg · 2,6 L · 95 g).

## Espaço e forma

- Grade de 4 px: `space-1` a `space-8`. Margem lateral das telas `space-4`; entre cartões `space-3`.
- Cantos generosos: cartões `radius-md`, botões e barras `radius-pill` (o mesmo formato do corpo da caneta), ícone `radius-lg`.
- Bordas finas (`border`) em vez de sombras.

## Ícone e logotipo

- **Ícone do app** (`assets/Logos/canetaplus-icone.svg`): caneta estilizada em diagonal, branca sobre `primary`, com janela em `primary-soft`, ponta e + em `accent`. **Nunca mostrar agulha.**
- **Logotipo:** "Caneta" em Plus Jakarta Sans ExtraBold (800), `ink`, seguido do selo + (`assets/Logos/canetaplus-selo.svg`) com altura igual à altura das maiúsculas.
- Monograma para espaços pequenos: "C" + selo.

## Iconografia

Ícones de traço (outline), 24 px, traço de 1,75 px e pontas arredondadas, em `ink` ou `primary`. Sem emoji na interface. Sem ilustrações de corpos ou comparações "antes e depois".

## Voz e tom

Fala como uma enfermeira gentil e bem informada: direta, calorosa, sem julgamento.

| Faça | Evite |
|---|---|
| "Que tal um copo de água agora?" | "Você está desidratado!" |
| "Semana 6. Você aplicou todas as doses." | "Você perdeu 3 kg, continue secando!" |
| "Se a dor estiver forte, procure atendimento." | "Isso é normal, ignore." |
| "Converse com seu médico sobre a dose." | Qualquer sugestão de dose |

Trate por "você", frases curtas, datas por extenso ("quinta, 20h").

## Acessibilidade

Texto com contraste mínimo de 4,5:1 (3:1 acima de 24 px); alvos de toque de 44 px; suporte a fonte grande do sistema; nada comunicado só por cor.
