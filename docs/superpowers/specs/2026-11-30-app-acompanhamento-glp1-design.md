# App de acompanhamento para usuários de canetas GLP-1 — Design

Data: 30/11/2026 · Revisão: 09/12/2026 (acompanhante pessoal, sem médico no app) · Nome do produto: Caneta+

> **O que mudou em 09/12/2026.** O app deixa de ter dois lados (paciente e médico) e passa a ser um **acompanhante pessoal e independente**. Saem o painel do médico, o vínculo por código, os alertas ao médico e o treino (retirado em 04/12). Entram, no centro do app, a tela "O que eu como agora?", a foto do prato com foco em proteína, o Dia da Caneta com resumo semanal e três níveis de orientação para sintomas. A decisão e o porquê estão em `docs/superpowers/notes/2026-12-09-acompanhante-pessoal-decisoes-e-pendencias.md`. As telas de referência estão no canvas "Caneta+ — Tela central".

## 1. Intenção e porquê

Milhões de brasileiros estão começando tratamento com canetas GLP-1 (semaglutida, tirzepatida, liraglutida), impulsionados pela queda da patente da semaglutida em março/2026. Boa parte abandona o tratamento no primeiro ano — por efeitos colaterais, por não ver resultado ou por falta de apoio no dia a dia — e quase ninguém recebe orientação contínua sobre alimentação, hidratação e preservação de massa muscular.

**O Caneta+ é o acompanhante pessoal de quem faz tratamento com a caneta.** Ajuda no dia a dia a comer bem, atravessar os sintomas comuns e manter a constância, sem depender de ninguém.

A diferença para um app de registro: o Caneta+ **devolve mais do que pede**. Cada interação responde uma dúvida real do momento ("o que eu como agora, enjoada?", "esse prato está bom de proteína?", "minha semana foi bem?") em vez de só pedir que a pessoa anote coisas.

**O teste de valor:** se o app sumisse amanhã, a pessoa sentiria falta de saber o que comer quando está enjoada ou sem fome, e de ver que está indo bem mesmo quando a balança desacelera.

**Sucesso**, para a primeira versão:
- pessoas usando o "O que eu como agora?" ou a foto do prato em pelo menos 4 dias por semana;
- pessoas abrindo o resumo do Dia da Caneta semana após semana;
- conversão para a assinatura e permanência depois do 3º mês.

## 2. Objetivos, não-objetivos e anti-objetivos

### Objetivos (primeira versão)
- App Flutter (iOS e Android) em português do Brasil, usado de forma independente pela pessoa em tratamento.
- Tela central **"O que eu como agora?"**: a pessoa diz como está e recebe uma sugestão de refeição pronta para aquele momento.
- **Foto do prato**: estimativa de proteína (em destaque), carboidrato, gordura e calorias, com dica do que acrescentar.
- Meta diária de proteína e de água.
- Registro e lembrete das aplicações, com rodízio de local.
- **Dia da Caneta**: resumo semanal depois da aplicação, com uma meta para a semana seguinte.
- **Sintomas em três níveis**: orientação de conforto, sugestão de conversar com o médico e sinal de alarme.
- Resumo em PDF que a própria pessoa exporta e leva à consulta, se quiser.
- Assinatura freemium com pagamento dentro do app.
- Painel web (Next.js) só para administração: conteúdo, assinaturas e métricas.

### Não-objetivos (fora da primeira versão)
- Painel, conta ou acesso de médicos e qualquer vínculo entre paciente e médico.
- Alertas enviados a terceiros.
- Treino de força guiado (retirado em 04/12/2026). Massa magra aparece só como conteúdo educativo e na meta de proteína.
- IA gerando respostas livres, conversas ou conteúdo clínico para a pessoa. A única IA da v1 é o reconhecimento de alimentos na foto do prato.
- Agendamento de consultas, prontuário, prescrição, teleconsulta, chat.
- Venda, intermediação ou indicação de onde comprar canetas.
- Integração com wearables, balanças inteligentes ou Apple Health/Google Fit.
- Outros idiomas.

