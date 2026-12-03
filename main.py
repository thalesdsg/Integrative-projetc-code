"""Projeto Integrador: Efeitos patológicos da maresia em estruturas de aço carbono.
CLI MySQL, entrada município/material/1–5 anos, dose-resposta ISO 9223 + tempo ISO 9224.
AVISO: não é laudo ou predição local enquanto deposições de cloretos/SO2 forem hipóteses.
"""
import sys
try:
    import mysql.connector
except ImportError:
    sys.exit('Instale primeiro: py -m pip install -r requirements.txt')
try:
    import config
except ImportError:
    sys.exit('Copie config.example.py como config.py e configure a senha do MySQL.')
from modelo import (material_referencia,taxa_primeiro_ano,perda_apos_anos,
                    classificacao_didatica,formato,PD_PADRAO,SD_PADRAO,
                    T_PADRAO,RH_PADRAO,ISO_9223,ISO_9224,ARTIGO,EXPOENTES)
from dados_ambientais import carregar_clima, NASA_BASE, GEOCODING
from exposicao_maritima import obter_exposicao, hipotese_sal_por_distancia

SEPARADOR = '='*65
GRAUS = ('BAIXO','MODERADO','ELEVADO')


def conectar():
    return mysql.connector.connect(host=config.DB_HOST, port=config.DB_PORT,
       user=config.DB_USER,password=config.DB_PASSWORD,database=config.DB_NAME)


def listar(conn,sql,titulo):
    cur=conn.cursor()
    try:
        cur.execute(sql)
        itens=cur.fetchall()
    finally:
        cur.close()
    if not itens:
        print('Sem itens cadastrados. Importe banco_completo.sql antes.')
        return None
    print('\n'+titulo)
    for n,item in enumerate(itens,1):
        print(f'{n:3}. {item[1]} - {item[2]}' if titulo=='MUNICÍPIOS' else f'{n:3}. {item[2]}')
    while True:
        v=input('Número (0 para voltar): ').strip()
        if v=='0':return None
        if v.isdecimal() and 1<=int(v)<=len(itens):return itens[int(v)-1]
        print('Digite um dos números da lista.')


def anos_entrada():
    while True:
        v=input('Tempo de exposição: escolha 1, 2, 3, 4 ou 5 anos: ').strip()
        if v in ('1','2','3','4','5'):return int(v)
        print('Só são permitidos anos inteiros de 1 até 5.')


def medicoes(conn,mun_id,mat_id):
    c=conn.cursor(dictionary=True)
    try:
        c.execute('''SELECT mc.local_medicao, mc.periodo_dias, mc.perda_espessura_um,
           f.titulo,f.url FROM medicoes_corrosao mc JOIN fontes f ON f.id=mc.fonte_id
           WHERE mc.municipio_id=%s AND mc.material_id=%s
           ORDER BY mc.local_medicao''',(mun_id,mat_id))
        return c.fetchall()
    finally:c.close()


def gravar(conn,municipio,material,anos,taxa,perda,detalhe):
    c=conn.cursor()
    try:
        c.execute('''INSERT INTO simulacoes
        (municipio_id,material_id,tempo_anos,categoria_iso,parametro_id,
         taxa_um_ano,perda_estimada_um,perda_estimada_mm,observacao)
         VALUES (%s,%s,%s,NULL,NULL,%s,%s,%s,%s)''',
          (municipio[0],material[0],anos,taxa,perda,perda/1000,detalhe))
        conn.commit()
    finally:c.close()


def tabela(grau):
    print('\nTABELA DE GRAUS — classificação DIDÁTICA da equipe')
    for x,texto in [('BAIXO','menor intensidade'),('MODERADO','intensidade intermediária'),
                   ('ELEVADO','maior intensidade')]:
        marca='<<< RESULTADO DO MODELO' if x==grau else ''
        print(f'  {x:<10} | {texto:<26} {marca}')


