# Textos do "O que eu como agora?" para revisar

Data: 09/12/2026 · Código: `app/lib/dominio/sugestao.dart` e `app/lib/telas/hoje/o_que_comer_agora.dart`

Rascunhos escritos pelo Claude. Os porquês tocam em conforto com sintomas: precisam de revisão de nutricionista antes do lançamento, como o resto do conteúdo.

## Estados e porquês

| Estado | Rótulo | Porquê |
|---|---|---|
| `bem` | Bem | Boa fonte de proteína para este momento. |
| `enjoo` | Com enjoo | Leve e em porção pequena. Coma devagar e beba água aos poucos. |
| `sem_fome` | Sem fome | Pouco volume e bastante proteína. Pode comer aos poucos. |
| `com_fome` | Com fome | Comece pela proteína do prato e pare quando sentir saciedade. |

Rótulos sem gênero de propósito ("Com enjoo" em vez de "Enjoada").

## Avisos

- Sem conexão: "Sem conexão. As ideias aparecem quando você voltar a ficar online."
- Erro: "Não foi possível carregar as ideias." + "Tentar de novo"
- Sem preferências: "Conte o que você costuma comer no seu cadastro para receber ideias."
- Restrição desconhecida: "Ainda não temos ideias seguras para a sua restrição alimentar."
- Sem ideia: "Nenhuma ideia para este momento agora. Tente outra opção acima."
- Gratuito: "Mais ideias para cada momento no Premium"

## Comi outra coisa

"O que você comeu?" · "Se souber, informe quanto de proteína tinha. Se não, registre assim mesmo." · campo "Proteína aproximada (g)" (0 a 150) · "Registrar" · "Registrar sem estimativa".

## Pendências

- [ ] Revisão por nutricionista dos porquês.
- [ ] Porquê próprio por receita (coluna nova em `receitas`), quando o conteúdo for revisado.
- [ ] Trocar "Comi outra coisa" pela foto do prato.