### Anti-objetivos (fracasso mesmo que "funcione")
- O app **recomendar ou ajustar dose**, sugerir remédio para sintoma ou dizer o que a pessoa tem.
- O app parecer incentivar emagrecimento a qualquer custo (metas agressivas, linguagem de "secar", comparação corporal, calorias em destaque). O tom é de saúde, força e constância.
- A foto do prato virar contador de calorias que gera culpa ou ansiedade com comida.
- O app facilitar ou normalizar uso sem prescrição, canetas manipuladas ou irregulares.
- Dados de saúde ou fotos vazarem ou irem para anunciantes.
- Conteúdo de alimentação ou de sintomas publicado sem revisão profissional.
- Cobrar justamente no pior momento: a ajuda para o dia de náusea é gratuita.

## 3. Restrições

- **Regulatório e ético**
  - LGPD: dados de saúde e fotos de refeições ligadas à pessoa são dados pessoais sensíveis. Exigem consentimento específico por finalidade (uso no app; envio da foto ao serviço de reconhecimento), direito de exportar e excluir a conta, e minimização de dados.
  - Anvisa: para não ser enquadrado como software como dispositivo médico, o app não diagnostica, não recomenda dose, não indica remédio e não define conduta clínica. As orientações de sintoma são de conforto e hábito; quando passam do comum, mandam conversar com o médico ou procurar atendimento.
  - CFM 2.454/2026: o produto não comunica diagnóstico e não usa IA para orientar conduta.
  - Público 18+ apenas.
  - Nada de publicidade de medicamento: nomes comerciais aparecem só como opção na lista de medicamentos da pessoa, nunca no nome, ícone, loja ou anúncios.
- **Conteúdo:** sugestões de refeição, orientações de sintoma, limites dos níveis de sintoma, metas de proteína e água e textos educativos são escritos como rascunho e **obrigatoriamente revisados por nutricionista e médico consultor antes do lançamento**. Todo item tem status `rascunho | revisado`, e só itens `revisado` aparecem em produção.
- **Foto do prato:** a estimativa é sempre apresentada como estimativa, editável, e com proteína em destaque. O provedor de reconhecimento de imagem precisa de contrato que proíba treinar com as fotos e permita apagar; a transferência internacional de dados entra no aviso de privacidade.
- **Infraestrutura:** Supabase com dados hospedados em São Paulo (`sa-east-1`).
- **Pagamento:** como antes — pagamento próprio (Pix Automático e cartão recorrente, via AbacatePay) como principal e compra pela App Store / Google Play onde a loja exigir (RevenueCat).
- **Ambiente de desenvolvimento:** o código é escrito no ambiente do Claude, que não instala pacotes. Para rodar e testar, o projeto é executado na máquina do dono do produto ou num ambiente com rede liberada.

## 4. Abordagens consideradas

| Abordagem | Prós | Contras | Decisão |
|---|---|---|---|
| **Acompanhante pessoal independente** | Valor direto para quem usa; atende quem não tem médico acompanhando de perto; menos risco regulatório (sem alertas a terceiros); app mais simples | Aquisição deixa de vir do médico e passa a depender de conteúdo, loja e indicação | **Escolhida (09/12/2026)** |
| App do paciente + painel do médico (versão de 30/11) | Médico como canal de aquisição; relatório valorizado na consulta | Médico sem incentivo para abrir o painel; responsabilidade por alertas não vistos; canal e receita puxando para lados opostos | Descartada |
| Contador de calorias por foto genérico | Fácil de explicar; demanda grande | Fácil de copiar; calorias não são a dor de quem usa a caneta; risco de ansiedade com comida | Descartada; a foto entra só a serviço da proteína |

| Tecnologia | Decisão |
|---|---|
| App em Flutter, backend em Supabase, painel em Next.js | Mantida. O painel fica só com o admin, o checkout e os webhooks de pagamento. |

