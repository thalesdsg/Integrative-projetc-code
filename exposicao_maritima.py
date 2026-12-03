"""Estimativa geográfica da proximidade à linha de costa.

A distância vem do OpenStreetMap, para o PONTO REPRESENTATIVO DO MUNICÍPIO
fornecido por geocodificação, e NÃO da localização real de uma estrutura.
Os valores de Sd são HIPÓTESES DIDÁTICAS definidas pela equipe, não medições,
não foram ajustados/validados cientificamente por distância. Em caso de
falha da API ou insuficiência geográfica, mantém-se o cenário fixo anterior.
"""
import json
from math import radians, cos, hypot
from urllib.parse import urlencode
from urllib.request import urlopen, Request

OSM_APIS = ('https://overpass-api.de/api/interpreter', 'https://overpass.kumi.systems/api/interpreter')
OSM_INFO = 'https://www.openstreetmap.org/about'
ALCANCE_METROS = 30000


def distancia_segmento_km(lat, lon, a, b):
    """Aproximação local em plano tangente, adequada a distâncias pequenas."""
    y1, x1 = float(a['lat']), float(a['lon'])
    y2, x2 = float(b['lat']), float(b['lon'])
    k_lat = 111.195
    k_lon = 111.195 * cos(radians(lat))
    ax, ay = (x1-lon)*k_lon, (y1-lat)*k_lat
    bx, by = (x2-lon)*k_lon, (y2-lat)*k_lat
    dx, dy = bx-ax, by-ay
    if dx*dx+dy*dy == 0: return hypot(ax,ay)
    u = max(0.0, min(1.0, -(ax*dx+ay*dy)/(dx*dx+dy*dy)))
    return hypot(ax+u*dx,ay+u*dy)


def calcular_distancia_km(lat,lon,elementos):
    menor=None
    for elemento in elementos:
        geom=elemento.get('geometry', [])
        for a,b in zip(geom,geom[1:]):
            d=distancia_segmento_km(lat,lon,a,b)
            if menor is None or d<menor:menor=d
    return menor


def buscar_linha_costa(lat,lon):
    """Tenta consultar litoral OSM; usa somente as linhas natural=coastline."""
    query=f'[out:json][timeout:14];way["natural"="coastline"](around:{ALCANCE_METROS},{lat:.6f},{lon:.6f});out geom;'
    payload=urlencode({'data':query}).encode('utf-8')
    erros=[]
    obj=None
    for api in OSM_APIS:
        try:
            req=Request(api,data=payload,headers={'User-Agent':'ProjetoIntegradorMaresia/1.1 (estudo escolar)', 'Content-Type':'application/x-www-form-urlencoded'})
            with urlopen(req,timeout=12) as r:
                obj=json.load(r)
            break
        except Exception as exc:
            erros.append(str(exc))
    if obj is None:
        raise ValueError('Servidores OSM indisponíveis: '+'; '.join(erros)[:170])
    d=calcular_distancia_km(lat,lon,obj.get('elements',[]))
    if d is None or d>ALCANCE_METROS/1000:
        raise ValueError('Não há linha de costa identificada perto do ponto municipal.')
    return round(d,3)


def hipotese_sal_por_distancia(distancia_km):
    """Pontos ilustrativos nas faixas de salinidade da ISO 9223.
    Distâncias/valores NÃO estabelecidos pela norma; são escolhas da equipe.
    """
    if distancia_km<=1:
        return 100.0, 'PRÓXIMO da costa (0 a 1 km): hipótese Sd=100 mg/m²/dia (nível S2)'
    if distancia_km<=5:
        return 30.0, 'INTERMEDIÁRIO (1 a 5 km): hipótese Sd=30 mg/m²/dia (nível S1)'
    return 5.0, 'MAIS AFASTADO (5 a 30 km): hipótese Sd=5 mg/m²/dia (nível S1)'


def buscar_linha_costa_local(lat, lon):
    """Distância aproximada até a costa local GSHHG (sem rede).

    A base foi recortada para a costa brasileira e arredores e não identifica
    edificações, intensidade real de salinidade ou condições de vento.
    """
    from pathlib import Path
    dados = Path(__file__).resolve().parent / 'costa_brasil_local.json'
    with dados.open('r',encoding='utf-8') as arquivo:
        segmentos=json.load(arquivo)['segments']
    menor=None
    for coords in segmentos:
        for p,q in zip(coords,coords[1:]):
            # Segmentos armazenados em longitude, latitude.
            d=distancia_segmento_km(lat,lon,
                {'lat':p[1],'lon':p[0]}, {'lat':q[1],'lon':q[0]})
            if menor is None or d<menor:menor=d
    if menor is None:
        raise ValueError('Base cartográfica local sem segmentos.')
    # Limite coerente com a versão anterior: acima de 30 km não usar a hipótese de distância.
    if menor>30:
        raise ValueError(f'Ponto municipal a {menor:.1f} km da costa cartográfica; fora da faixa <=30 km.')
    return round(menor,3)


def obter_exposicao(conn,codigo_ibge,latitude,longitude):
    """Retorna (distancia_km, mensagem_erro), usando cache sem gravar hipótese como medição."""
    cur=conn.cursor()
    try:
        cur.execute('SELECT distancia_km FROM distancia_costa_municipio WHERE codigo_ibge=%s',(codigo_ibge,))
        row=cur.fetchone()
        if row is not None:return float(row[0]),None
    finally:cur.close()
    try:
        # Consulta a linha de costa armazenada no ZIP; sem Overpass.
        d=buscar_linha_costa_local(float(latitude),float(longitude))
        cur=conn.cursor()
        try:
            cur.execute("""INSERT INTO distancia_costa_municipio
              (codigo_ibge,distancia_km,origem) VALUES (%s,%s,%s)
              ON DUPLICATE KEY UPDATE distancia_km=VALUES(distancia_km),origem=VALUES(origem)""",
              (codigo_ibge,d,'GSHHG/Basemap (base local simplificada); ponto geocodificado municipal'))
            conn.commit()
        finally:cur.close()
        return d,None
    except Exception as e:
        return None,str(e)
