# Etapa 2 — App do paciente: núcleo do dia a dia — Plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** App Flutter do paciente com cadastro, onboarding, tela Hoje, caneta (registro, rodízio, lembretes), sintomas com sinais de alarme, peso, água, vínculo com médico e funcionamento offline dos registros rápidos.

**Architecture:** App em `app/` com camadas simples: `dominio/` (regras puras em Dart, sem Flutter), `dados/` (Supabase + banco local drift + fila de sincronização), `telas/` (widgets + Riverpod). Todo registro rápido é gravado primeiro no banco local com UUID gerado no aparelho e enviado ao Supabase por um sincronizador idempotente (upsert por `id`). Uma migração nova no Supabase guarda preferências do paciente, parâmetros de conteúdo e a lista fechada de sinais de alarme.

**Tech Stack:** Flutter estável ≥ 3.24 / Dart ≥ 3.5; `supabase_flutter`, `flutter_riverpod`, `go_router`, `drift` + `sqlite3_flutter_libs`, `flutter_local_notifications` + `timezone` + `flutter_timezone`, `google_fonts`, `intl`, `uuid`, `connectivity_plus`; testes com `flutter_test` e `mocktail`. Backend: PostgreSQL/Supabase (harness da etapa 1).

**Spec:** `docs/superpowers/specs/2026-11-30-app-acompanhamento-glp1-design.md` (seções 3, 5, 6.1, 6.2, 6.3, 6.4, 8, 10, 10.1). **Telas aprovadas:** canvas "Caneta+ — Telas" (Boas-vindas, Seu tratamento, Hoje, Caneta, Sintomas). **Marca:** `design/README.md` e `design/tokens.json`.

## Global Constraints

