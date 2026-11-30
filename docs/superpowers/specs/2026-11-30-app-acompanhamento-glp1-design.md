# App de acompanhamento para usuários de canetas GLP-1 — Design

Data: 30/11/2026 · Nome do produto: a definir (usamos "o app" neste documento)

## 1. Intenção e porquê

Milhões de brasileiros estão começando tratamento com canetas GLP-1 (semaglutida, tirzepatida, liraglutida), impulsionados pela queda da patente da semaglutida em março/2026. Boa parte abandona o tratamento no primeiro ano — por efeitos colaterais, por não ver resultado ou por falta de acompanhamento — e quase ninguém recebe orientação contínua sobre alimentação, hidratação e preservação de massa muscular.

O app acompanha a rotina do paciente entre as consultas (aplicações, sintomas, peso, água, alimentação, treino) e entrega ao médico que prescreveu um relatório pronto, para que a consulta de retorno parta de dados reais e não da memória do paciente.

Duas pontas, um ciclo:
- **Paciente** usa o app no dia a dia e paga a assinatura premium (mensal R$ 29,90, trimestral R$ 74,90 ou anual R$ 239,90).
- **Médico** usa um painel web gratuito, acompanha seus pacientes e — porque o relatório economiza tempo na consulta — indica o app a novos pacientes. O médico é o principal canal de aquisição.

**Sucesso**, para a primeira versão: pacientes registrando aplicações e hábitos semana após semana, médicos abrindo o painel antes do retorno, e conversão para a assinatura.

## 2. Objetivos, não-objetivos e anti-objetivos

### Objetivos (primeira versão)
- App Flutter (iOS e Android) para o paciente, em português do Brasil.
- Painel web (Next.js) para o médico.
- Backend único em Supabase.
- Acompanhamento de: aplicações da caneta, sintomas, peso, água, alimentação (com foco em proteína), treino de força.
- Planos de alimentação e fichas de treino **gerados por regras** a partir de uma biblioteca de conteúdo pronto, ampla e diversificada.
- Vínculo médico ↔ paciente por código, com consentimento explícito do paciente.
- Relatório diário (resumo do dia) e mensal (PDF) visíveis ao paciente e ao médico vinculado.
- Alertas ao médico quando algo foge do esperado.
- Assinatura freemium com pagamento dentro do app.

### Não-objetivos (fora da primeira versão)
- IA gerando planos, respostas ou conteúdo para o paciente (fica para depois).
- Agendamento de consultas: o médico marca pelo sistema que já usa; o app só registra a data e lembra o paciente.
- Prontuário eletrônico, prescrição, receita digital ou teleconsulta.
- Chat entre médico e paciente.
- Venda, intermediação ou indicação de onde comprar canetas.
- Integração com wearables, balanças inteligentes ou Apple Health/Google Fit.
- Outros idiomas.

### Anti-objetivos (fracasso mesmo que "funcione")
- O app **recomendar ou ajustar dose** de medicamento. A dose é sempre a prescrita, informada pelo paciente apenas como registro.
- O app parecer incentivar emagrecimento a qualquer custo (metas agressivas, linguagem de "secar", comparação corporal). O tom é de saúde, força e constância.
- O app facilitar ou normalizar uso sem prescrição, canetas manipuladas ou irregulares.
- Dados de saúde vazarem, irem para anunciantes, ou serem mostrados a um médico sem o consentimento do paciente.
- Conteúdo de alimentação ou treino publicado sem revisão de nutricionista e educador físico.

## 3. Restrições

- **Regulatório e ético**
  - LGPD: dados de saúde são dados pessoais sensíveis. Exigem consentimento específico por finalidade (uso no app; compartilhamento com médico), direito de exportar e excluir a conta, e minimização de dados.
  - Anvisa: para não ser enquadrado como software como dispositivo médico, o app não diagnostica, não recomenda dose e não define conduta clínica. Sinais de alarme geram apenas a orientação "procure seu médico / atendimento".
  - CFM 2.454/2026: não se aplica diretamente à primeira versão (sem IA), mas o produto deve nascer compatível — sem comunicar diagnóstico ao paciente.
  - Público 18+ apenas.
  - Nada de publicidade de medicamento no app: nomes comerciais aparecem só como opção na lista de medicamentos do paciente.
