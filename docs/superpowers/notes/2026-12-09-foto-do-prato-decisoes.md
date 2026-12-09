# Foto do prato — decisões e pendências

Data: 09/12/2026

## Decisões

1. **Gemini Flash na Vertex AI, região `southamerica-east1`.** Na comparação de 09/12, o Gemini 3.8 Flash teve o menor erro por refeição e foi o único dentro de ±30% num estudo com 802 refeições pesadas (preprint de out/2026), com custo de cerca de US$ 0,003 a 0,006 por foto. Processar em São Paulo evita transferência internacional (LGPD), desde que o modelo escolhido tenha garantia de processamento na região; o plano pago do Gemini não usa os dados para treinar.
2. **A IA não calcula a proteína dos alimentos conhecidos.** Todos os modelos estudados subestimam proteína, mais ainda em pratos com carne. A IA devolve itens e gramas; para os 41 alimentos da TACO já usados nas receitas (tabela `alimentos`), a proteína é gramas × proteína por 100 g. Itens fora da tabela usam a estimativa da IA e aparecem como "estimativa".
3. **A pessoa confirma.** Os gramas de cada item são ajustáveis de 10 em 10 antes de registrar.
4. **A foto não é guardada.** Vai na requisição, é analisada e descartada; `analises_prato` guarda só quem analisou e quando, para o limite do gratuito.
5. **Consentimento próprio** (`analise_foto`, versão `foto-2026-12-09`, fixada em `versao_consentimento_foto()`) antes da primeira foto. O app consulta o aceite antes de enviar, então a foto não sai do aparelho sem ele; o servidor confere de novo, incluindo a versão. A pessoa retira o aceite em Privacidade (`revogar_consentimento_foto`).
6. **Limites:** gratuito, 3 fotos por 7 dias (`fotos_prato_semana_gratis`); Premium, teto de custo de 30 por 24 horas (`fotos_prato_dia_premium`). A data é sempre a do servidor. Análise que falha no modelo devolve a reserva (`devolver_analise_prato`).
8. **Região fixa no código** (`southamerica-east1`), não em variável de ambiente, porque o texto de consentimento promete o processamento em São Paulo.
9. **Texto de consentimento sem promessas que não dá para verificar.** Saiu "descartada logo depois"; ficou o que depende de nós (não guardar a foto) e o compromisso contratual do Google Cloud (não treinar com os dados). O seletor de fotos apaga a cópia temporária no aparelho.
7. **Fornecedor atrás de uma interface** (`Reconhecedor` na função), para trocar sem mexer no app.

## Pendências

- [ ] Criar o projeto no Google Cloud, ativar a Vertex AI, confirmar o modelo disponível com processamento em `southamerica-east1` e criar a conta de serviço ("Vertex AI User").
- [ ] Avaliação antes de abrir para usuários: 30 a 40 pratos brasileiros comuns, pesados, comparando a proteína do app com a real.
- [ ] Ampliar a tabela `alimentos` (carne moída, queijos, leite, macarrão, farofa…) com valores da TACO revisados por nutricionista.
- [ ] Revisão jurídica do texto de consentimento da foto e da política de privacidade.
- [x] Permitir revogar o consentimento `analise_foto` na tela de Privacidade.
- [x] Incluir as análises (datas) na exportação de dados pessoais.
- [ ] No projeto do Google Cloud: desligar o cache de dados da Vertex AI e pedir retenção zero (abuse monitoring), para o "não guarda" valer também do lado do Google.
