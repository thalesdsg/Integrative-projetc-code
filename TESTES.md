# Testes sugeridos

- Escolha Torres/RS, aço de baixo carbono, 3 anos. Observe se a temperatura e a umidade vêm da NASA (precisa de internet), ou se aparece o aviso de clima hipotético.
- Escolha Tramandaí/RS, cobre, 4 anos. Veja o valor único calculado, o grau DIDÁTICO e as fontes nas duas saídas.
- Escolha São Luís/MA, aço de baixo carbono, 1 ano. Veja as quatro medições do artigo de 2007 em detalhes técnicos.
- Escolha qualquer cidade, ferro, 5 anos: o programa usa a aproximação declarada de aço carbono, não ferro puro.
- Escolha qualquer cidade, alumínio, 2 anos: há valor numérico, com aviso sobre corrosão localizada.
- Digite 6 na pergunta de tempo: o programa deve recusar. Digite 2: aceita.
- Abra histórico: as consultas devem estar registradas.

ATENÇÃO: os testes verificam funcionamento, não comprovam previsão local ou validade das hipóteses ambientais.


## Teste extra versão 1.1
Após rodar ATUALIZACAO_1_1.sql, faça Torres/RS cobre 2 anos e Fortaleza/CE cobre 2 anos. Confira em detalhes técnicos o campo distância, o Sd e a identificação como hipótese. Se a API estiver indisponível, a saída informará fallback.


Versão 1.2: o arquivo METODOLOGIA_DA_MARESIA.md prevalece sobre menções antigas à API Overpass.
