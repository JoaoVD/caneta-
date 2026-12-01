-- Catálogo inicial para profissionais revisarem. Importar como operador.
-- Proteína calculada em g para porções prontas com a TACO/UNICAMP (4ª ed.).
-- Ingredientes abaixo são pesos da parte comestível. Revisar marcas, utensílios
-- e contaminação cruzada antes de publicar as etiquetas de restrição.
with alimentos (nome, proteina_100g, alergenos) as (
  values
    ('arroz cozido', 2.5, '{}'::text[]), ('aveia em flocos', 13.9, '{gluten}'),
    ('batata cozida', 1.2, '{}'), ('banana-prata', 1.3, '{}'),
    ('peito de frango grelhado', 32.0, '{}'), ('iogurte natural', 4.1, '{lactose,leite}'),
    ('ovo cozido', 13.3, '{ovo}'), ('feijão carioca cozido', 4.8, '{}'),
    ('lentilha cozida', 6.3, '{}'), ('abóbora cabotiá cozida', 1.4, '{}'),
    ('cenoura cozida', 0.8, '{}'), ('mandioca cozida', 0.6, '{}'),
    ('maçã Fuji', 0.3, '{}'), ('sardinha em conserva', 15.9, '{peixe}'),
    ('pão integral', 9.4, '{trigo,gluten}')
), rascunhos (codigo, nome, momentos, padroes, leve, minutos, ingredientes, preparo) as (
  values
    ('banana-aveia', 'Banana amassada com aveia', '{cafe,lanche_manha,lanche,ceia}', '{onivoro,pescetariano,vegetariano,vegano}', false, 5,
      '{"banana-prata":90,"aveia em flocos":30}', 'Amasse a banana e misture a aveia.'),
    ('banana-amassada', 'Banana amassada', '{cafe,lanche,lanche_manha,ceia}', '{onivoro,pescetariano,vegetariano,vegano}', true, 5,
      '{"banana-prata":65}', 'Descasque e amasse a banana.'),
    ('maca-cozida', 'Maçã cozida em pedaços', '{cafe,lanche,lanche_manha,ceia}', '{onivoro,pescetariano,vegetariano,vegano}', true, 10,
      '{"maçã Fuji":80}', 'Retire as sementes e cozinhe os pedaços com um pouco de água.'),
    ('iogurte-maca', 'Iogurte natural com maçã', '{cafe,lanche,lanche_manha,ceia}', '{onivoro,pescetariano,vegetariano}', false, 5,
      '{"iogurte natural":150,"maçã Fuji":75}', 'Pique a maçã e misture ao iogurte.'),
    ('iogurte-aveia', 'Iogurte natural com aveia', '{cafe,lanche,lanche_manha,ceia}', '{onivoro,pescetariano,vegetariano}', false, 5,
      '{"iogurte natural":170,"aveia em flocos":20}', 'Misture a aveia ao iogurte na hora de servir.'),
    ('ovo-pao-integral', 'Ovo cozido com pão integral', '{cafe,lanche,lanche_manha,ceia}', '{onivoro,pescetariano,vegetariano}', false, 15,
      '{"ovo cozido":100,"pão integral":50}', 'Corte o ovo já cozido e sirva com o pão.'),
    ('mandioca-ovo', 'Mandioca macia com ovo cozido', '{cafe,lanche,lanche_manha,ceia}', '{onivoro,pescetariano,vegetariano}', true, 20,
      '{"ovo cozido":50,"mandioca cozida":65}', 'Retire o fio da mandioca cozida e sirva com o ovo em pedaços.'),
    ('frango-arroz-feijao', 'Frango grelhado, arroz e feijão', '{almoco,jantar}', '{onivoro}', false, 30,
      '{"peito de frango grelhado":90,"arroz cozido":80,"feijão carioca cozido":85}', 'Sirva o frango grelhado com arroz e feijão já cozidos.'),
    ('frango-batata', 'Frango desfiado com batata', '{almoco,jantar}', '{onivoro}', true, 25,
      '{"peito de frango grelhado":55,"batata cozida":90}', 'Desfie o frango pronto e sirva com a batata em pedaços.'),
    ('frango-abobora', 'Frango com abóbora e cenoura', '{almoco,jantar}', '{onivoro}', true, 25,
      '{"peito de frango grelhado":60,"abóbora cabotiá cozida":65,"cenoura cozida":50}', 'Sirva o frango em pedaços ao lado dos legumes macios.'),
    ('arroz-lentilha', 'Arroz com lentilha e cenoura', '{almoco,jantar}', '{onivoro,pescetariano,vegetariano,vegano}', false, 30,
      '{"arroz cozido":90,"lentilha cozida":150,"cenoura cozida":70}', 'Misture a lentilha e a cenoura ao arroz cozido.'),
    ('feijao-abobora', 'Feijão com abóbora e arroz', '{almoco,jantar}', '{onivoro,pescetariano,vegetariano,vegano}', false, 25,
      '{"feijão carioca cozido":150,"abóbora cabotiá cozida":75,"arroz cozido":75}', 'Sirva a abóbora macia com arroz e feijão já cozidos.'),
    ('caldo-batata-cenoura', 'Caldo de batata com cenoura', '{almoco,jantar}', '{onivoro,pescetariano,vegetariano,vegano}', true, 20,
      '{"batata cozida":75,"cenoura cozida":45}', 'Amasse os legumes cozidos e junte água do cozimento até a textura de caldo.'),
    ('creme-abobora-lentilha', 'Creme de abóbora com lentilha', '{almoco,jantar}', '{onivoro,pescetariano,vegetariano,vegano}', false, 25,
      '{"abóbora cabotiá cozida":100,"lentilha cozida":140}', 'Amasse a abóbora cozida e sirva com a lentilha aquecida.'),
    ('arroz-ovo-cenoura', 'Arroz com ovo cozido e cenoura', '{almoco,jantar}', '{onivoro,pescetariano,vegetariano}', true, 25,
      '{"ovo cozido":65,"arroz cozido":70,"cenoura cozida":45}', 'Junte ao arroz a cenoura e o ovo cozido picado.'),
    ('sardinha-mandioca', 'Sardinha com mandioca e cenoura', '{almoco,jantar}', '{onivoro,pescetariano}', false, 20,
      '{"sardinha em conserva":90,"mandioca cozida":100,"cenoura cozida":60}', 'Sirva a sardinha ao lado da mandioca e da cenoura cozidas.')
)
insert into public.receitas
  (codigo, nome, momentos, padroes, alergenos, leve, porcao, ingredientes, preparo, minutos, proteina_g)
