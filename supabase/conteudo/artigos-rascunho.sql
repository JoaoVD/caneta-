-- Material editorial para passar por revisão profissional. A inclusão não publica os artigos.
insert into public.artigos (codigo, titulo, corpo, status) values
  ('conferir-registros', 'Confira os registros antes da consulta', 'Em Perfil, abra Relatórios para rever os dias em que você registrou informações. Se houver algo que queira explicar, leve sua anotação para a consulta.', 'rascunho'),
  ('lista-compras', 'Salve sua lista de compras', 'Abra a tela Comer para rever os ingredientes das refeições da semana. Confira o que você já tem em casa antes de montar sua lista.', 'rascunho'),
  ('trocar-refeicao', 'Quando uma refeição não cabe na rotina', 'Você pode consultar outras sugestões na tela Comer e registrar o que realmente comeu. Se suas restrições mudaram, converse com quem acompanha sua alimentação.', 'rascunho'),
  ('limites-treino', 'Leve suas limitações para a conversa sobre treino', 'Ao falar com o profissional de educação física, conte quais movimentos preocupam você e onde costuma treinar. Se o app já tem uma ficha, leve-a para a conversa.', 'rascunho'),
  ('registro-parcial', 'Você pode registrar uma sessão parcial', 'Se fez apenas parte do treino, escolha a opção de sessão parcial. Esse registro ajuda você a lembrar como a semana aconteceu.', 'rascunho'),
  ('preferencias', 'Revise suas preferências de alimentação', 'Antes de usar uma sugestão de refeição, confira os ingredientes. Se você recebeu uma orientação do nutricionista, leve suas dúvidas sobre o cardápio para a consulta.', 'rascunho'),
  ('periodo-relatorio', 'Escolha o período do relatório', 'O Caneta+ oferece relatórios de um dia ou de um mês para pacientes Premium. Escolha o período que tem relação com o assunto que você quer acompanhar.', 'rascunho'),
  ('consentimento-medico', 'Confira com quem você compartilha seus registros', 'Abra Meus médicos no Perfil para consultar os vínculos. Você pode encerrar o compartilhamento com um profissional quando quiser.', 'rascunho'),
  ('retorno-notificacao', 'Onde consultar o próximo retorno', 'Se o médico vinculou um retorno à sua conta, confira a data em Meus médicos. Para receber lembretes, permita notificações nas configurações do aparelho.', 'rascunho'),
  ('privacidade-copia', 'Como salvar uma cópia dos seus registros', 'Abra Perfil, Privacidade e Baixar meus dados. Você pode escolher onde guardar o arquivo. O arquivo contém informações da sua conta e dos seus registros.', 'rascunho'),
  ('peso-historico', 'Como rever o histórico de peso', 'Em Hoje, abra Peso para revisar os registros disponíveis. Leve o histórico ao profissional que acompanha você quando quiser discutir mudanças com ele.', 'rascunho'),
  ('rotina-manutencao', 'Acompanhe seus hábitos depois do tratamento', 'Você pode continuar registrando o peso e os hábitos no Caneta+ após informar que o tratamento terminou. Reveja seus registros quando preparar o próximo retorno.', 'rascunho'),
  ('cuidar-dos-lembretes', 'Confira as permissões dos lembretes', 'Se quiser receber os lembretes, verifique nas configurações do aparelho se o Caneta+ pode enviar notificações.', 'rascunho'),
  ('apos-perder-conexao', 'Confira o envio dos registros ao voltar a ficar online', 'O app guarda registros no aparelho enquanto busca conexão. Antes de sair da conta, confira se há registros pendentes de envio.', 'rascunho')
on conflict (codigo) do nothing;
