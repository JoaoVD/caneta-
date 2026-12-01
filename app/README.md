# Caneta+ (app do paciente)

Flutter + Riverpod + go_router + drift. Marca em `../design/` (tokens em `lib/tema/tokens.dart`).

## Como rodar

```bash
flutter pub get
flutter analyze
flutter test
cp env/exemplo.json.txt env/dev.json   # preencha a URL e a chave anônima
flutter run --dart-define-from-file=env/dev.json
```

`env/*.json` não é versionado (segredos); só o modelo `env/exemplo.json.txt`
vai para o repositório. Sem a configuração o app para na abertura com uma
mensagem dizendo o que falta.

## Notas

- Testes leem `../design/tokens.json`; rode-os de dentro de `app/`.
- Fonte: Plus Jakarta Sans vem embutida em `assets/fontes/` (arquivo variável oficial do repositório `google/fonts`, com a licença `OFL.txt`); `temaCanetaPlus()` a usa sem baixar nada. Nos testes o Flutter desenha com a fonte de teste; tamanhos, pesos e alturas são os mesmos.
- O Flutter atual separa o Material no pacote `material_ui`; importe `package:material_ui/material_ui.dart` (o `package:flutter/material.dart` está obsoleto).
- Os arquivos gerados do drift (`lib/dados/local/banco.g.dart`) são versionados para o app compilar sem etapa de geração. Ao mudar `lib/dados/local/tabelas.dart` ou `banco.dart`, rode `dart run build_runner build` e commite o resultado.
- Sincronização: `lib/dados/sync/`. A fila guarda um item por registro; o `Sincronizador` lê a linha atual ao enviar (upsert idempotente por `id`; sintomas por `paciente_id,dia`). O app usa o fuso do aparelho: instantes ficam em UTC no banco local e `soData`/`mesmoDia` convertem com `toLocal()`.
- Banco local ainda não publicado — a partir da primeira versão publicada, toda mudança de esquema sobe schemaVersion com migração.
- Inicialização (`lib/inicializacao.dart`): um `BancoLocal.arquivo()` (`caneta_plus.sqlite`, via `drift_flutter`), um `Sincronizador` e `GatilhosSync` ligados ao abrir. Nada é enviado antes do consentimento de uso (`syncLiberadoProvider`: conta `pronto` ou onboarding depois do passo 1). Ao sair da conta, o app tenta uma rodada de envio antes de apagar os dados locais; `ContaRepositorio.pendentesDeEnvio()` diz quantos registros ainda não chegaram ao servidor.
- Sair da conta: Perfil › "Sair da conta" pede confirmação e, se houver registros que não chegaram ao servidor, diz quantos serão perdidos. O logout do Google é feito mesmo depois de reabrir o app (o plugin é iniciado antes, se configurado).
- Histórico do servidor (`lib/dados/sync/historico.dart`): quando a conta fica `pronto` (ao abrir o app ou ao fim do onboarding) e há internet, o app baixa as aplicações das últimas 6 semanas, os pesos das últimas 12 e a água e os sintomas de hoje do paciente atual. Entram como já enviados, sem passar pela fila, e nunca sobrescrevem um registro com envio pendente. Depois os lembretes são reagendados.
- Lembretes: um único caminho (`reagendarComDadosDoAparelho`), um reagendamento de cada vez; roda ao abrir, ao voltar do segundo plano com a conta pronta, ao registrar aplicação, ao mudar o tratamento (Perfil › Seu tratamento) e ao mudar o retorno.
- Confirmação de e-mail ("Confirm email" no Supabase) pode ficar ligada: sem sessão depois de criar a conta, o app avisa que mandou o link e leva à tela Entrar. A recuperação de senha ainda **não** trata o link de volta no app (pendência de lançamento em `docs/superpowers/notes/2026-12-01-etapa-2-textos-para-revisar.md`).
- Onboarding (`lib/telas/onboarding/`): o passo e as respostas ficam no `Cache` local (`onboarding:<pacienteId>`); o app retoma do último passo salvo. Precisa de conexão (cada passo grava no servidor por upsert); os registros depois do onboarding funcionam offline.

## Login com Google e Apple — o que o dono do produto precisa fazer

