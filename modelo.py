"""Cálculos didáticos de corrosão atmosférica: ISO 9223:2012 e ISO 9224:2012.

IMPORTANTE: as deposições de poluentes usadas pelo programa são HIPÓTESES
ambientais fixas, não dados observados nos municípios. O modelo é didático.
As fórmulas são equações das normas, não inventadas pela equipe.
"""
from math import exp, isfinite

ISO_9223 = 'https://www.iso.org/standard/53499.html'
ISO_9224 = 'https://www.iso.org/standard/53500.html'
NASA = 'https://power.larc.nasa.gov/docs/services/api/temporal/climatology/'
ARTIGO = 'https://doi.org/10.1590/S0103-50532007000100017'

# Hipóteses de entrada (mg/m²/dia), NÃO medidas reais. Constantes para
# comparação didática; uma medição local deve substituí-las em trabalho futuro.
PD_PADRAO = 10.0  # SO2
SD_PADRAO = 30.0  # Cloretos atmosféricos
T_PADRAO = 25.0   # Só quando clima real não foi obtido
RH_PADRAO = 75.0  # Só quando clima real não foi obtido

EXPOENTES = {'ACO': 0.523, 'ZINCO': 0.813, 'COBRE': 0.667, 'ALUMINIO': 0.728}

# Limites do primeiro ano (µm/ano) para aço carbono, zinco, cobre na ISO 9223.
LIMITES = {
    'ACO': (1.3, 25.0, 50.0, 80.0, 200.0, 700.0),
    'ZINCO': (0.1, 0.7, 2.1, 4.2, 8.4, 25.0),
    'COBRE': (0.1, 0.6, 1.3, 2.8, 5.6, 10.0),
}
CATEGORIAS_ISO = ('C1','C2','C3','C4','C5','CX')


def material_referencia(codigo):
    if codigo.startswith('ACO_') or codigo == 'ISO_ACO_CARBONO':
        return 'ACO', 'Referência de aço carbono genérico; não diferencia o teor de carbono.'
    if codigo == 'FERRO':
        return 'ACO', 'Ferro genérico: aço carbono usado apenas como aproximação didática.'
    if codigo in ('COBRE', 'ZINCO', 'ALUMINIO'):
        return codigo, ''
    raise ValueError('Material sem modelo de referência')


def taxa_primeiro_ano(metal, temperatura, umidade, pd=PD_PADRAO, sd=SD_PADRAO):
    """Dose-resposta ISO 9223 seção 8.2, resultado em µm no primeiro ano.
    T °C; RH %; Pd/Sd mg/(m².dia). Entradas devem ser conhecidas ou rotuladas como hipóteses.
    """
    t, rh = float(temperatura), float(umidade)
    if not all(isfinite(v) for v in (t, rh, pd, sd)) or not (-40 <= t <= 60 and 0 <= rh <= 100 and pd >= 0 and sd >= 0):
        raise ValueError('Condições ambientais inválidas.')
    if metal == 'ACO':
        f = 0.150*(t-10) if t <= 10 else -0.054*(t-10)
        return 1.77*pd**0.52*exp(0.020*rh+f) + 0.102*sd**0.62*exp(0.033*rh+0.040*t)
    if metal == 'ZINCO':
        f = 0.038*(t-10) if t <= 10 else -0.071*(t-10)
        return 0.0129*pd**0.44*exp(0.046*rh+f) + 0.0175*sd**0.57*exp(0.008*rh+0.085*t)
    if metal == 'COBRE':
        f = 0.126*(t-10) if t <= 10 else -0.080*(t-10)
        return 0.0053*pd**0.26*exp(0.059*rh+f) + 0.01025*sd**0.27*exp(0.036*rh+0.049*t)
    if metal == 'ALUMINIO':
        f = 0.009*(t-10) if t <= 10 else -0.043*(t-10)
        return 0.0042*pd**0.73*exp(0.025*rh+f) + 0.0018*sd**0.60*exp(0.020*rh+0.094*t)
    raise ValueError('Metal não contemplado pelas equações.')


def perda_apos_anos(taxa, anos, metal):
    """Modelo ISO 9224 para t de 1 a 5 anos: D=rcorr*t^b."""
    if int(anos) not in range(1,6) or anos != int(anos):
        raise ValueError('O tempo deve ser inteiro de 1 a 5 anos.')
    return taxa * float(anos)**EXPOENTES[metal]


def classificacao_didatica(taxa, metal):
    """Retorna GRAU DA HIPÓTESE; nunca a segurança da estrutura.
    Para aço/cobre/zinco agrupa as faixas ISO em 3 nomes originais da equipe.
    Para alumínio compara com um ponto de referência explicitamente hipotético
    pois não corresponde a diagnóstico de pites e passivação.
    """
    if metal in LIMITES:
        limites = LIMITES[metal]
        categoria = next((CATEGORIAS_ISO[i] for i, x in enumerate(limites) if taxa <= x), 'acima de CX')
        if categoria in ('C1', 'C2'): return 'BAIXO', categoria, 'Agrupamento didático ISO C1-C2'
        if categoria in ('C3', 'C4'): return 'MODERADO', categoria, 'Agrupamento didático ISO C3-C4'
        return 'ELEVADO', categoria, 'Agrupamento didático ISO C5-CX ou superior'
    ref = taxa_primeiro_ano('ALUMINIO', T_PADRAO, RH_PADRAO)
    proporcao = taxa/ref
    if proporcao < 0.5: grau='BAIXO'
    elif proporcao <= 1.5: grau='MODERADO'
    else: grau='ELEVADO'
    return grau, 'não atribuída', 'Escala didática relativa ao alumínio de referência: <0,5 baixo; 0,5-1,5 moderado; >1,5 elevado (limites da equipe)'


def formato(v, casas=3):
    return f'{float(v):.{casas}f}'.replace('.', ',')