- **Conteúdo:** a biblioteca inicial (refeições, fichas, textos educativos e faixas numéricas como meta de proteína e de água) é escrita como rascunho e **obrigatoriamente revisada por nutricionista e educador físico antes do lançamento**. Todo item de conteúdo tem status `rascunho | revisado`, e só itens `revisado` aparecem em produção.
- **Infraestrutura:** Supabase com dados hospedados em São Paulo (`sa-east-1`).
- **Pagamento:**
  - Pagamento próprio dentro do app (Pix Automático e cartão recorrente) é a opção principal.
  - Compra pela App Store / Google Play aparece como segunda opção onde a loja exigir. No iOS Brasil, o acordo Apple × CADE (jun/2026) permite pagamento alternativo dentro do app, sempre ao lado da compra pela Apple. No Android, a participação do Brasil nos programas de faturamento alternativo do Google precisa ser confirmada na publicação.
  - O gateway (Mercado Pago, Pagar.me, Asaas ou outro) é escolhido no início do projeto e precisa estar integrado já na primeira versão.
- **Ambiente de desenvolvimento:** o código é escrito no ambiente do Claude, que não instala pacotes. Para rodar e testar, o projeto é executado na máquina do dono do produto (pasta conectada) ou num ambiente com rede liberada.

## 4. Abordagens consideradas

| Abordagem | Prós | Contras | Decisão |
|---|---|---|---|
| **App nativo multiplataforma + painel web + Supabase** | Um código para iOS e Android; painel web bom para gráficos; Postgres com segurança por linha (RLS) ajuda na LGPD; dados em São Paulo | Dois códigos (app e web) | **Escolhida**, com o app em **Flutter** (preferência do dono do produto) e o painel em **Next.js** |
| Flutter + Firebase (tudo no ecossistema Google) | Integração simples com o Flutter | Banco NoSQL pior para relatórios mensais e agregações; painel web em Flutter é fraco | Descartada |
| Só web (PWA) | Mais rápido; Pix sem taxa de loja | Lembretes pouco confiáveis no iPhone, e lembrete é o coração do produto; menos credibilidade | Descartada |

| Pagamento | Prós | Contras | Decisão |
|---|---|---|---|
| **Gateway próprio como principal + loja como secundária onde exigido** | Menos taxa; Pix; atende às regras das lojas | Dois sistemas de cobrança para sincronizar | **Escolhida** |
| Só compra pela loja | Simples; a loja cuida da recorrência | Comissão maior; sem Pix | Descartada pelo dono do produto |
| Só gateway próprio, sem opção da loja | Menor taxa possível | Risco de rejeição nas lojas | Descartada |

| Conteúdo | Decisão |
|---|---|
| **Biblioteca pronta + regras de montagem** (escolhida) vs. geração por IA | Regras na primeira versão; previsível e revisável. A IA fica para depois. |

## 5. Arquitetura

```
┌──────────────┐     ┌─────────────────────────────────────┐     ┌──────────────────┐
│ App Flutter  │◄──► │ Supabase (sa-east-1)                │ ◄──►│ Painel Next.js   │
│ (paciente)   │     │ Auth · Postgres+RLS · Storage       │     │ (médico + admin) │
└──────┬───────┘     │ Edge Functions · Cron               │     └──────────────────┘
       │ push        └───────┬───────────────┬─────────────┘
       ▼                     │ webhooks      │ webhooks
   FCM / APNs           Gateway (a definir)   App Store / Google Play
```

- **Auth:** e-mail + senha e login com Google/Apple para o paciente; e-mail + senha para o médico. O papel de cada usuário fica numa tabela de perfis (`paciente`, `medico`, `admin`).
- **RLS:** o paciente lê e escreve só os próprios dados. O médico lê apenas dados de pacientes com vínculo **ativo**. Revogar o vínculo corta o acesso imediatamente.
- **Edge Functions:** webhooks de pagamento, cálculo de alertas, geração do relatório mensal em PDF, geração de planos de alimentação e treino.
- **Cron:** lembretes agendados, fechamento do relatório mensal, varredura de alertas.
- **Push:** Firebase Cloud Messaging para Android e iOS. Os lembretes da caneta também são agendados como notificação local no aparelho, para funcionar offline.

## 6. App do paciente

### 6.1 Onboarding
1. Conta e confirmação de idade (18+).
2. Consentimento LGPD para uso dos dados no app (texto claro, separado dos termos de uso).
3. Dados básicos: sexo, data de nascimento, altura, peso atual, peso de partida do tratamento (opcional), cintura (opcional).
4. Tratamento: medicamento (lista com princípio ativo e nomes comerciais aprovados, mais a opção "outro"), dose atual **conforme prescrição** (campo de registro, nunca sugerida), frequência (semanal ou diária) e dia/horário da aplicação, data de início.
5. Alimentação: padrão (onívoro, vegetariano, vegano, pescetariano), restrições (sem lactose, sem glúten, alergias em lista), orçamento (econômico ou livre), número de refeições por dia (3 a 6).
6. Treino: local (casa sem equipamento, casa com elástico/halteres, academia), nível (iniciante, intermediário), faixa 60+ (definida pela idade, com confirmação), dias por semana (2 a 4), duração preferida (20, 30 ou 45 min), limitações (joelho, lombar, ombro, para filtrar exercícios).
7. Médico (opcional): inserir o código do médico agora ou depois.