O código já está pronto (`lib/dados/repositorios/login_social.dart`,
`ContaRepositorio.entrarComGoogle()` / `entrarComApple()`). Falta criar as
credenciais nas contas da empresa e colar cada valor no lugar certo. Nenhum
ID ou chave real vai para o repositório.

Como funciona: o app abre a janela nativa (Google no iOS e no Android; Apple
só no iOS), recebe um token assinado pela empresa e o entrega ao Supabase
(`signInWithIdToken`). Quem entra pela primeira vez ganha um perfil de
**paciente** (o gatilho `ao_criar_usuario` usa `paciente` quando não há
`papel` nos metadados) com o nome que o Google manda (`full_name`/`name`); a
Apple só manda o nome no primeiro login, e o app o grava em `perfis` se
ainda estiver vazio. A Apple manda o nome **só na primeira autorização**:
se ele se perder (falha de rede nesse primeiro login, por exemplo), a
pessoa pode remover o Caneta+ em Ajustes → [seu nome] → Iniciar sessão com
a Apple e entrar de novo para a Apple mandar o nome outra vez; sem nome, a
saudação da tela Hoje fica neutra. Depois disso o app segue o fluxo de sempre: onboarding
se faltar, ou a tela Hoje.

**Por que a Apple só no iOS:** no iPhone o login da Apple é nativo e a App
Store exige essa opção quando o app oferece login do Google. No Android ele
seria uma página web (precisa de URL de retorno e outro fluxo); quem usa
Android já tem conta Google, então ficou de fora.

### 1. Google Cloud (console.cloud.google.com)

1. Crie (ou escolha) um projeto para o Caneta+.
2. **APIs e serviços → Tela de consentimento OAuth** (Google Auth Platform):
   tipo **Externo**; nome do app "Caneta+", e-mail de suporte, logo,
   domínio, links da Política de Privacidade e dos Termos; escopos só
   `openid`, `email` e `profile`. Publique (status "Em produção").
3. **Credenciais → Criar credenciais → ID do cliente OAuth**, três vezes:
   - **Aplicativo da Web** (nome: "Caneta+ Supabase"). Em "URIs de
     redirecionamento autorizados" coloque
     `https://SEU-PROJETO.supabase.co/auth/v1/callback`. Guarde o **ID do
     cliente** e o **segredo do cliente** — vão para o Supabase e o ID vai
     para `GOOGLE_WEB_CLIENT_ID`.
   - **Android**: pacote `br.com.canetaplus.caneta_plus` e a **impressão
     digital SHA-1** do certificado. Faça para cada certificado usado:
     o de depuração (`keytool -list -v -keystore ~/.android/debug.keystore
     -alias androiddebugkey -storepass android`), o de upload/release e o
     da **Play Console → Integridade do app → Assinatura de apps** (o
     Google assina o app publicado com outra chave). Este cliente não tem
     valor para colar: o Google reconhece o app pelo pacote + SHA-1.
   - **iOS**: ID do pacote `br.com.canetaplus.canetaPlus`. Guarde o **ID do
     cliente** (vai para `GOOGLE_IOS_CLIENT_ID`) e o **ID do cliente
     invertido** (`com.googleusercontent.apps.…`, vai para o Xcode, passo 4).

### 2. Apple Developer (developer.apple.com → Certificates, IDs & Profiles)

1. **Identifiers → App IDs →** `br.com.canetaplus.canetaPlus`: marque
   **Sign in with Apple** (Enable as a primary App ID) e salve. Gere de novo
   os perfis de provisionamento (o app já pede essa permissão em
   `ios/Runner/Runner.entitlements`; sem ela a assinatura falha).
2. **Identifiers → Services IDs → +**: por exemplo
   `br.com.canetaplus.canetaPlus.login`; marque Sign in with Apple →
   Configure: App ID principal acima; domínio `SEU-PROJETO.supabase.co`;
   Return URL `https://SEU-PROJETO.supabase.co/auth/v1/callback`. (Só é
   usado pelo fluxo web; o app usa o login nativo, mas o Supabase pede.)
