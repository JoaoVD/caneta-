# Tela "O que eu como agora?"

Data: 09/12/2026 · Design: seção 6.2 do design revisado · Telas: canvas "Caneta+ — Tela central"

A tela Hoje ganha, no topo, a pergunta "Como você está agora?" e uma sugestão de refeição para aquele momento, com a proteína que ela soma, uma linha de porquê e os botões "Comi isso", "Outra ideia" e "Comi outra coisa". Embaixo, a proteína do dia. A foto do prato fica para o próximo plano: aqui "Comi outra coisa" registra a refeição com a proteína que a pessoa informar (ou sem estimativa).

## Decisões

- **Quem escolhe a sugestão é o banco**, numa RPC nova (`sugestao_do_momento`), para valer igual no app e servir também a quem não é Premium. A RPC é `security definer` e só devolve receitas revisadas.
- **Gratuito × Premium:** Premium recebe até 10 ideias por pedido; o gratuito, as 3 melhores. "Outra ideia" percorre essa lista.
- **Estados:** `bem`, `enjoo`, `sem_fome`, `com_fome`. Enjoo e sem fome usam só receitas `leve`. As receitas ainda não têm um porquê próprio: o app mostra um porquê por estado (texto em revisão).
- **Momento da refeição:** pela hora local de São Paulo (café até 10h, lanche da manhã até 11h, almoço até 15h, lanche até 18h, jantar até 22h, ceia depois), com troca para o momento mais próximo que tenha receita.
- **Ordem:** mais proteína primeiro; desempate que muda a cada dia (`md5(codigo || dia)`); fora o que a pessoa registrou como sugerido ontem ou hoje.
- **Filtros:** padrão alimentar, orçamento e alergênicos das preferências; restrição desconhecida não sugere nada.
- **Proteína do dia:** soma dos registros de refeição de hoje no servidor, com os registros feitos no aparelho e ainda não enviados por cima.
- **Offline:** a última resposta de cada estado fica no cache do aparelho e é usada sem conexão.
- A tela Hoje deixa de mostrar o cartão de refeição do plano semanal (`ResumoHabitosHoje`), que ficaria repetido.

## Tarefas

1. [x] Teste `supabase/tests/27_sugestao_do_momento.sql` (estados, filtros, gratuito × premium, outra pessoa, anônimo) e migração.
2. [x] Domínio `lib/dominio/sugestao.dart` com testes (estados, leitura da resposta, proteína do dia com registros locais).
3. [x] Repositório `lib/dados/repositorios/sugestao_repositorio.dart` com cache e testes.
4. [x] Cartão `lib/telas/hoje/o_que_comer_agora.dart` na tela Hoje, com testes de widget (estados, outra ideia, comi isso, comi outra coisa, sem preferências, sem conexão, fonte grande).
5. [x] `flutter analyze`, `flutter test`, `bash supabase/tests/run.sh`.

## Resultado

- `bash supabase/tests/run.sh`: tudo passa, com o novo `27_sugestao_do_momento.sql`.
- `flutter analyze`: sem avisos. `flutter test`: tudo passa (novos: domínio, repositório, cartão e posição na Hoje).
- Textos novos para revisão em `docs/superpowers/notes/2026-12-09-textos-o-que-eu-como-agora.md`.
- Próximo: foto do prato (escolher o serviço de reconhecimento) ligada ao "Comi outra coisa".