### 6.2 Tela "Hoje" (início)
Mostra o checklist do dia: aplicação (se for dia), água, proteína, refeições do plano, treino (se for dia), registro de sintomas e peso (semanal). Cada item se resolve em um ou dois toques.

```
Hoje · terça, 1 dez
💉 Aplicação         ⏰ quinta 20h
💧 Água      1,2 / 2,6 L   [+250ml]
🥩 Proteína   48 / 95 g
🍽 Almoço sugerido: frango, arroz, feijão…  [Comi] [Outro]
🏋 Treino A – Casa 30min    [Começar]
🤢 Como você está hoje?     [Registrar]
```

### 6.3 Módulos
- **Caneta:** registra cada aplicação (data/hora, dose informada, local do corpo). O app sugere o próximo local fazendo rodízio entre abdome, coxa e braço, lado esquerdo e direito. Lembrete conforme a frequência. Aplicação atrasada há mais de 2 dias gera alerta ao médico.
- **Sintomas:** náusea, vômito, diarreia, constipação, refluxo/azia, fadiga, tontura, falta de apetite, cada um com escala 0–3, mais um campo livre. **Sinais de alarme** (lista fechada, revisada por profissional — p. ex. dor abdominal intensa e persistente, vômitos que impedem beber líquidos) mostram na hora uma orientação para procurar atendimento e geram alerta ao médico.
- **Peso e medidas:** registro semanal sugerido, gráfico de evolução. Exibição neutra, sem comemoração exagerada.
- **Água:** meta diária por regra (faixa baseada em peso, revisada por profissional), ajustável pelo paciente, registro em toques de 200/250/500 ml.
- **Alimentação:**
  - Meta diária de proteína (faixa por kg de peso, revisada por nutricionista).
  - Plano semanal gerado pelas regras (seção 8), com opção de trocar uma refeição por outra equivalente.
  - Registro por refeição: "comi o sugerido" / "comi outra coisa" (proteína estimada por categoria) / "pulei".
  - **Modo dia de náusea:** ativado pelo paciente ou sugerido quando a náusea registrada for ≥ 2. Troca o dia por refeições menores e mais leves.
  - Lista de compras da semana gerada a partir do plano.
- **Treino:** ficha gerada pelas regras, focada em força (2 a 4 vezes por semana). Cada exercício tem descrição, ilustração, séries, repetições, descanso e alternativa mais fácil. O paciente registra o treino como feito, parcial ou não feito, e a progressão é sugerida a cada 4 semanas.
- **Pós-caneta / manutenção:** quando o paciente informa que parou o tratamento, os lembretes de aplicação param, o foco passa para hábitos e peso, e o médico é notificado.
- **Conteúdo educativo:** artigos curtos (efeitos colaterais comuns, proteína, hidratação, por que treinar força, rodízio de aplicação, o que esperar ao parar) com status de revisão.
- **Médico:** vincular/desvincular por código, ver o médico vinculado e a data do retorno, lembrete do retorno 2 dias antes e no dia.
- **Relatórios:**
  - Diário: resumo automático do dia.
  - Mensal: PDF com aplicações (adesão %), evolução de peso, sintomas por semana, água e proteína (média e % de dias na meta), treinos feitos, observações do paciente.
- **Conta:** editar dados, exportar dados (LGPD), excluir conta, gerenciar assinatura, notificações.

### 6.4 Gratuito × Premium

**Planos do premium** (todos liberam os mesmos recursos):

| Plano | Preço | Equivalente mensal | Papel |
|---|---|---|---|
| Mensal | R$ 29,90 | R$ 29,90 | Porta de entrada |
| **Trimestral** (destacado na tela de assinatura) | R$ 74,90 | ≈ R$ 24,97 | Acompanha o ciclo das consultas de retorno |
| Anual | R$ 239,90 | ≈ R$ 19,99 | Receita antecipada; protege contra o cancelamento quando o paciente para a caneta |

