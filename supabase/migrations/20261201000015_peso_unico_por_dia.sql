-- Um peso por paciente e dia (o app substitui o do dia; o mais novo vale).
-- O app envia pesos com upsert on conflict (paciente_id, medido_em), como
-- faz com sintomas.

-- Antes da regra, dois aparelhos podiam gravar o mesmo dia: fica a linha
-- gravada por último (maior ctid), igual ao "o mais novo vale" do app.
delete from public.pesos p
 using public.pesos q
 where p.paciente_id = q.paciente_id
   and p.medido_em = q.medido_em
   and p.ctid < q.ctid;

alter table public.pesos
  add constraint pesos_paciente_dia_unico unique (paciente_id, medido_em);

-- A restrição única já cria o índice (paciente_id, medido_em).
drop index if exists public.pesos_paciente_medido;