- Tudo em português do Brasil; textos das telas exatamente como nas telas aprovadas quando existirem lá.
- Cores, fontes, espaçamentos e raios **somente** de `design/tokens.json` (via `lib/tema/tokens.dart`); fonte Plus Jakarta Sans.
- Alvos de toque ≥ 44 pt; a interface funciona com fonte grande do sistema (até 200%) sem cortar texto; nada comunicado só por cor; sem emoji.
- `accent` (#FF5A47) nunca com texto branco e nunca como cor de texto; `danger` (#B42318) só para alarmes e erros, sempre com ícone e texto.
- O app **nunca** sugere, calcula ou altera dose; dose é texto copiado da receita (`dose_texto`).
- Sinais de alarme mostram na hora: "Procure atendimento médico agora." e funcionam offline.
- Metas (água) e textos de conteúdo vêm do backend (`parametros`, `sinais_alarme`), não fixados no código; o app guarda a última cópia para uso offline.
- Registros rápidos (aplicação, água, sintomas, peso) funcionam offline; conflito: o registro mais recente prevalece.
- Consentimento `uso_app` registrado no onboarding com a versão `termos-2026-11-30` antes de qualquer dado de saúde ser enviado.
- Só maiores de 18 anos: a mesma regra do banco (`nascimento <= hoje − 18 anos`, por data).
- Recursos premium (alimentação, treino, relatórios) **não** entram nesta etapa; a tela Hoje não mostra cartões de proteína, refeição ou treino até as etapas 3 e 6.

## Review Focus

1. **Registro duplicado na sincronização** — o mesmo registro enviado duas vezes (rede cai depois do envio, antes da confirmação) não pode virar duas linhas. Teste na Task 4.
2. **Mudança de dia/horário da aplicação** — ao editar o tratamento, os lembretes antigos são cancelados e só os novos ficam agendados. Teste na Task 7.
3. **Onboarding interrompido** — fechar o app no meio do onboarding e abrir de novo retoma do passo onde parou, sem criar tratamento duplicado. Teste na Task 6.
4. **Alarme offline** — marcar um sinal de alarme sem internet mostra o aviso imediatamente e envia depois. Teste na Task 8.
5. **Fuso horário** — lembretes usam o fuso do aparelho; aplicação registrada às 23h30 de quinta conta como quinta. Teste na Task 3.

---

## Estrutura de arquivos

```
supabase/migrations/20261130000007_preferencias_conteudo.sql
supabase/tests/07_preferencias_conteudo.sql
app/
  pubspec.yaml  analysis_options.yaml
  lib/
    main.dart  app.dart  rotas.dart
    tema/tokens.dart  tema/tema.dart
    dominio/datas.dart  dominio/proxima_aplicacao.dart  dominio/rodizio.dart
    dominio/meta_agua.dart  dominio/alarmes.dart  dominio/modelos.dart
    dados/supabase.dart
    dados/local/banco.dart  dados/local/tabelas.dart
    dados/sync/fila.dart  dados/sync/sincronizador.dart  dados/sync/remoto.dart
    dados/repositorios/conta_repositorio.dart  dados/repositorios/registros_repositorio.dart
    dados/repositorios/conteudo_repositorio.dart  dados/repositorios/vinculos_repositorio.dart
    notificacoes/lembretes.dart
    telas/boas_vindas/  telas/conta/  telas/onboarding/  telas/hoje/
    telas/caneta/  telas/sintomas/  telas/peso/  telas/agua/  telas/medicos/
    telas/comum/  (botões, cartões, barra de navegação)
  test/  (espelha lib/)
```

---

### Task 1: Backend — preferências, parâmetros e sinais de alarme

**Files:**
- Create: `supabase/migrations/20261130000007_preferencias_conteudo.sql`, `supabase/tests/07_preferencias_conteudo.sql`

**Interfaces:**
- Produces:
  - `type public.padrao_alimentar as enum ('onivoro','vegetariano','vegano','pescetariano')`; `type public.orcamento as enum ('economico','livre')`; `type public.local_treino as enum ('casa_sem_equipamento','casa_com_equipamento','academia')`; `type public.nivel_treino as enum ('iniciante','intermediario','60_mais')`
  - `public.preferencias(paciente_id uuid pk references pacientes on delete cascade, padrao_alimentar public.padrao_alimentar not null, restricoes text[] not null default '{}', orcamento public.orcamento not null, refeicoes_por_dia smallint not null check (refeicoes_por_dia between 3 and 6), local_treino public.local_treino not null, nivel_treino public.nivel_treino not null, dias_treino smallint not null check (dias_treino between 2 and 4), duracao_treino smallint not null check (duracao_treino in (20,30,45)), limitacoes text[] not null default '{}', atualizado_em timestamptz not null default now())`. RLS: paciente CRUD da própria linha (`using`/`with check`); médico só `select` via `medico_ve_paciente`.
  - `type public.status_conteudo as enum ('rascunho','revisado')`
  - `public.parametros(chave text pk, valor numeric not null, unidade text not null, descricao text not null, status public.status_conteudo not null default 'rascunho')`, seed: `('agua_ml_por_kg', 35, 'ml/kg', 'Meta diária de água por kg de peso', 'rascunho')`, `('agua_ml_min', 1500, 'ml', 'Meta mínima de água', 'rascunho')`, `('agua_ml_max', 3500, 'ml', 'Meta máxima de água', 'rascunho')`.
  - `public.sinais_alarme(codigo text pk, texto text not null, ordem smallint not null, status public.status_conteudo not null default 'rascunho')`, seed: `('dor_abdominal_forte','Dor forte na barriga que não passa',1)`, `('vomitos_sem_hidratar','Vômitos que impedem beber líquidos',2)`, `('dor_febre_ictericia','Dor forte com febre ou pele amarelada',3)`.
  - `parametros` e `sinais_alarme`: leitura por `authenticated`; escrita só `service_role`. Leitura em produção filtrada por `status='revisado'` **no app** só a partir da etapa 7 (até lá o app lê tudo, como rascunho).
  - Trigger `before insert or update on public.sintomas`: todo código em `alarmes` precisa existir em `sinais_alarme` (`'sinal de alarme desconhecido'`).

- [x] **Step 1: Escrever `07_preferencias_conteudo.sql`**: paciente grava e lê as próprias preferências; outro paciente vê 0; médico vinculado vê, desvinculado não; médico não altera; `duracao_treino = 25` → erro de check; `parametros` e `sinais_alarme` legíveis por paciente com os seeds exatos; paciente não altera `parametros`; `insert into sintomas (... alarmes) values (..., '{inexistente}')` → `'sinal de alarme desconhecido'`; com `'{dor_abdominal_forte}'` → aceito.
- [x] **Step 2:** `bash supabase/tests/run.sh` → FAIL em `07`.
- [x] **Step 3:** Implementar a migração.
- [x] **Step 4:** `bash supabase/tests/run.sh` → todos OK.
- [x] **Step 5:** Commit `feat(db): preferências, parâmetros e sinais de alarme`.

---

### Task 2: Projeto Flutter, tema e navegação

**Files:**
- Create: `app/pubspec.yaml`, `app/analysis_options.yaml`, `app/lib/main.dart`, `app/lib/app.dart`, `app/lib/rotas.dart`, `app/lib/tema/tokens.dart`, `app/lib/tema/tema.dart`, `app/lib/telas/comum/botoes.dart`, `app/lib/telas/comum/cartao.dart`, `app/lib/telas/comum/barra_navegacao.dart`, `app/test/tema/tokens_test.dart`, `app/test/telas/comum/botoes_test.dart`, `app/README.md`

**Interfaces:**
- Produces:
  - `class Cores` com `static const Color` para cada cor de `design/tokens.json`, mesmos nomes em camelCase (`primary`, `primaryStrong`, `primarySoft`, `primaryTint`, `accent`, `accentStrong`, `surface`, `card`, `border`, `borderStrong`, `ink`, `inkMuted`, `danger`, `dangerTint`).
  - `class Espacos` (`s1=4, s2=8, s3=12, s4=16, s6=24, s8=32`), `class Raios` (`sm=9, md=18, lg=30, pill=999`).
  - `ThemeData temaCanetaPlus()` em `tema.dart`: `ColorScheme` a partir de `Cores`, `TextTheme` com os 7 estilos do tokens (display, title-1, title-2, body, body-strong, caption, overline) via `google_fonts`.
  - Widgets: `BotaoPrincipal(texto, onPressed)` (fundo `primary`, texto branco, altura 52, pílula), `BotaoAcao` (fundo `accent`, texto `ink`), `BotaoSecundario` (borda `borderStrong`), `CartaoCaneta(child, {cor})` (fundo `card`, borda `border`, raio `md`, padding 16), `BarraNavegacao(indiceAtual)` com 5 itens: Hoje, Caneta, Comer, Treino, Perfil (Comer e Treino abrem uma tela "Em breve" nesta etapa).
  - `GoRouter rotas(Ref ref)` com rotas `/boas-vindas`, `/entrar`, `/criar-conta`, `/onboarding/:passo`, `/hoje`, `/caneta`, `/sintomas`, `/peso`, `/agua`, `/medicos`, `/perfil`, `/em-breve`; redireciona conforme a sessão (Task 5) — nesta task, só as rotas e telas vazias com título.
  - `app/README.md`: como rodar (`flutter pub get`, `flutter test`, `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`).

- [ ] **Step 1: Escrever os testes**: `tokens_test.dart` lê `../design/tokens.json` e verifica que cada cor de lá tem a constante correspondente em `Cores` com o mesmo valor (falha se alguém mudar o JSON sem atualizar o Dart); `botoes_test.dart` verifica altura ≥ 44 de cada botão, cor de texto `ink` no `BotaoAcao`, e que os botões continuam sem overflow com `textScaler` 2.0 em largura 320.
- [ ] **Step 2:** `cd app && flutter test` → FAIL.
- [ ] **Step 3:** Criar o projeto (`flutter create --org br.com.canetaplus --project-name caneta_plus --platforms ios,android app`, depois substituir `lib/`), dependências no `pubspec.yaml`, tema, widgets e rotas.
- [ ] **Step 4:** `flutter analyze` sem avisos e `flutter test` → PASS.
- [ ] **Step 5:** Commit `feat(app): projeto Flutter com tema da marca e navegação`.

---

### Task 3: Regras do domínio (Dart puro)

**Files:**
- Create: `app/lib/dominio/{modelos,datas,proxima_aplicacao,rodizio,meta_agua,alarmes}.dart` e os testes correspondentes em `app/test/dominio/`

**Interfaces:**
- Produces:
  - `enum Frequencia { semanal, diaria }`; `enum LocalAplicacao { abdomeEsq, abdomeDir, coxaEsq, coxaDir, bracoEsq, bracoDir }` com `String get valorBanco` (`'abdome_esq'` …) e `String get rotulo` (`'Abdome esq.'` …).
  - `class Tratamento { String medicamento; String doseTexto; Frequencia frequencia; int? diaSemana; /* 0=domingo … 6=sábado, como no banco */ TimeOfDayLocal horario; DateTime inicio; }` (`TimeOfDayLocal(hora, minuto)` em `modelos.dart`, sem depender de Flutter).
  - `bool eMaiorDeIdade(DateTime nascimento, DateTime hoje)` — mesma regra do banco: `nascimento <= DateTime(hoje.year - 18, hoje.month, hoje.day)` com o mesmo ajuste do Postgres para 29/02 (vira 28/02).
  - `DateTime proximaAplicacao(Tratamento t, {required DateTime agora, DateTime? ultimaAplicacao})` — próxima data/hora local no dia da semana e horário do tratamento (diária: hoje no horário se ainda não passou e não aplicada hoje; senão amanhã). Se a última aplicação aconteceu no dia previsto desta semana (mesmo atrasada), a próxima é na semana seguinte.
  - `LocalAplicacao proximoLocal(List<LocalAplicacao> historicoMaisRecentePrimeiro)` — ordem fixa de rodízio `abdomeEsq, abdomeDir, coxaEsq, coxaDir, bracoEsq, bracoDir`; retorna o seguinte ao último usado; sem histórico → `abdomeEsq`.
  - `int metaAguaMl({required double pesoKg, required double mlPorKg, required int minMl, required int maxMl})` — `pesoKg * mlPorKg` limitado a [min, max] e arredondado para múltiplo de 100.
  - `class SinalAlarme { String codigo; String texto; int ordem; }`; `bool exigeAtendimento(List<String> alarmesMarcados) => alarmesMarcados.isNotEmpty`; `const textoAlarme = 'Procure atendimento médico agora. Seu médico vinculado também será avisado.'`.
  - `bool sugerirModoNausea(int? intensidadeNausea) => (intensidadeNausea ?? 0) >= 2`.

- [ ] **Step 1: Escrever os testes**, incluindo: `eMaiorDeIdade(2008-12-31, 2026-12-30) == false`, `(2008-12-31, 2026-12-31) == true`, `(2008-02-29, 2026-02-28) == false`, `(2008-02-29, 2026-03-01) == true`; semanal quinta 20h com `agora` = terça 1/12/2026 10h → quinta 3/12/2026 20h; com última aplicação quinta 3/12 23h30 e `agora` = sexta 4/12 → quinta 10/12 20h (Review Focus 5); diária 8h com `agora` 9h e sem aplicação hoje → hoje 8h (atrasada), com aplicação hoje → amanhã 8h; rodízio após `abdomeDir` → `coxaEsq`, após `bracoDir` → `abdomeEsq`; meta água 70 kg × 35 = 2450 → 2500; 30 kg → 1500 (mínimo); 120 kg → 3500 (máximo); modo náusea em 2 e 3, não em 0, 1 e `null`.
- [ ] **Step 2:** `flutter test test/dominio` → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** `flutter test test/dominio` → PASS.
- [ ] **Step 5:** Commit `feat(app): regras de domínio (próxima aplicação, rodízio, metas, alarmes)`.

---

### Task 4: Banco local e sincronização

**Files:**
- Create: `app/lib/dados/local/{tabelas,banco}.dart`, `app/lib/dados/sync/{fila,remoto,sincronizador}.dart`, `app/lib/dados/supabase.dart`, testes em `app/test/dados/`

**Interfaces:**
- Consumes: `LocalAplicacao`, `Frequencia` (Task 3).
- Produces:
  - Tabelas drift: `Aplicacoes`, `Sintomas`, `Pesos`, `Agua` (mesmas colunas do Supabase; `id` texto UUID v4 gerado no aparelho; `sincronizado` bool), `Fila(id autoincrement, tabela text, registroId text, operacao text /* 'upsert' | 'delete' */, criadoEm datetime, tentativas int)`, `Cache(chave text pk, json text, atualizadoEm datetime)`.
  - `abstract class Remoto { Future<void> upsert(String tabela, Map<String, dynamic> linha, {String? onConflict}); Future<void> excluir(String tabela, String id); }` e `class RemotoSupabase implements Remoto` (usa `onConflict: 'id'`; para `sintomas`, `'paciente_id,dia'`).
  - `class Sincronizador { Sincronizador(BancoLocal banco, Remoto remoto); Future<ResultadoSync> sincronizar(); }` — envia a fila em ordem de `id`; remove o item só após sucesso; em erro de rede para e mantém o restante; em erro permanente (violação de check/RLS) marca `tentativas` e segue; após 5 tentativas, move para um registro de falhas visível em log de desenvolvimento.
  - `ResultadoSync { int enviados; int pendentes; int falhas; }`.
  - Disparo: ao abrir o app, ao voltar do segundo plano, quando `connectivity_plus` informar conexão e após cada novo registro.

- [ ] **Step 1: Escrever os testes** com `Remoto` falso (mocktail) e drift em memória: registro entra na fila e é enviado; remoto falha por rede no 2º item → 1 enviado, 2 pendentes, ordem preservada; **o mesmo item enviado duas vezes resulta em uma chamada `upsert` com o mesmo `id`** (Review Focus 1 — o upsert idempotente no servidor garante uma linha); erro permanente não trava a fila; sintomas do mesmo dia editado offline duas vezes → um único upsert com os valores mais recentes (a fila coalesce por `registroId`).
- [ ] **Step 2:** `flutter test test/dados` → FAIL.
- [ ] **Step 3:** Implementar (rodar `dart run build_runner build` para o drift).
- [ ] **Step 4:** `flutter test test/dados` → PASS.
- [ ] **Step 5:** Commit `feat(app): banco local e sincronização idempotente`.

---

### Task 5: Conta (e-mail e senha) e Boas-vindas

**Files:**
- Create: `app/lib/dados/repositorios/conta_repositorio.dart`, `app/lib/telas/boas_vindas/boas_vindas_tela.dart`, `app/lib/telas/conta/{entrar_tela,criar_conta_tela}.dart`, testes de widget em `app/test/telas/`
- Modify: `app/lib/rotas.dart`

**Interfaces:**
- Produces:
  - `abstract class ContaRepositorio { Stream<EstadoConta> estado(); Future<void> criarConta({required String nome, required String email, required String senha}); Future<void> entrar(String email, String senha); Future<void> sair(); Future<void> redefinirSenha(String email); }`; `enum EstadoConta { deslogado, onboardingPendente, pronto }` — `pronto` quando existem linhas em `pacientes`, `tratamentos` (ativo) e `preferencias`.
  - `criarConta` envia `data: {'papel': 'paciente', 'nome': nome}` no cadastro.
  - Redirecionamento do `GoRouter`: `deslogado` → `/boas-vindas`; `onboardingPendente` → `/onboarding/<passo salvo>`; `pronto` → `/hoje`.
  - Boas-vindas exatamente como a tela aprovada (título, 3 benefícios, "Começar", "Já tenho conta", aviso de 18+ e de que não substitui o médico).
  - Erros do Supabase traduzidos: credenciais inválidas → "E-mail ou senha incorretos."; e-mail já usado → "Já existe uma conta com este e-mail."; sem internet → "Sem conexão. Tente de novo quando estiver online."

- [ ] **Step 1: Escrever testes de widget** com `ContaRepositorio` falso: Boas-vindas mostra os textos aprovados e "Começar" leva a `/criar-conta`; criar conta com senha < 8 caracteres mostra "Use pelo menos 8 caracteres."; erro de credencial mostra a mensagem traduzida; cada estado de conta leva à rota certa.
- [ ] **Step 2:** `flutter test test/telas/conta test/telas/boas_vindas` → FAIL.
- [ ] **Step 3:** Implementar.
- [ ] **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): conta com e-mail e senha e tela de boas-vindas`.

---

### Task 6: Onboarding (7 passos)

**Files:**
- Create: `app/lib/telas/onboarding/{onboarding_controlador,passo_consentimento,passo_dados,passo_tratamento,passo_alimentacao,passo_treino,passo_medico,passo_concluido}.dart`, testes em `app/test/telas/onboarding/`

**Interfaces:**
- Consumes: `eMaiorDeIdade` (Task 3), `ContaRepositorio` (Task 5), `VinculosRepositorio.vincular` (Task 11 — nesta task o passo do médico só permite "Pular" e "Tenho um código" chamando uma função injetada).
- Produces:
  - Passos e ordem: 1 consentimento LGPD (texto separado dos termos, checkbox obrigatório, chama `registrar_consentimento('uso_app','termos-2026-11-30')`); 2 dados (sexo, data de nascimento, altura, peso atual, peso de partida opcional, cintura opcional → `pacientes` + primeiro `pesos`); 3 tratamento (tela aprovada "Seu tratamento": medicamento em chips Semaglutida/Tirzepatida/Liraglutida/Outro, dose prescrita com o aviso "Copie da sua receita. O app nunca sugere nem altera doses.", frequência, dia e horário, data de início → `tratamentos`); 4 alimentação (padrão, restrições, orçamento, refeições/dia → `preferencias`); 5 treino (local, nível, dias, duração, limitações → `preferencias`); 6 médico (código opcional); 7 concluído → `/hoje`.
  - Barra "Passo N de 7" como na tela aprovada.
  - `OnboardingControlador` salva o passo atual e as respostas no `Cache` local a cada avanço; ao reabrir, retoma do último passo salvo; cada gravação remota é upsert (pacientes por `id`, tratamento por id gerado no aparelho e reutilizado), para que repetir um passo não duplique (Review Focus 3).
  - Menor de 18 no passo 2 → mensagem "O Caneta+ é para maiores de 18 anos." e não avança.

- [ ] **Step 1: Escrever testes**: não avança do passo 1 sem marcar o consentimento; menor de 18 bloqueado; frequência semanal exige dia; **interromper no passo 4, recriar o controlador a partir do cache → volta ao passo 4 com as respostas anteriores, e concluir de novo chama o upsert de tratamento com o mesmo id**; textos da tela de tratamento iguais aos aprovados.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): onboarding em 7 passos com retomada`.