Os preços ficam numa tabela de configuração no backend, não fixados no código, para permitir ajustes e testes de preço sem publicar uma nova versão do app. Nas lojas, cada plano corresponde a um produto de assinatura com o mesmo preço.
| Gratuito | Premium |
|---|---|
| Registro de aplicações e lembretes da caneta | Planos de alimentação e lista de compras |
| Registro de sintomas (com sinais de alarme) | Fichas de treino e progressão |
| Peso e água | Modo dia de náusea |
| Conteúdo educativo básico | Relatórios diário e mensal (PDF) |
| **Vínculo com o médico** e lembrete do retorno | Modo manutenção pós-caneta |

O vínculo com o médico é **gratuito**, porque o médico é o canal de aquisição e o painel dele não pode ficar vazio. O que o médico vê depende do plano do paciente (seção 7).

**Teste grátis (decisão do Claude):** 7 dias de premium, liberados uma única vez por conta no primeiro acesso, controlados pelo backend antes de qualquer compra. As ofertas introdutórias das lojas ficam desligadas, para não haver teste em dobro.

## 7. Painel web do médico

- **Cadastro:** nome, CRM, UF, especialidade, e-mail, celular. A conta fica "pendente" até o CRM ser verificado; na primeira versão, a verificação é manual por um admin.
- **Código do médico:** gerado no cadastro (p. ex. `DRA-ANA-4821`). O painel mostra o código e um QR code para imprimir ou enviar.
- **Lista de pacientes:** nome, idade, medicamento, alertas ativos, variação de peso no mês, adesão às aplicações, data do próximo retorno. Ordenada por alertas primeiro.
- **O que o médico vê, conforme o plano do paciente:**
  - Paciente gratuito: aplicações e adesão, peso, sintomas, todos os alertas e a data do retorno. O painel mostra a etiqueta "plano gratuito" e uma área esmaecida indicando que alimentação, treino e relatório mensal aparecem quando o paciente é premium. O painel não oferece botão de cobrança ao médico.
  - Paciente premium: tudo o que está descrito na ficha abaixo.
  - Se o premium vence ou a cobrança falha, o vínculo continua e o painel volta à visão gratuita. Nada é apagado.
- **Ficha do paciente:** gráficos (peso, aplicações, sintomas, água, proteína, treinos), linha do tempo de eventos, relatório mensal em PDF para baixar, campo para registrar a data do próximo retorno.
- **Alertas (regras, com limites revisáveis por profissional):**
  - aplicação atrasada há mais de 2 dias;
  - sintoma com intensidade ≥ 2 por 3 dias seguidos;
  - sinal de alarme registrado;
  - perda de peso acima de um limite semanal (valor a definir com médico consultor);
  - sem nenhum registro há 14 dias;
  - paciente informou que parou o tratamento.

  O médico pode marcar um alerta como "visto". O alerta também gera notificação por e-mail, com resumo diário e sem dados clínicos no corpo do e-mail.
- **Admin** (mesmo painel, papel `admin`): aprovar médicos, gerenciar a biblioteca de conteúdo (importar planilha/CSV, marcar como revisado), ver métricas básicas.
- O médico não edita dados do paciente e não escreve no app do paciente na primeira versão; ele só registra a data do retorno.

## 8. Biblioteca de conteúdo e regras de montagem

**Volume mínimo no lançamento (meta, conteúdo amplo e diversificado):**
- Refeições: pelo menos 200 opções, cobrindo café da manhã, almoço, jantar e lanches × padrões alimentares × restrições × orçamento, com versões "leves para dia de náusea". Cada refeição tem ingredientes, porção, proteína estimada (g), tags e tempo de preparo.
- Exercícios: pelo menos 100, cada um com local/equipamento, grupo muscular, nível, contraindicações (joelho, lombar, ombro), alternativa mais fácil e ilustração. **As ilustrações vêm de uma biblioteca paga e licenciada** de ilustrações ou animações de exercícios. A licença tem de permitir uso comercial em app, e a escolha da biblioteca fica com quem constrói. A lista de exercícios é montada a partir do que a biblioteca escolhida oferece.
- Proteína das refeições estimada com base na Tabela Brasileira de Composição de Alimentos (TACO), decisão do Claude.
- Fichas-modelo: combinações de local (3) × nível (iniciante, intermediário, 60+) × duração (20/30/45) × dias por semana (2–4).
- Artigos educativos: pelo menos 20.

**Regras de montagem:**
- **Plano alimentar semanal:** filtra as refeições pelas preferências e restrições do paciente, distribui pelas refeições do dia buscando a meta de proteína, evita repetir a mesma refeição mais de 2 vezes por semana e respeita o orçamento.
- **Ficha de treino:** escolhe o modelo por local × nível × duração × dias, remove exercícios contraindicados pelas limitações informadas e substitui por equivalentes. A progressão (mais repetições, carga ou variação) é sugerida a cada 4 semanas se o paciente completou pelo menos 70% dos treinos.
- Metas de proteína e água são calculadas por faixas definidas no conteúdo (tabela de parâmetros), não fixadas no código, para que o profissional revisor possa ajustá-las sem nova versão do app.