def detalhes(dados):
    print('\n'+SEPARADOR+'\nDETALHES TÉCNICOS E FONTES\n'+SEPARADOR)
    print('Equação 1º ano: funções de dose-resposta ISO 9223:2012.')
    print('Equação temporal: D(t) = r_corr * t^b (ISO 9224:2012).')
    print('Metal de referência:',dados['metal'])
    print('Taxa do primeiro ano (calculada):',formato(dados['taxa'],4),'µm/ano')
    print('Expoente temporal b:',EXPOENTES[dados['metal']])
    print('Perda acumulada em',dados['anos'],'ano(s):',formato(dados['perda'],4),'µm, ou',formato(dados['perda']/1000,6),'mm')
    print('Temperatura:',formato(dados['temp'],2),'°C | Umidade:',formato(dados['rh'],2),'%')
    print('Origem do clima:', dados['origem_clima'])
    print('SO2 (Pd) hipotético:',formato(PD_PADRAO,2),'mg/m²/dia')
    print('Cloretos (Sd) hipotéticos:',formato(dados['sd'],2),'mg/m²/dia')
    print('Hipótese de sal:',dados['descricao_sal'])
    if dados['distancia'] is not None:
        print('Distância aproximada ponto do município/costa:',formato(dados['distancia'],2),'km')
        print('Fonte cartográfica: GSHHG (base local simplificada)')
    else:
        print('Distância à costa indisponível; hipótese padrão aplicada.')
    print('Categoria de referência da taxa do primeiro ano:',dados['iso'])
    print('Método do grau:',dados['criterio'])
    print('Observação do material:',dados['obs_material'] or 'Metal ISO de referência')
    print('\nFONTES DAS EQUAÇÕES:')
    print('ISO 9223:2012:',ISO_9223)
    print('ISO 9224:2012:',ISO_9224)
    print('Dados de temperatura e umidade, quando disponíveis:',dados['fonte_clima'])
    print('Geocodificação por Open-Meteo:',GEOCODING)
    if dados['medicoes']:
        print('\nMEDIÇÕES PUBLICADAS PARA LOCAIS ESPECÍFICOS DA CIDADE:')
        for x in dados['medicoes']:
            print(f"- {x['local_medicao']}: {x['perda_espessura_um']} µm, {x['periodo_dias']} dias")
        print('Artigo:',ARTIGO)
        print('Essas observações não foram usadas para atribuir uma taxa ao município inteiro.')
    else:
        print('\nSem ensaios locais cadastrados para este material/cidade.')
    print('\nLIMITAÇÃO: as deposições de sal e SO2 não foram medidas para o local.')
    print('O resultado NÃO é previsão validada da cidade nem avaliação de segurança.')
    print('A conversão de distância para cloretos é HIPÓTESE da equipe, não fórmula ISO.')
    print('Para alumínio, perda média não permite avaliar corrosão localizada/pites.')