---

### Task 7: Caneta — registro, rodízio e lembretes

**Files:**
- Create: `app/lib/telas/caneta/{caneta_tela,registrar_aplicacao_folha}.dart`, `app/lib/notificacoes/lembretes.dart`, `app/lib/dados/repositorios/registros_repositorio.dart`, testes

**Interfaces:**
- Consumes: `proximaAplicacao`, `proximoLocal` (Task 3); `BancoLocal`, `Sincronizador` (Task 4).
- Produces:
  - `RegistrosRepositorio` com `Future<void> registrarAplicacao({required DateTime em, required String doseTexto, required LocalAplicacao local})`, `Stream<List<Aplicacao>> aplicacoes()`, e equivalentes para sintomas, pesos e água (usados nas Tasks 8–10). Tudo grava local + fila + dispara sincronização.
  - Tela Caneta como a aprovada: cartão "Próxima aplicação" com adesão "X de Y" (aplicações registradas ÷ aplicações previstas desde o início, limitado às últimas 6 semanas), botão de ação "Registrar aplicação", grade de rodízio com "sugerido" e "última", histórico com selo "No horário" (até 2h depois), "No dia" (mesmo dia) ou "Atrasada".
  - Folha de registro: data/hora (padrão agora), local (padrão sugerido), dose (padrão a do tratamento, editável só como texto).
  - `class Lembretes { Future<void> reagendar(Tratamento t, {DateTime? ultimaAplicacao, DateTime? proximoRetorno}); }` — cancela **todos** os lembretes do app e agenda: aplicação (semanal: no dia/horário; diária: todo dia), lembrete de atraso 2h depois se não houver registro, e retorno 2 dias antes e no dia às 9h. Usa `flutter_timezone` + `timezone`. Textos: "Hora da sua aplicação" / "Registre no Caneta+ quando aplicar."; "Consulta de retorno em 2 dias"; "Consulta de retorno hoje".
  - `reagendar` é chamado ao concluir o onboarding, ao editar o tratamento, ao registrar aplicação e ao receber nova data de retorno.