A primeira versão de todo esse conteúdo é escrita pelo Claude como rascunho, num formato estruturado e importável, e passa pela revisão profissional antes do lançamento.

## 9. Assinatura e pagamento

- A tabela única de **direitos** (`assinatura`: usuário, plano, status, origem `gateway | app_store | google_play`, validade) decide o que está liberado, não importa por onde a pessoa pagou.
- **A primeira versão lança com o gateway próprio já escolhido e integrado.** Escolher o gateway é, portanto, uma tarefa do início do projeto, no caminho crítico. Os critérios são Pix Automático, cartão recorrente, SDK ou checkout utilizável em Flutter, webhooks e taxas. A compra pelas lojas também entra na primeira versão, onde exigido.
- **Gateway próprio** (principal): Pix Automático e cartão recorrente, com checkout dentro do app. A confirmação chega por webhook numa Edge Function. O código fica atrás de uma interface de "provedor de pagamento" para trocar de gateway sem reescrever o app.
- **Lojas** (secundário, só onde exigido): compra integrada nas lojas, com validação de recibo e notificações de servidor das lojas alimentando a mesma tabela. No iOS, as duas opções aparecem lado a lado, conforme as regras da Apple para o Brasil.
- Recorrência mensal, trimestral ou anual, conforme o plano. Pix Automático e cartão recorrente precisam suportar os três ciclos no gateway escolhido.
- Cancelamento: o premium vale até o fim do período pago; falha de cobrança dá 3 dias de tolerância.
- Referência de margem (estimativa de 30/11/2026): com taxa média de pagamento de ~5,6%, impostos de ~6% (Simples Nacional, a confirmar com contador) e ~R$ 0,50 de infraestrutura por usuário, sobram ~R$ 25,92 por assinante do plano mensal. No iOS, o pagamento pelo gateway próprio ainda paga a comissão de 10% da Apple; a economia real está no Android com Pix.

## 10. Dados e privacidade

- Consentimentos registrados com data, versão do texto e finalidade. O compartilhamento com o médico exige consentimento separado, dado no momento do vínculo.
- O paciente pode exportar todos os seus dados (JSON/PDF) e excluir a conta. A exclusão apaga os dados de saúde e desfaz vínculos.
- Analytics de produto sem dados de saúde e sem identificadores de anúncio. Nenhum SDK de publicidade.
- Logs de acesso do médico aos dados de cada paciente (quem viu o quê e quando).

## 10.1 Decisões do Claude (revisáveis)

- **Offline:**
  - Registros rápidos (aplicação, água, sintomas, peso, refeição feita, treino feito) funcionam sem internet, com uma fila local que sincroniza depois. Em caso de conflito, prevalece o registro mais recente.
  - Planos, relatórios e vínculo precisam de conexão.
- **Vínculo com o médico:**
  - O médico vê o histórico completo do paciente desde o início do tratamento no app; isso fica explícito no texto do consentimento.
  - O paciente pode ter até 3 médicos vinculados ao mesmo tempo.
  - O médico não precisa aceitar o vínculo.
  - Só médicos com CRM verificado recebem vínculos (o código só funciona após a verificação).
- **Exclusão de conta:**
  - Apaga os dados de saúde, os PDFs armazenados e os vínculos.
  - Registros de consentimento, logs de acesso e registros de pagamento são mantidos apenas pelo prazo legal, sem dados de saúde.
  - Antes de confirmar a exclusão, o paciente é avisado de que PDFs já baixados pelo médico ficam fora do controle do app.
  - O papel jurídico de cada parte (empresa e médico) no tratamento dos dados deve ser validado com advogado antes do lançamento; isso não bloqueia o desenvolvimento.

## 11. Deixado para quem for construir

- Gerenciamento de estado e estrutura de pastas no Flutter; bibliotecas de gráficos e de PDF.
- Design visual (paleta, tipografia, ícones), seguindo um tom acolhedor e de saúde.
- Estratégia de testes, CI e ambientes (dev/produção).
- Detalhes de modelagem das tabelas, além das entidades descritas aqui.
- Método de verificação de CRM após a primeira versão (manual no início).

## 12. Decisões futuras (não bloqueiam o início)

- Nome e marca do produto.
- Recrutar nutricionista, educador físico e médico consultor para revisar o conteúdo e os limites dos alertas.