def simular(conn):
    municipio=listar(conn,'SELECT id,nome,uf,codigo_ibge FROM municipios ORDER BY nome,uf','MUNICÍPIOS')
    if not municipio:return
    material=listar(conn,'SELECT id,codigo,nome FROM materiais WHERE ativo=1 ORDER BY id','MATERIAIS')
    if not material:return
    anos=anos_entrada()
    metal,obs_material=material_referencia(material[1])
    print('\nBuscando clima do município (pode requerer internet)...')
    clima,erro=carregar_clima(conn,municipio[3],municipio[1],municipio[2])
    if clima:
        temp,rh=float(clima['temperatura_c']),float(clima['umidade_pct'])
        origem='Climatologia NASA POWER no ponto geográfico representativo do município'
        fonte=clima['fonte_url']
        clima_tipo='NASA POWER (obtido da internet ou cache MySQL)'
    else:
        temp,rh=T_PADRAO,RH_PADRAO
        origem='VALORES DEMONSTRATIVOS: dados climáticos não obtidos'
        fonte='https://power.larc.nasa.gov/docs/services/api/temporal/climatology/'
        clima_tipo='HIPÓTESE climática fixa: 25°C e 75% UR'
        print('Aviso: sem clima verificado. Usaremos valores hipotéticos demonstrativos.')
        if erro:print('Motivo da indisponibilidade:',erro[:180])
    # Só estimamos distância se NASA retornar geocoordenadas válidas.
    # Distância de centro municipal à linha de costa NÃO indica distância da peça.
    distancia=None
    sd=SD_PADRAO
    descricao_sal='Hipótese FIXA de referência: sal sem medição geográfica local.'
    erro_costa=None
    if clima and clima.get('latitude') is not None and clima.get('longitude') is not None:
        print('Calculando proximidade do litoral com base local (sem internet)...')
        distancia,erro_costa=obter_exposicao(conn,municipio[3],clima['latitude'],clima['longitude'])
        if distancia is not None:
            sd,descricao_sal=hipotese_sal_por_distancia(distancia)
        elif erro_costa:
            print('Aviso: distância ao litoral não verificada; mantido sal padrão.')
            print('Motivo:',erro_costa[:120])
    taxa=taxa_primeiro_ano(metal,temp,rh,pd=PD_PADRAO,sd=sd)
    perda=perda_apos_anos(taxa,anos,metal)
    grau,iso,criterio=classificacao_didatica(taxa,metal)
    ensaios=medicoes(conn,municipio[0],material[0])
    dados=dict(anos=anos,metal=metal,taxa=taxa,perda=perda,temp=temp,rh=rh,
       origem_clima=origem,fonte_clima=fonte,obs_material=obs_material,
       grau=grau,iso=iso,criterio=criterio,medicoes=ensaios,
       sd=sd,descricao_sal=descricao_sal,distancia=distancia)
    print('\n'+SEPARADOR+'\nRESULTADO SIMPLES — PROJETO MARESIA\n'+SEPARADOR)
    print(f'Cidade: {municipio[1]} - {municipio[2]}')
    print('Material:',material[2])
    print('Tempo escolhido:',anos,'ano(s)')
    print('Clima usado:',clima_tipo)
    print('Exposição à maresia:',descricao_sal)
    if distancia is not None: print('Distância aproximada da cidade à costa:',formato(distancia,1),'km (base local GSHHG)')
    print('\nRESULTADO NUMÉRICO DO MODELO (cenário hipotético):')
    print('Perda calculada:',formato(perda/1000,5),'mm em',anos,'ano(s)')
    print('Taxa calculada para o 1º ano:',formato(taxa,2),'micrômetros por ano')
    tabela(grau)
    print('\nGRAU DESTACADO:',grau)
    print('O grau descreve o modelo de referência, NÃO o estado real da peça.')
    if ensaios:
        print('Medições locais reais cadastradas:',len(ensaios),'(veja detalhes técnicos).')
    print('\nFONTES: ISO 9223:2012',ISO_9223)
    print('        ISO 9224:2012',ISO_9224)
    if clima:print('        Clima:',fonte)
    print('ATENÇÃO: o sal e o SO2 NÃO são medições do município.')
    print('A distância considera a localização aproximada da cidade, NÃO da peça.')
    print('Os valores de sal por faixa de distância são HIPÓTESES DIDÁTICAS.')
    if obs_material:print('Nota:',obs_material)
    gravar(conn,municipio,material,anos,taxa,perda,
      f'PROJEÇÃO DIDÁTICA NÃO VALIDADA; {grau}; {origem}; Pd={PD_PADRAO}, Sd={sd}; distância_ponto_costa_km={distancia}; {descricao_sal}; {obs_material}')
    while True:
        print('\n1. Ver detalhes técnicos e medições')
        print('0. Voltar ao menu')
        op=input('Opção: ').strip()
        if op=='1':detalhes(dados)
        elif op=='0':return
        else:print('Escolha 1 ou 0.')


def historico(conn):
    c=conn.cursor()
    try:
        c.execute('''SELECT s.id,m.nome,m.uf,ma.nome,s.tempo_anos,
          s.taxa_um_ano,s.perda_estimada_mm,s.criado_em
          FROM simulacoes s JOIN municipios m ON m.id=s.municipio_id
          JOIN materiais ma ON ma.id=s.material_id
          ORDER BY s.id DESC LIMIT 30''')
        rows=c.fetchall()
    finally:c.close()
    if not rows:
        print('Nenhuma simulação registrada.')
    for r in rows:
        print(f'#{r[0]} | {r[1]}-{r[2]} | {r[3]} | {r[4]} ano(s) | '
              f'taxa={r[5] if r[5] is not None else "n/d"} µm/ano | '
              f'perda={r[6] if r[6] is not None else "n/d"} mm | {r[7]}')


def main():
    print('PROJETO MARESIA — COSTA OFFLINE 1.2 | 1 A 5 ANOS')
    try:conn=conectar()
    except Exception as exc:
        print('Erro ao conectar MySQL:',exc)
        print('Confira config.py e se executou banco_completo.sql no Workbench.')
        return
    try:
        while True:
            print('\n1. Nova simulação\n2. Histórico\n0. Sair')
            op=input('Opção: ').strip()
            try:
                if op=='1':simular(conn)
                elif op=='2':historico(conn)
                elif op=='0':break
                else:print('Escolha 1, 2 ou 0.')
            except mysql.connector.Error as exc:
                conn.rollback()
                print('Erro SQL:',exc)
                print('Confira se banco_completo.sql foi executado integralmente.')
            except (ValueError,KeyError,OverflowError) as exc:
                print('Não foi possível calcular:',exc)
    finally:conn.close()


if __name__=='__main__':main()