3. **Keys → +**: nome "Caneta+ Sign in with Apple", marque **Sign in with
   Apple** → Configure → App ID principal. Baixe o arquivo **.p8** (só dá
   para baixar uma vez; guarde num cofre de senhas) e anote o **Key ID**.
4. Anote o **Team ID** (canto superior direito da conta, ou Membership).

### 3. Supabase (painel → Authentication → Sign In / Providers)

- **Google**: ative. *Client IDs*: cole o ID do cliente **Web** e o ID do
  cliente **iOS**, separados por vírgula (Web primeiro). *Client Secret*:
  o segredo do cliente Web. Deixe **Skip nonce checks desligado**: o app
  manda ao Google o hash de um nonce (um por abertura do app) e ao Supabase
  o nonce original, que o Supabase confere.
- **Apple**: ative. *Client IDs*: o ID do pacote
  `br.com.canetaplus.canetaPlus` (login nativo) e o Service ID do passo 2.2,
  separados por vírgula. *Secret Key (for OAuth)*: o segredo JWT gerado a
  partir do .p8 + Team ID + Key ID + Service ID (o próprio painel do
  Supabase indica a ferramenta para gerar; vale por 6 meses — anote a data
  para renovar). O login nativo do iPhone não depende desse segredo, mas o
  provedor não salva sem ele.
- **Authentication → URL Configuration**: nada a mudar para o login nativo.

### 4. Valores no app (nunca versionados)

`env/dev.json` (e o de produção), a partir de `env/exemplo.json.txt`:

| Chave | Valor |
|---|---|
| `GOOGLE_WEB_CLIENT_ID` | ID do cliente **Web** (passo 1.3) |
| `GOOGLE_IOS_CLIENT_ID` | ID do cliente **iOS** (passo 1.3) |

iOS: copie `ios/Flutter/Google.xcconfig.exemplo` para
`ios/Flutter/Google.xcconfig` e troque pelo **ID do cliente iOS invertido**.
Ele vira o esquema de URL em `Info.plist` (`$(GOOGLE_REVERSED_CLIENT_ID)`),
por onde o Google devolve o login ao app. **Sempre que os IDs do Google
estiverem preenchidos, o build de iOS precisa do `Google.xcconfig`**: sem o
esquema de URL o SDK do Google derruba o app ao tocar no botão.

O botão do Google só aparece com a configuração completa
(`GOOGLE_WEB_CLIENT_ID`, e no iOS também `GOOGLE_IOS_CLIENT_ID`); sem ela,
fica só o login por e-mail (e a Apple, no iOS).

**Time pessoal gratuito da Apple:** contas sem o Apple Developer Program
não conseguem assinar com a permissão Sign in with Apple. Para rodar em
Debug assim, apague localmente a linha `CODE_SIGN_ENTITLEMENTS =
Runner/Runner.entitlements;` da configuração Debug em
`ios/Runner.xcodeproj/project.pbxproj` (ou limpe "Code Signing
Entitlements" no Xcode) e não commite essa mudança; o botão da Apple
aparece, mas o login dela falha.

Android: nada a colar; só o cliente Android com o SHA-1 certo no Google
Cloud. Apple: nada a colar no app; só a permissão no App ID.

### Conferir

No iPhone: "Continuar com o Google" e "Continuar com a Apple" na
Boas-vindas e em Entrar; no Android, só Google. Fechar a janela não mostra
erro. Se o botão do Google não aparecer, faltam IDs em `env/*.json`. Se aparecer
"Não foi possível entrar. Tente de novo.", confira: SHA-1
(Android), ID invertido no `Google.xcconfig` (iOS), IDs no Supabase e se o
provedor está ativo.

### Marcas de terceiros

`lib/telas/comum/botoes_marcas.dart` é a única exceção à regra "cores só de
tokens": o "G" do Google e o logo da Apple usam as cores e proporções
oficiais (o "G" vem do SVG das diretrizes do Google; o logo da Apple é o
`AppleLogoPainter` do pacote `sign_in_with_apple`). Google: fundo branco,
borda `#747775`, texto `#1F1F1F`, fonte Roboto. Apple: fundo preto, logo e
texto brancos, fonte do sistema. Os dois botões têm o mesmo tamanho (a
Apple pede destaque igual ao dos outros logins).
