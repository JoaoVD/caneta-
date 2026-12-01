# Etapa 2: textos do app fora das telas aprovadas (para revisar)

Telas aprovadas: Boas-vindas, Seu tratamento, Hoje (Main), Caneta e Sintomas (`design/telas/`). Esta lista traz os textos visíveis no app que **não** aparecem nelas. Alguns vêm do plano ou do spec (marcados *plano*/*spec*). Os outros foram escritos durante a implementação e precisam de revisão de conteúdo e tom antes do lançamento. Os textos jurídicos precisam também de revisão legal.

Levantamento até a Task 8 (commit da fix round 1 da Task 8); seções de Peso e Água acrescentadas na Task 9; vínculo com o médico, Meus médicos e Perfil revistos na Task 11. Fonte: busca de textos em `app/lib/telas`, `app/lib/notificacoes`, `app/lib/dados/repositorios` e `app/lib/dominio`, comparada com o texto das telas aprovadas.

## Regra de conteúdo (nova)

- **Códigos de sinais de alarme nunca são apagados nem renomeados. Para tirar um sinal da lista, mude o `status`.** O app guarda a lista, e registros feitos offline podem levar qualquer código já publicado. Apagar ou renomear um código faria o servidor recusar esses registros. O banco bloqueia `delete`, `truncate` e `update of codigo` em `sinais_alarme` (migração `20261201000014_alarmes_estaveis.sql`, erro 22023). Texto, ordem e status continuam editáveis.
- A cópia embutida no app (`conteudo_repositorio.dart`) é idêntica ao seed. Se o seed mudar, atualize a cópia: um teste compara as duas.

## Jurídico / LGPD (revisão legal)

- Versões de consentimento: `termos-2026-11-30` (uso do app, em `onboarding_remoto.dart`) e `compartilhar-2026-11-30` *plano* (compartilhar com o médico, em `vinculos_repositorio.dart`). A versão provisória `compartilhar-medico-2026-11-30` da Task 6 foi removida.
- Passo 1, consentimento (`passo_consentimento.dart`):
  - "Seus dados, com cuidado"
  - "Antes de começar, veja como o Caneta+ usa o que você registra. Este consentimento é separado dos termos de uso."
  - "Para que usamos" / "Para lembrar você das aplicações e organizar seus registros de peso, sintomas, água, alimentação e treino."
  - "O que guardamos" / "Seus dados de cadastro, do tratamento e os registros que você fizer."
  - "Com quem compartilhamos" / "Com ninguém. Um médico só vê seus dados se você informar o código dele e autorizar."
  - "Seus direitos" / "Você pode exportar ou excluir seus dados quando quiser, em Perfil."
  - "Onde ficam" / "Em servidores no Brasil, em São Paulo."
  - "Concordo com o uso dos meus dados de saúde no Caneta+ para essas finalidades."
  - "Marque a caixa para continuar."
- Vínculo com o médico: passo 6 do onboarding e folha "Vincular médico" usam os mesmos campos (`telas/medicos/campos_vinculo.dart`) e o mesmo `VinculosRepositorio.vincular`:
  - Texto de compartilhamento *plano*: "Ao vincular, este médico poderá ver seus registros de aplicações, sintomas, peso e água desde o início do tratamento. Você pode desvincular quando quiser." (substitui o texto provisório da Task 6.)
  - "Autorizo o compartilhamento com este médico." · "Marque a caixa para vincular."
  - "Código do médico" *spec* · "Informe o código do médico." · "Vincular".
  - Erros do banco, mostrados como estão com a primeira letra maiúscula *plano*: "Código inválido ou médico não verificado" · "Médico já vinculado" · "Limite de 3 médicos". Outros: "Sem conexão. Tente de novo quando estiver online." · "Não foi possível concluir. Tente de novo." (os erros provisórios da Task 6 foram removidos).
- Passo 6, médico (`passo_medico.dart`): "Se o seu médico usa o Caneta+, ele pode acompanhar seus registros entre as consultas. Você também pode fazer isso depois, em Meus médicos, no Perfil." · "Tenho um código" *plano* · "Pular" *plano*.

## Conta (`telas/conta/`, `conta_repositorio.dart`)

- "Criar conta" · "Nome" *spec* · "E-mail" *plano* · "Senha" *plano* · "Entrar" *plano* · "Esqueci minha senha" · "Enviamos um link para o seu e-mail."
- Validações: "Informe seu nome." · "Informe um e-mail válido." · "Use pelo menos 8 caracteres." *plano* · "Informe sua senha."
- Erros: "E-mail ou senha incorretos." · "Já existe uma conta com este e-mail." · "Sem conexão. Tente de novo quando estiver online." *plano* · "Não foi possível concluir. Tente de novo."
- Conta criada com "Confirm email" ligado no Supabase (sem sessão): aviso "Enviamos um link de confirmação para o seu e-mail. Abra o link e depois entre no app." e a tela vai para Entrar.

## Onboarding: outros passos

- Comum: "Passo N de 7" · "Voltar" · "Continuar" · "Escolha uma opção." · "Carregando".
- Validações (`dominio/onboarding.dart`):
  - "Informe a data no formato DD/MM/AAAA."
  - "O Caneta+ é para maiores de 18 anos."
  - "Informe a altura em cm, entre 100 e 250."
  - "Informe um peso entre 30 e 400 kg." (o mesmo texto da tela Peso; constante `MsgPeso.peso`, vale também para o peso de partida)
  - "Informe uma cintura entre 40 e 250 cm." (o mesmo da tela Peso; `MsgPeso.cintura`)
  - "Informe o nome do medicamento."
  - "Copie a dose da sua receita."
  - "Escolha o dia da aplicação."
  - "Informe o horário no formato HH:MM."
  - "A data não pode ser no futuro."
- Passo 2, sobre você:
  - "Sobre você" · "Com isso o app ajusta metas de água e acompanha sua evolução."
  - "Sexo" (Feminino / Masculino / Outro) · "Data de nascimento" · "DD/MM/AAAA" · "Altura (cm)" · "Peso atual (kg)" · "Peso quando começou o tratamento (kg, opcional)" · "Cintura (cm, opcional)"
- Passo 3, tratamento: "Nome do medicamento" (quando "Outro").
- Passo 4, alimentação:
  - "Sua alimentação" · "Para montar um plano com o que você come no dia a dia."
  - "Como você come?" (Onívoro / Vegetariano / Vegano / Pescetariano)
  - "Restrições (opcional)" (Sem lactose / Sem glúten) · "Alergias (opcional, separe por vírgula)"
  - "Orçamento" (Econômico / Livre) · "Refeições por dia"
- Passo 5, treino:
  - "Seu treino" · "Treinar preserva sua força durante o tratamento. Escolha o que cabe na sua rotina."
  - "Onde você vai treinar?" (Casa, sem equipamento / Casa, com elástico ou halteres / Academia)
  - "Quero treinos pensados para quem tem 60 anos ou mais"
  - "Seu nível" (Iniciante / Intermediário) · "Dias por semana" · "Duração" (20 min … 45 min)
  - "Alguma limitação? (opcional)" (Joelho / Lombar / Ombro)
- Passo 7, concluído: "Tudo pronto" · "Seu tratamento está anotado. A partir de agora, o Caneta+ lembra você das aplicações e acompanha seu dia a dia. Você pode mudar essas respostas quando quiser, em Perfil." · "Ir para o início".

## Carregando (`carregando_tela.dart`)

- "Carregando" · "Sem conexão. Tente de novo quando estiver online." *plano* · "Tentar de novo".

## Caneta (`telas/caneta/`)

- Estados sem dado: "Nenhuma aplicação registrada ainda." · "Seu tratamento ainda não foi carregado neste aparelho. Conecte-se à internet e abra o app de novo." · adesão sem aplicações previstas: "—".
- Folha de registro:
  - "Registrar"
  - "Alterar data" / "Alterar hora" (rótulos acessíveis)
  - "Local" *plano*
  - "<local> · sugerido"
  - "<rótulo>: <valor>" (rótulo acessível)
  - Erro: "Não foi possível registrar. Tente de novo."
- Cabeçalho "<medicamento> · <dose> · semanal/diária". Linha do histórico "<local completo> · <dose>". A dose é sempre o texto da receita.

## Lembretes (`notificacoes/`)

- Aplicação: "Hora da sua aplicação" / "Registre no Caneta+ quando aplicar." *plano*
- Atraso (+2 h): "Aplicação ainda não registrada" / "Se você já aplicou, registre no Caneta+." Esta notificação nunca convida a aplicar de novo.
- Retorno: "Consulta de retorno em 2 dias" / "Consulta de retorno hoje" *plano*. Só título, sem corpo.
- Canal Android: "Aplicações e consultas de retorno".

## Sintomas (`telas/sintomas/`)

- Sintomas além dos cinco do mock (vêm do brief): "Tontura" · "Falta de apetite" · "Diarreia".
- Cartão do modo náusea com intensidade 3: "**Náusea forte hoje.** Quer trocar o cardápio pelo modo dia de náusea?" O mock mostra só "moderada" (intensidade 2).
- "Registro salvo." · "Não foi possível salvar. Tente de novo." · "Não foi possível abrir o telefone. Ligue para o 192."
- Rótulo acessível dos botões 0–3: "<Sintoma>: N de 3".
- "Ligar 192" *plano*. O aviso usa o `textoAlarme` aprovado.

## Peso (`telas/peso/`) — sem tela aprovada

Tom neutro: nenhuma comemoração, nenhum "você perdeu X kg", nenhuma cor de "bom" ou "ruim" no gráfico (linha em `primary`).

- Título "Peso" · campos "Peso (kg)" e "Cintura (cm, opcional)".
- "Data: hoje" / "Data: <terça, 1 de dezembro>" · "Alterar data".
- "Um registro por dia: salvar de novo substitui."
- "Salvar peso" · "Peso salvo." · "Não foi possível salvar. Tente de novo."
- Validações: "Informe um peso entre 30 e 400 kg." · "Informe uma cintura entre 40 e 250 cm." Iguais no onboarding, com a mesma regra (30–400 kg e 40–250 cm, no máximo uma casa decimal, vírgula ou ponto).
- Peso exibido com uma casa e sem ",0": "84,6 kg", "80 kg" (igual em todo o app).
- Gráfico: "Últimas 12 semanas" · "Nenhum peso registrado ainda." · linhas "01/12 · 84,6 kg · cintura 92 cm".
- Rótulo acessível do gráfico: "Peso de 84,6 kg em 01/09 a 80,2 kg em 01/12" (um ponto: "Peso de 80,2 kg em 01/12").

## Água (`telas/agua/`) — sem tela aprovada

- Título "Água" · "Hoje" · "950 de 2.500 ml" · rótulo acessível da barra: "Água de hoje".
- Botões "+200 ml", "+250 ml", "+500 ml"; rótulos acessíveis "Adicionar 200 ml" etc.
- Após o toque: "250 ml registrados." com a ação "Desfazer" (5 s; com leitor de tela a barra não some por tempo; o desfazer funciona mesmo depois de voltar da tela) · "Registro desfeito." · "Não foi possível registrar. Tente de novo."
- Origem da meta: "Sugerida pelo seu peso mais recente." · "Sugerida até você registrar seu peso." · "Meta ajustada por você." + "Sugerida: 2.500 ml".
- "Se o seu médico orientou outra quantidade de líquidos por dia, ajuste a meta." (pensado para quem tem restrição de líquidos; **revisar com o médico consultor**).
- "Ajustar meta" · "Usar meta sugerida".
- Diálogo: "Meta de água" · "Diminuir 250 ml" / "Aumentar 250 ml" (dicas dos botões) · "Entre 500 e 6.000 ml." · "Cancelar" · "Salvar".

## Hoje (`telas/hoje/`) — tela aprovada "Main", sem proteína, almoço e treino

Textos aprovados usados como estão: "PRÓXIMA APLICAÇÃO", "Sugestão de local: <local>", "ÁGUA", "+ 250 ml", "Como você está hoje?", "Registre sintomas em 10 segundos", "Registrar sintomas" (rótulo acessível do botão +), "Oi, <primeiro nome>", "<dia>, <data> · semana N". Fora da tela aprovada:

- Saudação sem nome guardado: "Oi!".
- Data antes do início do tratamento: só "terça, 1 de dezembro" (sem "· semana N").
- Aplicação atrasada: "Aplicação atrasada" · "Prevista para quinta, 20h" · botão "Registrar agora" (abre o mesmo registro da Caneta; não convida a aplicar de novo).
- Água em litros como no mock, sempre com uma casa. O total é arredondado para baixo (nunca mostra a meta antes de alcançá-la) e a meta para cima (nunca parece menor do que é): 2.550 de 2.600 ml aparece "2,5 de 2,6 L"; 2.750 de 2.750 ml, "2,7 de 2,8 L"; 1.000 ml, "1,0". O rótulo acessível do cartão usa ml exatos: "Água: 2.550 de 2.600 ml"; o do botão, "Adicionar 250 ml". Mesmo "250 ml registrados." / "Desfazer" da tela Água; o desfazer some ao sair da conta ou trocar de paciente.
- Lembrete semanal de peso (7+ dias desde o último, ou nenhum): "Peso da semana" · "Registre seu peso. Uma vez por semana basta."
- Aviso offline (fila pendente e sem conexão): "Sem conexão — seus registros serão enviados depois" (ícone de nuvem riscada, sem cor de alerta).
- Sem tratamento guardado no aparelho: o mesmo texto da Caneta ("Seu tratamento ainda não foi carregado neste aparelho. …").

## Meus médicos (`telas/medicos/`) — sem tela aprovada

- Título "Meus médicos" · "Adicionar médico".
- Lista vazia: "Nenhum médico vinculado ainda." · "Se o seu médico usa o Caneta+, peça o código dele e vincule aqui. Ele passa a acompanhar seus registros entre as consultas."
- Cartão: nome, especialidade e "Próximo retorno: quinta, 10 de dezembro" ou "Nenhum retorno marcado" (retorno já passado também mostra "Nenhum retorno marcado").
- Médico com vínculo ativo mas não verificado (lista vem de `meus_medicos()`; o paciente sempre pode desvincular): no lugar do retorno, "Aguardando verificação" (pendente) ou "CRM não verificado" (recusado), com ícone de ampulheta.
- "Desvincular" (rótulo acessível "Desvincular <nome>"). Confirmação: "Desvincular <nome>?" · "A partir de agora, este médico deixa de ver seus registros. Para vincular de novo, você vai precisar do código dele." · "Cancelar" · "Desvincular".
- Avisos: "Médico vinculado." · "Vínculo desfeito." · offline: "Não foi possível atualizar. Esta é a última lista salva."
- Folha: "Vincular médico" · "Fechar" (rótulo acessível do X).

## Perfil (`telas/perfil/`) — provisório

- "Perfil" · "Seu tratamento" · "Meus médicos" · "Sair da conta".
- Confirmação de saída: "Sair da conta?" · com registros não enviados: "Você tem N registros ainda não enviados. Se sair agora, eles serão perdidos." (com 1: "Você tem 1 registro ainda não enviado. Se sair agora, ele será perdido.") · sem pendências: "Seus registros continuam guardados na sua conta." · "Cancelar" · "Sair". Erro: "Não foi possível concluir. Tente de novo."
- Seu tratamento (edição): os mesmos textos do passo 3 do onboarding (tela aprovada "Seu tratamento"), com o botão "Salvar" no lugar de "Continuar". Depois de salvar: "Tratamento atualizado." Sem conexão: "Sem conexão. Tente de novo quando estiver online." Sem tratamento guardado no aparelho: o mesmo texto da Caneta ("Seu tratamento ainda não foi carregado neste aparelho. …").
- A frase da Caneta "Mudou a dose? Atualize em Perfil › Tratamento conforme a nova receita." (tela aprovada) continua só texto, como no mock; o caminho existe em Perfil › Seu tratamento.

## Pendências de lançamento

- Recuperação de senha: "Esqueci minha senha" manda o e-mail do Supabase, mas o app ainda **não trata o link de volta** (deep link de recuperação). Antes do lançamento: configurar o esquema/URL de retorno no Supabase e no app e criar a tela de nova senha. Até lá, o link abre no navegador.

## Outros

- Rótulo acessível do ícone da marca: "Ícone Caneta+". Logo do cabeçalho da Hoje ("C" + selo): "Caneta+".
