# Foto do prato

Data: 09/12/2026 · Design: seção 6.3 ("Foto do prato") e 10 do design revisado · Comparação de fornecedores: conversa de 09/12/2026, resumida em `docs/superpowers/notes/2026-12-09-foto-do-prato-decisoes.md`

A pessoa fotografa o prato e o app responde "esse prato está bom de proteína?", com os itens reconhecidos, os gramas e a proteína de cada um, editáveis, e registra a refeição. Entra pelo "Comi outra coisa" do cartão "O que eu como agora?".

## Arquitetura

```
App ──foto (JPEG ≤ 1024 px)──► Edge Function `analisar-prato` ──► Vertex AI Gemini Flash (southamerica-east1)
                                   │  1. reservar_analise_prato()  (limite do gratuito)
                                   │  2. modelo devolve itens + gramas (JSON com esquema)
                                   │  3. proteína pela TACO (tabela `alimentos`) quando o item é conhecido
                                   ▼
                               itens, totais e fotos restantes  ──► App (pessoa ajusta e registra)
```

- **A foto não é guardada** em lugar nenhum: vai na requisição, é analisada e descartada. Nada de foto em log.
- **A IA só identifica e estima gramas.** Para itens da tabela `alimentos` (TACO), a proteína é calculada pelo banco; para os demais, vale a estimativa da IA, marcada como estimativa. Carboidrato, gordura e calorias vêm da IA e aparecem em segundo plano.
- **Fornecedor atrás de uma interface** dentro da função (`Reconhecedor`), para trocar sem mexer no app.
- **Consentimento próprio** (`analise_foto`) antes da primeira foto, registrado com versão e data; sem ele a função responde 403 e o app mostra o pedido.
- **Limite do gratuito** no servidor: `fotos_prato_semana_gratis` (parâmetro, 3). Premium sem limite. Cada análise grava só (pessoa, data) em `analises_prato`, para contar.

## Tarefas

1. [x] Migração + teste: tabela `alimentos` (41 itens da TACO já usados nas receitas), `analises_prato`, parâmetro do limite, `reservar_analise_prato()` e `proteina_dos_itens(jsonb)`.
2. [x] Edge Function `supabase/functions/analisar-prato/` em Deno: núcleo puro testado (pedido ao modelo, leitura da resposta, cálculo), token do Google por conta de serviço, testes com `deno test`.
3. [x] App: domínio `AnalisePrato`, repositório que chama a função, tela `/prato` (tirar foto ou escolher da galeria, carregando, itens editáveis, total, registrar), permissões de câmera e galeria; testes.
4. [x] "Comi outra coisa" passa a oferecer "Fotografar o prato", "Escolher da galeria" e "Registrar sem foto".
5. [x] `bash supabase/tests/run.sh`, `deno test`, `flutter analyze`, `flutter test`.

## Para ligar em produção (dono do produto)

- Projeto no Google Cloud com a Vertex AI ativada e o modelo escolhido disponível em `southamerica-east1`.
- Conta de serviço com o papel "Vertex AI User"; a chave JSON vai em `GOOGLE_SERVICE_ACCOUNT` nos secrets das Edge Functions.
- `supabase functions deploy analisar-prato` e os secrets `GOOGLE_PROJECT_ID`, `GOOGLE_LOCATION` (`southamerica-east1`), `GEMINI_MODELO`.
- Revisão jurídica do texto de privacidade sobre o envio da foto.

## Resultado

- `bash supabase/tests/run.sh`: tudo passa, com o novo `28_foto_do_prato.sql`.
- `cd supabase/functions && deno test --no-prompt`: 21 testes passam (núcleo, token do Google, Vertex, serviço, PostgREST).
- `flutter analyze` sem avisos; `flutter test`: 473 testes passam.
- Não testado de ponta a ponta com o Gemini de verdade: falta o projeto do Google Cloud. Antes de abrir para usuários, rodar a avaliação com 30 a 40 pratos pesados (ver nota de decisões).
