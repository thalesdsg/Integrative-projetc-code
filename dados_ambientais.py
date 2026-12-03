"""Clima observável: geocodificação com validação por estado + NASA POWER.
Nenhum valor não verificado é gravado como observação.
"""
import json
import unicodedata
from urllib.parse import urlencode
from urllib.request import urlopen, Request

ESTADOS = {
 'AC':'Acre','AL':'Alagoas','AP':'Amapá','AM':'Amazonas','BA':'Bahia','CE':'Ceará',
 'DF':'Distrito Federal','ES':'Espírito Santo','GO':'Goiás','MA':'Maranhão','MT':'Mato Grosso',
 'MS':'Mato Grosso do Sul','MG':'Minas Gerais','PA':'Pará','PB':'Paraíba','PR':'Paraná',
 'PE':'Pernambuco','PI':'Piauí','RJ':'Rio de Janeiro','RN':'Rio Grande do Norte',
 'RS':'Rio Grande do Sul','RO':'Rondônia','RR':'Roraima','SC':'Santa Catarina',
 'SP':'São Paulo','SE':'Sergipe','TO':'Tocantins'
}
GEOCODING = 'https://geocoding-api.open-meteo.com/v1/search'
NASA_BASE = 'https://power.larc.nasa.gov/api/temporal/climatology/point'


def normalizar(s):
    return ''.join(c for c in unicodedata.normalize('NFKD', str(s).lower()) if not unicodedata.combining(c)).strip()


def obter_json(url):
    req = Request(url, headers={'User-Agent':'ProjetoIntegradorMaresia/1.0 estudante'})
    with urlopen(req, timeout=16) as response:
        return json.load(response)


def buscar_coordenadas(cidade, uf):
    """Não aceita coincidências apenas por nome; valida cidade e estado."""
    url = GEOCODING + '?' + urlencode({'name':cidade,'count':100,'language':'pt','format':'json','countryCode':'BR'})
    data = obter_json(url)
    matches=[]
    for item in data.get('results', []):
        if normalizar(item.get('name','')) != normalizar(cidade):
            continue
        if normalizar(item.get('admin1','')) != normalizar(ESTADOS[uf]):
            continue
        if 'latitude' in item and 'longitude' in item:
            matches.append(item)
    if len(matches) != 1:
        raise ValueError('Coordenadas não identificadas de forma única e confiável para município/UF.')
    p=matches[0]
    return float(p['latitude']),float(p['longitude']),url


def buscar_clima_nasa(lat, lon):
    args={'parameters':'T2M,RH2M','community':'AG','longitude':f'{lon:.5f}',
          'latitude':f'{lat:.5f}','format':'JSON'}
    url = NASA_BASE + '?' + urlencode(args)
    d=obter_json(url)
    params=d['properties']['parameter']
    # Anuais: ANN no retorno padrão de climatologia POWER.
    t=float(params['T2M']['ANN'])
    rh=float(params['RH2M']['ANN'])
    if not (-20 <= t <= 50 and 0 < rh <= 100):
        raise ValueError('NASA retornou um dado ausente/inválido.')
    return t,rh,url


def buscar_clima_salvo(conn,codigo):
    cur=conn.cursor(dictionary=True)
    try:
        cur.execute('SELECT * FROM clima_municipio WHERE codigo_ibge=%s',(codigo,))
        return cur.fetchone()
    finally:
        cur.close()


def carregar_clima(conn,codigo,cidade,uf):
    """Retorna (clima, erro). Só salva resposta NASA válida."""
    cached=buscar_clima_salvo(conn,codigo)
    if cached:
        return dict(cached),None
    try:
        lat,lon,geocode_url=buscar_coordenadas(cidade,uf)
        t,rh,nasa_url=buscar_clima_nasa(lat,lon)
        cur=conn.cursor()
        try:
            cur.execute('''INSERT INTO clima_municipio
            (codigo_ibge,latitude,longitude,temperatura_c,umidade_pct,periodo_referencia,fonte_url)
            VALUES (%s,%s,%s,%s,%s,%s,%s)
            ON DUPLICATE KEY UPDATE latitude=VALUES(latitude),longitude=VALUES(longitude),
            temperatura_c=VALUES(temperatura_c),umidade_pct=VALUES(umidade_pct),
            periodo_referencia=VALUES(periodo_referencia),fonte_url=VALUES(fonte_url)''',
            (codigo,lat,lon,t,rh,'Climatologia NASA POWER (ANN); coordenadas Open-Meteo',nasa_url))
            conn.commit()
        finally:
            cur.close()
        return {'latitude':lat,'longitude':lon,'temperatura_c':t,'umidade_pct':rh,
                'fonte_url':nasa_url,'periodo_referencia':'Climatologia NASA POWER (ANN)'},None
    except Exception as exc:
        return None,str(exc)