select r.codigo, r.nome, r.momentos::public.momento_refeicao[], r.padroes::public.padrao_alimentar[],
       array(select distinct unnest(a2.alergenos) from jsonb_each_text(r.ingredientes::jsonb) i2
             join alimentos a2 on a2.nome = i2.key), r.leve,
       sum(i.value::integer)::text || ' g', jsonb_agg(i.key order by i.key),
       r.preparo || ' Por porção: ' || string_agg(i.value || ' g de ' || i.key, ', ' order by i.key) || '.',
       r.minutos, round(sum(i.value::numeric * a.proteina_100g / 100))
from rascunhos r
cross join lateral jsonb_each_text(r.ingredientes::jsonb) i
join alimentos a on a.nome = i.key
group by r.codigo, r.nome, r.momentos, r.padroes, r.leve, r.minutos, r.preparo, r.ingredientes
on conflict (codigo) do nothing;

insert into public.exercicios
  (codigo, nome, grupo, descricao, locais, niveis, contraindicacoes, series, repeticoes, descanso_s)
values
  ('flexao-parede', 'Flexão na parede', 'empurrar', 'Apoie as mãos na parede e, de forma controlada, aproxime e afaste o tronco.',
   '{casa_sem_equipamento,casa_com_equipamento,academia}', '{iniciante,intermediario,60_mais}', '{ombro}', 2, '8', 60),
  ('sentar-levantar', 'Sentar e levantar da cadeira', 'pernas', 'Use uma cadeira firme. Sente e levante de forma controlada.',
   '{casa_sem_equipamento,casa_com_equipamento,academia}', '{iniciante,intermediario,60_mais}', '{joelho,lombar}', 2, '8', 60),
  ('ponte', 'Ponte de glúteos', 'quadril', 'Deite de costas com os pés apoiados. Eleve o quadril e volte devagar.',
   '{casa_sem_equipamento,casa_com_equipamento,academia}', '{iniciante,intermediario}', '{lombar}', 2, '10', 60),
  ('panturrilha-apoio', 'Elevação de calcanhares com apoio', 'panturrilha', 'Segure um apoio firme. Eleve e abaixe os calcanhares com controle.',
   '{casa_sem_equipamento,casa_com_equipamento,academia}', '{iniciante,intermediario,60_mais}', '{}', 2, '10', 45),
  ('remada-elastico', 'Remada com elástico', 'puxar', 'Com o elástico preso em um apoio estável, puxe mantendo os cotovelos perto do tronco.',
   '{casa_com_equipamento,academia}', '{iniciante,intermediario}', '{ombro,lombar}', 2, '8', 60),
  ('remada-maquina', 'Remada sentada na máquina', 'puxar', 'Ajuste o apoio da máquina. Puxe e devolva os pegadores de maneira controlada.',
   '{academia}', '{iniciante,intermediario,60_mais}', '{ombro,lombar}', 2, '8', 60),
  ('supino-maquina', 'Supino na máquina', 'empurrar', 'Ajuste o assento para apoiar bem as costas. Empurre os pegadores e retorne com controle.',
   '{academia}', '{iniciante,intermediario}', '{ombro}', 2, '8', 60),
  ('leg-press', 'Leg press', 'pernas', 'Apoie os pés na plataforma e siga a amplitude definida pelo profissional.',
   '{academia}', '{intermediario}', '{joelho,lombar}', 2, '8', 75),
  ('prancha-parede', 'Prancha na parede', 'tronco', 'Com as mãos na parede, mantenha o tronco alinhado durante o tempo da série.',
   '{casa_sem_equipamento,casa_com_equipamento,academia}', '{iniciante,intermediario,60_mais}', '{ombro,lombar}', 2, '15 s', 45),
  ('abducao-apoio', 'Abertura lateral da perna com apoio', 'quadril', 'Segure um apoio firme e mova uma perna para o lado com controle.',
   '{casa_sem_equipamento,casa_com_equipamento,academia}', '{iniciante,intermediario,60_mais}', '{joelho,lombar}', 2, '8 por lado', 45)
on conflict (codigo) do nothing;

update public.exercicios e set alternativa_codigo = v.alternativa
from (values ('supino-maquina','flexao-parede'), ('leg-press','sentar-levantar'),
             ('ponte','abducao-apoio')) v(codigo, alternativa)
where e.codigo = v.codigo and e.status = 'rascunho' and e.alternativa_codigo is null;
