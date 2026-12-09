-- Finalidade de consentimento própria para enviar a foto do prato à análise
-- (LGPD: consentimento específico por finalidade). Fica sozinha nesta
-- migração porque um valor novo de enum só pode ser usado depois do commit.
alter type public.finalidade_consentimento add value if not exists 'analise_foto';
