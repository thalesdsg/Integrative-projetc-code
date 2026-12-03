# Proximidade do litoral — Versão offline 1.2

A linha de costa foi extraída da base geográfica **GSHHG** (Global Self-consistent, Hierarchical, High-resolution Geography), disponibilizada com a biblioteca Basemap em resolução intermediária e simplificada para o tamanho do projeto. A base está incorporada no arquivo `costa_brasil_local.json`, restrito à região geográfica -56 a -30 longitude, -36 a 7 latitude. A estimativa da menor distância em linha reta usa segmentos da costa e um plano local aproximado. Ilhas e costa adjacente podem aparecer no recorte.

Fonte: https://www.soest.hawaii.edu/pwessel/gshhg/ e https://matplotlib.org/basemap/stable/ . A fonte cartográfica é diferente das fontes ISO usadas para corrosão.

A distância se refere ao ponto geográfico do município, não ao endereço da estrutura. Nem o GSHHG nem o IBGE medem teor de cloretos atmosféricos. **As hipóteses didáticas mantidas da versão 1.1** continuam sendo: até 1 km → Sd=100 mg/m²/dia; de 1 a 5 km → Sd=30; de 5 a 30 km → Sd=5; ausência de distância <=30 km → Sd=30 fixo. Essa relação distância→sal **não é estabelecida nem validada pela ISO**. SO₂ continua hipotético. Resultados são cenários didáticos, não previsão real e não diagnóstico estrutural.

Em cache antigo, valores de distância cadastrados anteriormente são aproveitados. Sem dados climáticos/coordenadas, o programa ainda usa condições demonstrativas.

Fontes de corrosão: ISO 9223:2012 https://www.iso.org/standard/53499.html e ISO 9224:2012 https://www.iso.org/standard/53500.html .
