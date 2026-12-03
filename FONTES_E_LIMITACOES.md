# Referências e limites científicos

## Normas
- ISO 9223:2012, *Corrosion of metals and alloys — Corrosivity of atmospheres — Classification, determination and estimation*. https://www.iso.org/standard/53499.html. Fonte das equações de dose-resposta de aço carbono, zinco, cobre e alumínio; entradas temperatura (°C), umidade (%), deposição seca de SO₂ e de cloretos (mg/m²/dia).
- ISO 9224:2012, *Corrosion of metals and alloys — Corrosivity of atmospheres — Guiding values for the corrosivity categories*. https://www.iso.org/standard/53500.html. Fonte do modelo temporal `D(t) = r_corr × t^b` com expoentes B1: aço carbono 0,523; zinco 0,813; cobre 0,667; alumínio 0,728. Esses parâmetros são valores de referência, não calibração por cidade.

## Geografia e meteorologia
- IBGE, *Municípios defrontantes com o mar (2024)*: https://www.ibge.gov.br/geociencias/organizacao-do-territorio/estrutura-territorial/24072-municipios-defrontantes-com-o-mar.html. Lista de municípios do projeto importada de base geográfica anterior; não implica que todos os pontos do município estejam à beira-mar.
- NASA POWER, *Climatology API*: https://power.larc.nasa.gov/docs/services/api/temporal/climatology/. Temperatura anual e umidade anual, capturadas por coordenadas mediante conexão à internet.
- Open-Meteo Geocoding API: https://open-meteo.com/en/docs/geocoding-api. Usada para coordenadas aproximadas representativas dos municípios; o software só aceita correspondência exata de nome e estado. **Não é distância da estrutura à linha da costa**.

## Estudo experimental
- Sica, Y. C., Kenny, E. D., Portella, K. F., Campos Filho, D. F. (2007), *Atmospheric corrosion performance of carbon steel, galvanized steel, aluminum and copper in the North Brazilian coast*, J. Braz. Chem. Soc. DOI: https://doi.org/10.1590/S0103-50532007000100017. Dados de espessura perdida de quatro locais de São Luís para aço baixo carbono, alumínio e cobre. Os períodos variam aproximadamente de um a 1,3 anos. As medições não são previsões para a cidade toda.

## Metodologia realmente aplicada
1. A pessoa escolhe município, material, 1–5 anos.
2. Busca-se temperatura e umidade no NASA POWER a partir de um ponto da cidade; se indisponível, o programa avisa e usa **T=25°C / UR=75% APENAS COMO HIPÓTESE**.
3. As deposições de SO₂ `Pd=10 mg/m²/dia` e de cloretos `Sd=30 mg/m²/dia` são **hipóteses EXPLÍCITAS**, não coletadas para cada cidade. **Não são apresentadas como valores medidos nem automaticamente derivados de ficar próximo do mar**.
4. Equação ISO 9223 para taxa de primeiro ano; ISO 9224 para perda estimada em 1–5 anos.
5. A categoria C1–CX da taxa inicial, onde aplicável, é agrupada em três rótulos **da equipe**: Baixo = C1–C2; Moderado = C3–C4; Elevado = C5–CX. Para alumínio, o código emprega uma escala relativa didática definida no código, pois a sua corrosão pode ser localizada. Esses nomes **não definem condição de segurança da estrutura**.
6. São Luís mostra observações reais separadamente, sem tratá-las como entrada automática dos cenários.

## Limitações principais
O produto **não contém medições reais de deposição salina ou SO₂ em todas as cidades**, nem o endereço exato de uma estrutura. A cidade pode alterar a temperatura e a umidade usadas, mas não implica uma previsão rigorosa de corrosão local. Esse resultado é um **modelo de demonstração, com entradas parcialmente hipotéticas**. Para aplicação estrutural real seriam necessários dados locais, validação de parâmetros, proteção, geometria, tipo de liga, revestimento e inspeção profissional. Não é possível estimar segurança, percentual de perda de capacidade estrutural ou momento de substituir uma peça a partir dos cálculos fornecidos.


## ATUALIZAÇÃO VERSÃO 1.1
Leia METODOLOGIA_DA_MARESIA.md: a deposição de sal agora pode variar com a distância ao litoral OSM (hipótese explicitamente não validada); se indisponível usa valor padrão de 30. SO2 permanece valor fixo hipotético.


Versão 1.2: o arquivo METODOLOGIA_DA_MARESIA.md prevalece sobre menções antigas à API Overpass.