| Conteúdo | Decisão |
|---|---|
| Biblioteca pronta + regras de escolha vs. geração por IA | Regras na primeira versão; previsível e revisável. IA só para reconhecer alimentos na foto. |

## 5. Arquitetura

```
┌──────────────┐     ┌─────────────────────────────────────┐     ┌──────────────────┐
│ App Flutter  │◄──► │ Supabase (sa-east-1)                │ ◄──►│ Painel Next.js   │
│ (pessoa)     │     │ Auth · Postgres+RLS · Storage       │     │ (só admin)       │
└──────┬───────┘     │ Edge Functions · Cron               │     └────────┬─────────┘
       │ push        └───────┬─────────────────────────────┘              │ webhooks
       ▼                     │ foto (sem guardar)                         ▼
   FCM / APNs           Gemini na Vertex AI (São Paulo)    AbacatePay · RevenueCat
                        via Edge Function analisar-prato
```

- **Auth:** e-mail + senha e login com Google/Apple. Papéis na tabela de perfis: `paciente` e `admin`.
- **RLS:** a pessoa lê e escreve só os próprios dados. Não há leitura por terceiros.
- **Edge Functions:** webhooks de pagamento, análise da foto do prato (recebe a imagem, chama o serviço, devolve itens estimados e descarta a imagem), geração do PDF de resumo.
- **Cron:** lembretes agendados e montagem do resumo do Dia da Caneta.
- **Push:** Firebase Cloud Messaging. Os lembretes da caneta também são notificação local, para funcionar offline.

## 6. App

### 6.1 Onboarding
1. Conta e confirmação de idade (18+).
2. Consentimento LGPD para uso dos dados no app (texto claro, separado dos termos de uso).
3. Dados básicos: sexo, data de nascimento, altura, peso atual, peso de partida do tratamento (opcional), cintura (opcional).
4. Tratamento: medicamento (lista com princípio ativo e nomes comerciais aprovados, mais "outro"), dose atual **conforme prescrição** (registro, nunca sugerida), frequência e dia/horário da aplicação, data de início.
5. Alimentação: padrão (onívoro, vegetariano, vegano, pescetariano), restrições (sem lactose, sem glúten, alergias), orçamento (econômico ou livre), número de refeições por dia (3 a 6).
6. Pronto: a primeira tela já é o "O que eu como agora?".

### 6.2 Tela "Hoje": "O que eu como agora?"
É o centro do app. De cima para baixo:
- **"Como você está agora?"** com quatro opções: Bem, Enjoada(o), Sem fome, Com fome.
- **Sugestão do momento:** uma refeição da biblioteca escolhida para aquele estado, com a proteína que ela soma e uma linha de porquê ("porção pequena e fria costuma enjoar menos"). Botões: "Comi isso" (registra a refeição e a proteína), "Outra ideia" (próxima opção equivalente) e "Comi outra coisa: foto do prato".
- **Proteína hoje:** quanto já foi, quanto falta e um jeito fácil de completar ("um iogurte natural no lanche já soma 6 g").
- **Água** com registro em um toque e **Dia da Caneta** com a próxima aplicação.

A sugestão leva em conta o estado escolhido, a proteína que falta, a hora do dia, o padrão alimentar, as restrições e o orçamento.