- [ ] **Step 1: Escrever testes**: registrar aplicação aparece no histórico e entra na fila; adesão 5 de 6; selos de pontualidade nos três casos; **`reagendar` após mudar de quinta para sábado deixa só os lembretes de sábado** (plugin de notificações falso que registra agendamentos e cancelamentos — Review Focus 2); retorno agenda 2 lembretes.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): caneta com registro, rodízio e lembretes`.

---

### Task 8: Sintomas e sinais de alarme

**Files:**
- Create: `app/lib/telas/sintomas/sintomas_tela.dart`, `app/lib/dados/repositorios/conteudo_repositorio.dart`, testes

**Interfaces:**
- Consumes: `exigeAtendimento`, `textoAlarme`, `sugerirModoNausea` (Task 3); `RegistrosRepositorio` (Task 7).
- Produces:
  - `ConteudoRepositorio` com `Future<List<SinalAlarme>> sinaisAlarme()` e `Future<Map<String, double>> parametros()` — buscam do Supabase, guardam em `Cache` e, offline, devolvem a última cópia; sem cópia e sem internet, usam uma cópia embutida idêntica ao seed da Task 1 (para o alarme nunca faltar).
  - Tela como a aprovada: legenda 0–3; náusea, vômito, intestino preso, azia, cansaço (e, ao rolar, tontura, falta de apetite, diarreia) com botões 0–3 (alvos 44 pt, com rótulo acessível "Náusea: 2 de 3"); cartão "modo dia de náusea" quando `sugerirModoNausea` (nesta etapa leva à tela "Em breve"); bloco "Sinais de alarme" em `dangerTint` com checkboxes da lista; ao marcar qualquer um, aviso imediato com `textoAlarme` e botão "Ligar 192"; "Salvar registro" faz upsert do dia.

- [ ] **Step 1: Escrever testes**: salvar grava um registro por dia (editar o mesmo dia substitui); **sem internet e sem cache, marcar alarme mostra o aviso com o texto exato e o registro fica na fila** (Review Focus 4); náusea 2 mostra o cartão do modo náusea; leitores de tela anunciam a intensidade.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): registro de sintomas com sinais de alarme offline`.