### 6.3 Módulos
- **Foto do prato:** a pessoa fotografa a refeição; o app mostra os itens reconhecidos com porção estimada e a proteína de cada um, editáveis; em destaque, a proteína total e uma dica do que acrescentar. Carboidrato, gordura e calorias aparecem em segundo plano. "Registrar refeição" soma tudo ao dia. Sem foto ou sem internet, o registro é por categoria, como antes.
- **Caneta:** registra cada aplicação (data/hora, dose informada, local do corpo) e sugere o próximo local em rodízio. Lembrete conforme a frequência.
- **Dia da Caneta:** depois de registrar a aplicação, um resumo da semana: doses em dia, evolução dos sintomas, dias com proteína na meta, média de água e **uma** meta para a próxima semana, que a pessoa aceita ou troca.
- **Sintomas, em três níveis:**
  1. *Comum e leve* — náusea, falta de apetite, intestino preso, diarreia, azia, cansaço: o app mostra orientações de conforto e hábito (porções menores, comida fria, água aos poucos, não deitar logo depois de comer) e ajusta as sugestões de refeição. O **modo dia de enjoo** é parte deste nível e é gratuito.
  2. *Repetido ou piorando* — por exemplo, intensidade ≥ 2 por 3 dias seguidos, ou piora em relação à semana anterior: o app sugere "Vale conversar com seu médico sobre isso" e oferece o resumo em PDF.
  3. *Sinal de alarme* — lista fechada, p. ex. dor abdominal forte e persistente, vômitos que impedem beber líquidos: "Procure atendimento médico agora", em destaque `danger`, funcionando offline.
  Os limites de cada nível ficam numa tabela de parâmetros revisada por médico consultor.
- **Peso e medidas:** registro semanal sugerido, gráfico neutro, sem comemoração exagerada.
- **Água:** meta diária por faixa de peso, ajustável, registro em toques de 200/250/500 ml.
- **Plano da semana e lista de compras:** a biblioteca monta uma semana de refeições a partir das preferências, com lista de compras.
- **Manutenção pós-caneta:** quando a pessoa informa que parou o tratamento, os lembretes de aplicação param e o foco passa para proteína, hábitos e peso. Pausa e retomada do tratamento são tratadas como normais.
- **Conteúdo educativo:** artigos curtos (sintomas comuns, proteína e massa magra, hidratação, rodízio de aplicação, o que esperar ao parar).
- **Resumo para a consulta:** PDF com aplicações, peso, sintomas por semana, água e proteína, que a pessoa exporta e compartilha como quiser. O app guarda a data da próxima consulta só como lembrete pessoal.
- **Conta:** editar dados, exportar dados (LGPD), excluir conta, gerenciar assinatura, notificações.

### 6.4 Gratuito × Premium

**Planos do premium** (todos liberam os mesmos recursos):

| Plano | Preço | Equivalente mensal |
|---|---|---|
| Mensal | R$ 29,90 | R$ 29,90 |
| **Trimestral** (destacado) | R$ 74,90 | ≈ R$ 24,97 |
| Anual | R$ 239,90 | ≈ R$ 19,99 |

Os preços ficam numa tabela de configuração no backend.

| Gratuito | Premium |
|---|---|
| "O que eu como agora?" com sugestões básicas | Sugestões completas (todas as opções, filtros de orçamento e restrições) |
| Foto do prato: 3 por semana | Foto do prato sem limite |
| Registro e lembretes da caneta | Plano da semana e lista de compras |
| Sintomas nos três níveis, incluindo o modo dia de enjoo | Dia da Caneta com meta semanal e histórico |
| Peso, água e meta de proteína | Resumo em PDF para a consulta |
| Conteúdo educativo básico | Manutenção pós-caneta |

A promessa vendida é **"não perder o resultado"**: comer bem durante o tratamento e manter depois dele.

**Teste grátis:** 7 dias de premium, uma vez por conta, controlado pelo backend. As ofertas introdutórias das lojas ficam desligadas.

## 7. Painel web (só admin)

O painel Next.js continua existindo, sem área de médico:
- receber os webhooks de pagamento (AbacatePay e RevenueCat) e o checkout próprio;
- gerenciar a biblioteca de conteúdo (importar planilha/CSV, marcar como revisado), incluindo sugestões por estado e orientações de sintoma;
- editar as tabelas de parâmetros (metas, limites dos níveis de sintoma, limite de fotos do plano gratuito);
- ver métricas básicas de uso e assinatura, sem dados de saúde individuais.