---

### Task 9: Peso e água

**Files:**
- Create: `app/lib/telas/peso/peso_tela.dart`, `app/lib/telas/agua/agua_tela.dart`, testes

**Interfaces:**
- Consumes: `metaAguaMl` (Task 3), `ConteudoRepositorio.parametros` (Task 8), `RegistrosRepositorio` (Task 7).
- Produces:
  - Peso: registrar peso (30–400 kg, uma casa decimal, vírgula) e cintura opcional; gráfico simples de evolução (linha em `primary`); sem comemorações nem mensagens sobre emagrecer.
  - Água: meta do dia via `metaAguaMl` com parâmetros do backend e o peso mais recente; botões +200, +250, +500 ml; desfazer o último toque por 5 s; total do dia; meta ajustável pelo paciente (guardada localmente, sobrepõe a calculada).

- [ ] **Step 1: Escrever testes**: peso "84,6" aceito e "500" recusado com "Informe um peso entre 30 e 400 kg."; água soma os toques e o desfazer remove só o último; meta com parâmetros 35/1500/3500 e peso 70 = 2.500 ml; meta ajustada pelo paciente prevalece.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): registro de peso e água`.

---

### Task 10: Tela Hoje

**Files:**
- Create: `app/lib/telas/hoje/hoje_tela.dart`, testes

**Interfaces:**
- Consumes: Tasks 3, 7, 8, 9.
- Produces: tela como a aprovada, **sem** os cartões de proteína, almoço e treino (entram nas etapas 3 e 6): saudação com nome e "dia, data · semana N" (semana do tratamento desde `inicio`), cartão de próxima aplicação (atrasada → "Aplicação atrasada" com botão de ação "Registrar agora"), cartão de água com "+ 250 ml", cartão "Como você está hoje?", lembrete de peso semanal quando faz 7+ dias do último, e barra de navegação. Indicador discreto "Sem conexão — seus registros serão enviados depois" quando houver fila pendente offline.

- [ ] **Step 1: Escrever testes**: semana N correta; aplicação atrasada muda o cartão; "+ 250 ml" soma no cartão; indicador offline aparece só com fila pendente e sem conexão; layout sem overflow em 320 px com fonte 200%.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): tela Hoje`.

---

### Task 11: Meus médicos

**Files:**
- Create: `app/lib/dados/repositorios/vinculos_repositorio.dart`, `app/lib/telas/medicos/{medicos_tela,vincular_folha}.dart`, testes
- Modify: `app/lib/telas/onboarding/passo_medico.dart` (usa `VinculosRepositorio.vincular`)

**Interfaces:**
- Produces:
  - `VinculosRepositorio`: `Future<void> vincular(String codigo)` (RPC `vincular_medico(codigo, 'compartilhar-2026-11-30')`), `Future<void> desvincular(String medicoId)` (RPC `desvincular_medico`), `Stream<List<MedicoVinculado>> medicos()` (`vinculos` ativos + `medicos` + `perfis`: nome, especialidade, próximo retorno).
  - Tela: lista de médicos com próximo retorno; "Adicionar médico" abre folha com campo de código e o texto de consentimento: "Ao vincular, este médico poderá ver seus registros de aplicações, sintomas, peso e água desde o início do tratamento. Você pode desvincular quando quiser."; "Desvincular" pede confirmação.
  - Mensagens do banco exibidas como estão: "código inválido ou médico não verificado", "médico já vinculado", "limite de 3 médicos" (com a primeira letra maiúscula).
  - Ao receber `proximo_retorno`, chama `Lembretes.reagendar`.