## 8. Biblioteca de conteúdo e regras

**Volume mínimo no lançamento:**
- Refeições: pelo menos 200 opções, cobrindo café da manhã, almoço, jantar e lanches × padrões alimentares × restrições × orçamento. Cada refeição tem ingredientes, porção, proteína estimada (TACO), tags, tempo de preparo e **para quais estados serve** (bem, enjoo, sem fome, com fome), com uma linha de porquê.
- Orientações de sintoma: para cada sintoma comum, de 3 a 6 orientações de conforto e hábito, sem remédio.
- Artigos educativos: pelo menos 20.

**Regras de escolha:**
- **Sugestão do momento:** filtra por estado, padrão alimentar, restrições, orçamento e hora do dia; prioriza a que mais aproxima a pessoa da meta de proteína; evita repetir o que ela comeu nas últimas 48 horas; "Outra ideia" percorre as equivalentes.
- **Dica do prato:** compara a proteína estimada com a que falta no dia e sugere um acréscimo simples da biblioteca.
- **Meta da semana:** escolhida a partir do ponto mais fraco da semana (proteína, água ou constância), uma por vez.
- **Plano semanal:** como antes, buscando a meta de proteína e sem repetir a mesma refeição mais de 2 vezes por semana.
- Metas e limites vêm da tabela de parâmetros, nunca fixados no código.

## 9. Assinatura e pagamento

Sem mudança em relação à versão de 30/11: a tabela única de direitos (`assinatura`) decide o que está liberado, venha de onde vier o pagamento; AbacatePay (Pix Automático e cartão) como principal e lojas via RevenueCat onde exigido; cancelamento vale até o fim do período; falha de cobrança dá 3 dias de tolerância. Novo: a pessoa pode **pausar** a assinatura quando pausar o tratamento.

## 10. Dados e privacidade

- Consentimentos registrados com data, versão do texto e finalidade: uso no app e, separadamente, envio de fotos ao serviço de reconhecimento.
- **Fotos do prato não são guardadas** por padrão: a imagem vai para análise e é descartada; fica só o resultado (itens e números).
- A pessoa pode exportar todos os seus dados (JSON/PDF) e excluir a conta, o que apaga dados de saúde e PDFs.
- Analytics de produto sem dados de saúde e sem identificadores de anúncio. Nenhum SDK de publicidade.
- Não há acesso de terceiros aos dados; o compartilhamento é sempre feito pela própria pessoa, exportando o PDF.

### 10.1 Decisões do Claude (revisáveis)
- **Offline:** registros rápidos (aplicação, água, sintomas, peso, "comi isso") e o sinal de alarme funcionam sem internet. Foto do prato e PDF precisam de conexão.
- **Dados do médico já existentes:** as tabelas de médicos, vínculos, acessos e alertas são desativadas por migração nova; os dados de teste são apagados; o histórico de migrações não é reescrito.
- **Limite de fotos no gratuito:** 3 por semana, ajustável na tabela de parâmetros, para conter o custo do serviço de reconhecimento.

## 11. Deixado para quem for construir
- Serviço de reconhecimento: Gemini Flash na Vertex AI em `southamerica-east1`, escolhido em 09/12/2026 (ver `docs/superpowers/notes/2026-12-09-foto-do-prato-decisoes.md`). A IA identifica itens e gramas; a proteína vem da TACO quando o item é conhecido.
- Detalhes de modelagem das tabelas novas (estados por refeição, orientações de sintoma, metas semanais).
- Ordem de remoção do código de médico no app, banco e painel.

## 12. Decisões futuras (não bloqueiam o início)
- Canal de aquisição sem o médico: conteúdo orgânico, loja de apps e indicação entre usuários.
- Recrutar nutricionista e médico consultor para revisar sugestões, orientações e limites dos níveis de sintoma.
- Validar o "O que eu como agora?" com 5 pessoas em tratamento antes de construir o resto.