- [ ] **Step 1: Escrever testes** com repositório falso: vincular com sucesso mostra o médico; cada erro mostra a mensagem; desvincular exige confirmação; nova data de retorno dispara `reagendar`.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): vínculo com médicos`.

---

### Task 12: Entrar com Google e Apple

**Files:**
- Modify: `app/lib/dados/repositorios/conta_repositorio.dart`, `app/lib/telas/conta/entrar_tela.dart`, `app/lib/telas/boas_vindas/boas_vindas_tela.dart`; configuração nativa em `app/ios/` e `app/android/`

**Interfaces:**
- Produces: `Future<void> entrarComGoogle()` e `Future<void> entrarComApple()` (login nativo + `signInWithIdToken` do Supabase); botões nas telas de entrar e boas-vindas seguindo as regras visuais de cada empresa; o nome vem de `full_name`/`name` (já tratado no banco).
- **Depende do dono do produto:** IDs de cliente do Google, Service ID e chave da Apple, configurados no Supabase. Sem essas credenciais, a task para em `BLOCKED` com a lista do que falta.

- [ ] **Step 1: Escrever testes** de widget com repositório falso: os botões aparecem, chamam o método certo e mostram erro traduzido em falha.
- [ ] **Step 2:** → FAIL. **Step 3:** Implementar. **Step 4:** → PASS.
- [ ] **Step 5:** Commit `feat(app): entrar com Google e Apple`.

---

## Fora desta etapa

Alimentação e treino (etapa 3), painel do médico e alertas (etapa 4), relatórios (etapa 5), assinatura e bloqueio premium (etapa 6), exclusão/exportação de conta, revisão profissional do conteúdo e publicação (etapa 7).

## Andamento

- Task 1 concluída e revisada em 30/11/2026 (commit `5f8d374`).
- Tasks 2–12 aguardam um ambiente com Flutter (ver abaixo).

## Ambiente necessário

As Tasks 2–12 precisam do Flutter SDK e de acesso a `pub.dev`. Este ambiente não tem nenhum dos dois hoje: é preciso liberar a instalação de pacotes nas configurações (vale para um chat novo) ou rodar numa máquina com Flutter. A Task 1 roda aqui com o harness da etapa 1.
