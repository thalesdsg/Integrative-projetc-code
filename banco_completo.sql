-- Projeto Integrador: Efeitos patológicos da maresia em estruturas de aço carbono
-- MySQL 8.0+ | Reexecute com cuidado: não apaga tabelas existentes nem histórico.
CREATE DATABASE IF NOT EXISTS projeto_maresia CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE projeto_maresia;

CREATE TABLE IF NOT EXISTS municipios (
 id INT AUTO_INCREMENT PRIMARY KEY,
 codigo_ibge VARCHAR(12) NOT NULL,
 nome VARCHAR(120) NOT NULL,
 uf CHAR(2) NOT NULL,
 estado VARCHAR(80),
 regiao VARCHAR(40),
 area_km2 DECIMAL(12,3),
 fonte_dados VARCHAR(255) NOT NULL DEFAULT 'IBGE — Municípios defrontantes com o mar 2024 (arquivo fornecido no projeto)',
 UNIQUE KEY uq_municipio_ibge (codigo_ibge),
 KEY ix_municipio_nome (nome,uf)
);

CREATE TABLE IF NOT EXISTS materiais (
 id INT AUTO_INCREMENT PRIMARY KEY,
 codigo VARCHAR(40) NOT NULL UNIQUE,
 nome VARCHAR(120) NOT NULL UNIQUE,
 grupo_material VARCHAR(60) NOT NULL,
 descricao TEXT,
 ativo BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS fontes (
 id INT AUTO_INCREMENT PRIMARY KEY,
 titulo VARCHAR(255) NOT NULL,
 autores_instituicao VARCHAR(255),
 ano SMALLINT,
 url VARCHAR(1000) NOT NULL,
 doi VARCHAR(255),
 tipo_fonte VARCHAR(80),
 observacoes TEXT,
 verificada BOOLEAN NOT NULL DEFAULT TRUE,
 UNIQUE KEY uq_fonte_url (url(255))
);

-- Valores documentados de corrosividade atmosférica por categoria ISO.
-- Faixas aplicáveis a metais-padrão e ao PRIMEIRO ANO de exposição, não taxas universais de qualquer peça.
CREATE TABLE IF NOT EXISTS faixas_corrosividade (
 id INT AUTO_INCREMENT PRIMARY KEY,
 material_codigo VARCHAR(40) NOT NULL,
 categoria_iso VARCHAR(3) NOT NULL,
 taxa_min_um_ano DECIMAL(12,4),
 taxa_max_um_ano DECIMAL(12,4) NOT NULL,
 limite_min_inclusivo BOOLEAN NOT NULL DEFAULT FALSE,
 fonte_id INT NOT NULL,
 periodo_referencia VARCHAR(100) NOT NULL DEFAULT 'Primeiro ano de exposição',
 observacoes TEXT,
 FOREIGN KEY (material_codigo) REFERENCES materiais(codigo),
 FOREIGN KEY (fonte_id) REFERENCES fontes(id),
 UNIQUE KEY uq_faixa (material_codigo,categoria_iso)
);

-- Taxas pontuais só entram aqui quando há estudo/medição compatível e referência conferida.
-- Não foram inventadas taxas para aço baixo/médio/alto carbono nem para ferro genérico.
CREATE TABLE IF NOT EXISTS parametros (
 id INT AUTO_INCREMENT PRIMARY KEY,
 material_id INT NOT NULL,
 fonte_id INT NOT NULL,
 taxa_um_ano DECIMAL(12,4) NOT NULL,
 unidade VARCHAR(30) NOT NULL DEFAULT 'µm/ano',
 descricao TEXT NOT NULL,
 condicoes_exposicao TEXT,
 pagina_tabela VARCHAR(100),
 ativo BOOLEAN NOT NULL DEFAULT FALSE,
 FOREIGN KEY (material_id) REFERENCES materiais(id),
 FOREIGN KEY (fonte_id) REFERENCES fontes(id)
);

CREATE TABLE IF NOT EXISTS simulacoes (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 municipio_id INT NOT NULL,
 material_id INT NOT NULL,
 tempo_anos DECIMAL(8,2) NOT NULL,
 categoria_iso VARCHAR(3),
 parametro_id INT,
 taxa_um_ano DECIMAL(12,4),
 perda_estimada_um DECIMAL(14,4),
 perda_estimada_mm DECIMAL(14,6),
 observacao TEXT,
 criado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (municipio_id) REFERENCES municipios(id),
 FOREIGN KEY (material_id) REFERENCES materiais(id),
 FOREIGN KEY (parametro_id) REFERENCES parametros(id)
);

INSERT IGNORE INTO materiais(codigo,nome,grupo_material,descricao) VALUES
('ACO_BAIXO_CARBONO','Aço de baixo carbono','Aço carbono','Separado para identificação do tipo; taxa específica por teor de carbono não cadastrada sem fonte comparável.'),
('ACO_MEDIO_CARBONO','Aço de médio carbono','Aço carbono','Separado para identificação do tipo; taxa específica por teor de carbono não cadastrada sem fonte comparável.'),
('ACO_ALTO_CARBONO','Aço de alto carbono','Aço carbono','Separado para identificação do tipo; taxa específica por teor de carbono não cadastrada sem fonte comparável.'),
('FERRO','Ferro (tipo não especificado)','Ferro','Categoria genérica; ferro fundido e aço não são equivalentes. Exige especificação para estimar taxa.'),
('ALUMINIO','Alumínio (liga não especificada)','Alumínio','A taxa depende da liga e das condições de exposição.'),
('COBRE','Cobre','Cobre','A taxa depende das condições de exposição.'),
('ZINCO','Zinco','Zinco','A taxa depende das condições de exposição.'),
('ISO_ACO_CARBONO','Aço carbono (referência ISO genérica)','Referência técnica','Registro interno de referência ISO; não é uma opção de material para simulação.');
UPDATE materiais SET ativo=FALSE WHERE codigo='ISO_ACO_CARBONO';

INSERT IGNORE INTO fontes(titulo,autores_instituicao,ano,url,doi,tipo_fonte,observacoes,verificada) VALUES
('ISO 9223:2012 — Corrosion of metals and alloys: Corrosivity of atmospheres — Classification, determination and estimation','International Organization for Standardization',2012,'https://www.iso.org/standard/53499.html',NULL,'Norma técnica','Fonte oficial. Define categorias de corrosividade atmosférica e taxas de primeiro ano para metais-padrão. Não atribui uma taxa específica por município ou teor de carbono.',TRUE),
('Atmospheric Corrosion of Different Steel Types in Urban and Marine Exposure','Materials (MDPI)',2024,'https://www.mdpi.com/1996-1944/17/24/6211',NULL,'Artigo científico','Artigo sobre corrosão atmosférica de tipos de aço em exposições urbanas e marinhas; usar para contextualização e consultar métodos/tabelas antes de extrair dados específicos.',TRUE),
('The atmospheric corrosion kinetics of low carbon steel in a tropical marine environment','Corrosion Science',2010,'https://doi.org/10.1016/j.corsci.2010.01.022','10.1016/j.corsci.2010.01.022','Artigo científico','Estudo de perda de massa em exposição marinha tropical até 36 meses; resumo indica que a velocidade varia com o tempo. Não inserir taxa única sem extrair os dados completos e condições.',TRUE),
('Effect on marine immersion corrosion of carbon content of low alloy steels','Corrosion Science',2003,'https://doi.org/10.1016/S0010-938X(03)00068-4','10.1016/S0010-938X(03)00068-4','Artigo científico','Estudo de corrosão por imersão marinha; conclui que efeito do carbono varia com a fase/processo. Não equivale automaticamente à corrosão atmosférica da maresia.',TRUE),
('Municípios defrontantes com o mar — edição 2024','IBGE',2024,'https://www.ibge.gov.br/geociencias/organizacao-do-territorio/estrutura-territorial/24072-municipios-defrontantes-com-o-mar.html',NULL,'Base geográfica oficial','O IBGE informa 279 municípios mais a área da Lagoa dos Patos. O CSV original do projeto tem 280 linhas; conferir e reconciliar eventuais diferenças antes de declarar que a lista corresponde exatamente à publicação oficial.',TRUE),
('Normais Climatológicas do Brasil','Instituto Nacional de Meteorologia (INMET)',NULL,'https://portal.inmet.gov.br/normais',NULL,'Dados climáticos','Fonte candidata para umidade, temperatura e precipitação. Os dados não foram importados para este banco.',TRUE),
('Banco de Dados Meteorológicos para Ensino e Pesquisa (BDMEP)','Instituto Nacional de Meteorologia (INMET)',NULL,'https://portal.inmet.gov.br/servicos/bdmep-dados-historicos',NULL,'Dados climáticos','Fonte candidata para dados históricos observados. Os dados não foram importados para este banco.',TRUE);

-- Faixas ISO 9223 de taxa de corrosão no primeiro ano (µm/ano).
-- Carbon steel: C1 <=1.3; C2 >1.3–25; C3 >25–50; C4 >50–80; C5 >80–200; CX >200–700.
-- Zinc: C1 <=0.1; C2 >0.1–0.7; C3 >0.7–2.1; C4 >2.1–4.2; C5 >4.2–8.4; CX >8.4–25.

-- Municípios importados do CSV geográfico entregue anteriormente no projeto.
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4202107','Barra Velha','SC','Santa Catarina','Sul',138.947);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3302601','Mangaratiba','RJ','Rio de Janeiro','Sudeste',367.606);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3200409','Anchieta','ES','Espírito Santo','Sudeste',409.691);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3300258','Arraial do Cabo','RJ','Rio de Janeiro','Sudeste',152.106);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4208203','Itajaí','SC','Santa Catarina','Sul',289.215);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2302602','Camocim','CE','Ceará','Nordeste',1120.449);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2908606','Conde','BA','Bahia','Nordeste',931.106);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3202207','Fundão','ES','Espírito Santo','Sudeste',286.854);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4109609','Guaratuba','PR','Paraná','Sul',1326.67);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1600204','Calçoene','AP','Amapá','Norte',14117.297);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4321501','Torres','RS','Rio Grande do Sul','Sul',161.63);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2407203','Macau','RN','Rio Grande do Norte','Nordeste',775.302);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2303501','Cascavel','CE','Ceará','Nordeste',838.115);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3518701','Guarujá','SP','São Paulo','Sudeste',144.794);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2302206','Beberibe','CE','Ceará','Nordeste',1596.75);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2800605','Barra dos Coqueiros','SE','Sergipe','Nordeste',92.268);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2704500','Maragogi','AL','Alagoas','Nordeste',333.951);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1507904','Soure','PA','Pará','Norte',2857.349);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4213500','Porto Belo','SC','Santa Catarina','Sul',93.673);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2305357','Icapuí','CE','Ceará','Nordeste',421.442);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2104305','Godofredo Viana','MA','Maranhão','Nordeste',725.707);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2504603','Conde','PB','Paraíba','Nordeste',171.267);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3520301','Iguape','SP','São Paulo','Sudeste',1978.795);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1500909','Augusto Corrêa','PA','Pará','Norte',1099.58);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2700607','Barra de São Miguel','AL','Alagoas','Nordeste',74.332);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1506203','Salinópolis','PA','Pará','Norte',226.12);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4208302','Itapema','SC','Santa Catarina','Sul',58.21);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2110203','Santa Rita','MA','Maranhão','Nordeste',756.797);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3205309','Vitória','ES','Espírito Santo','Sudeste',97.123);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2512903','Rio Tinto','PB','Paraíba','Nordeste',465.24);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2910602','Esplanada','BA','Bahia','Nordeste',1299.355);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2402204','Canguaretama','RN','Rio Grande do Norte','Nordeste',245.485);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2110278','Santo Amaro do Maranhão','MA','Maranhão','Nordeste',1582.806);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3302700','Maricá','RJ','Rio de Janeiro','Sudeste',361.572);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2301000','Aquiraz','CE','Ceará','Nordeste',480.236);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4323804','Xangri-lá','RS','Rio Grande do Sul','Sul',60.756);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4304630','Capão da Canoa','RS','Rio Grande do Sul','Sul',98.383);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2611606','Recife','PE','Pernambuco','Nordeste',218.843);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4119954','Pontal do Paraná','PR','Paraná','Sul',200.83);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2613404','São José da Coroa Grande','PE','Pernambuco','Nordeste',69.184);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2703759','Jequiá da Praia','AL','Alagoas','Nordeste',334.619);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2100204','Alcântara','MA','Maranhão','Nordeste',1167.964);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3204906','São Mateus','ES','Espírito Santo','Sudeste',2346.049);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2408201','Nísia Floresta','RN','Rio Grande do Norte','Nordeste',307.719);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3304151','Quissamã','RJ','Rio de Janeiro','Sudeste',719.643);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2102606','Cândido Mendes','MA','Maranhão','Nordeste',1643.796);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2706802','Piaçabuçu','AL','Alagoas','Nordeste',243.686);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2401859','Caiçara do Norte','RN','Rio Grande do Norte','Nordeste',225.633);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2932507','Una','BA','Bahia','Nordeste',1126.733);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2800704','Brejo Grande','SE','Sergipe','Nordeste',141.464);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2411056','Tibau','RN','Rio Grande do Norte','Nordeste',169.365);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2606200','Goiana','PE','Pernambuco','Nordeste',445.405);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4201406','Araranguá','SC','Santa Catarina','Sul',301.806);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2403608','Extremoz','RN','Rio Grande do Norte','Nordeste',140.639);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1506302','Salvaterra','PA','Pará','Norte',918.563);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2920700','Maraú','BA','Bahia','Nordeste',848.885);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4218004','Tijucas','SC','Santa Catarina','Sul',279.263);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2925501','Prado','BA','Bahia','Nordeste',1692.1);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2917300','Ituberá','BA','Bahia','Nordeste',415.428);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2409506','Pedra Grande','RN','Rio Grande do Norte','Nordeste',221.167);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2601409','Barreiros','PE','Pernambuco','Nordeste',233.433);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3202801','Itapemirim','ES','Espírito Santo','Sudeste',550.71);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2103109','Cedral','MA','Maranhão','Nordeste',285.211);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3301306','Casimiro de Abreu','RJ','Rio de Janeiro','Sudeste',462.918);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3205002','Serra','ES','Espírito Santo','Sudeste',547.631);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4312500','Mostardas','RS','Rio Grande do Sul','Sul',1977.442);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4317301','Santa Vitória do Palmar','RS','Rio Grande do Sul','Sul',5206.977);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3302403','Macaé','RJ','Rio de Janeiro','Sudeste',1216.989);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2404101','Galinhos','RN','Rio Grande do Norte','Nordeste',340.769);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2111201','São José de Ribamar','MA','Maranhão','Nordeste',180.363);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2303709','Caucaia','CE','Ceará','Nordeste',1223.2);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2913457','Igrapiúna','BA','Bahia','Nordeste',591.312);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2112506','Tutóia','MA','Maranhão','Nordeste',1566.081);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3305505','Saquarema','RJ','Rio de Janeiro','Sudeste',352.13);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2307254','Jijoca de Jericoacoara','CE','Ceará','Nordeste',209.029);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2104909','Guimarães','MA','Maranhão','Nordeste',478.857);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2410256','Porto do Mangue','RN','Rio Grande do Norte','Nordeste',361.237);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3203320','Marataízes','ES','Espírito Santo','Sudeste',130.268);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2607604','Ilha de Itamaracá','PE','Pernambuco','Nordeste',66.146);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3300936','Carapebus','RJ','Rio de Janeiro','Sudeste',304.885);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4315602','Rio Grande','RS','Rio Grande do Sul','Sul',2682.867);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2917805','Jaguaripe','BA','Bahia','Nordeste',863.424);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2306405','Itapipoca','CE','Ceará','Nordeste',1596.225);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4212254','Passo de Torres','SC','Santa Catarina','Sul',92.638);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2302057','Barroquinha','CE','Ceará','Nordeste',385.59);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2101251','Bacabeira','MA','Maranhão','Nordeste',542.961);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3201605','Conceição da Barra','ES','Espírito Santo','Sudeste',1182.587);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2704302','Maceió','AL','Alagoas','Nordeste',509.295);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2903409','Belmonte','BA','Bahia','Nordeste',1920.642);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4321352','Tavares','RS','Rio Grande do Sul','Sul',610.107);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2607208','Ipojuca','PE','Pernambuco','Nordeste',521.801);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3300100','Angra dos Reis','RJ','Rio de Janeiro','Sudeste',813.42);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4202008','Balneário Camboriú','SC','Santa Catarina','Sul',45.214);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1502509','Chaves','PA','Pará','Norte',12534.995);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2501401','Baía da Traição','PB','Paraíba','Nordeste',102.756);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2411601','São Bento do Norte','RN','Rio Grande do Norte','Nordeste',288.761);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2100832','Apicum-Açu','MA','Maranhão','Nordeste',341.12);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3303807','Paraty','RJ','Rio de Janeiro','Sudeste',924.296);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2407500','Maxaranguape','RN','Rio Grande do Norte','Nordeste',132.129);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4202073','Balneário Gaivota','SC','Santa Catarina','Sul',146.834);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3302502','Magé','RJ','Rio de Janeiro','Sudeste',390.775);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2507507','João Pessoa','PB','Paraíba','Nordeste',210.044);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4209409','Laguna','SC','Santa Catarina','Sul',333.259);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2906303','Canavieiras','BA','Bahia','Nordeste',1334.284);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4202057','Balneário Barra do Sul','SC','Santa Catarina','Sul',108.914);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1600501','Oiapoque','AP','Amapá','Norte',23058.224);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2606804','Igarassu','PE','Pernambuco','Nordeste',306.879);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2101905','Bequimão','MA','Maranhão','Nordeste',790.222);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2111300','São Luís','MA','Maranhão','Nordeste',583.063);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3548500','Santos','SP','São Paulo','Sudeste',281.033);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2917904','Jandaíra','BA','Bahia','Nordeste',640.772);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4109500','Guaraqueçaba','PR','Paraná','Sul',2011.357);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2101301','Bacuri','MA','Maranhão','Nordeste',832.084);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2805307','Pirambu','SE','Sergipe','Nordeste',208.681);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4206009','Governador Celso Ramos','SC','Santa Catarina','Sul',127.556);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2101350','Bacurituba','MA','Maranhão','Nordeste',413.651);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3509908','Cananéia','SP','São Paulo','Sudeste',1237.354);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3301900','Itaboraí','RJ','Rio de Janeiro','Sudeste',429.961);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2103703','Cururupu','MA','Maranhão','Nordeste',1255.667);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2102408','Cajapió','MA','Maranhão','Nordeste',545.244);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2306553','Itarema','CE','Ceará','Nordeste',714.833);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2509305','Mataraca','PB','Paraíba','Nordeste',182.439);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1504307','Maracanã','PA','Pará','Norte',807.628);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2503209','Cabedelo','PB','Paraíba','Nordeste',29.873);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1506112','Quatipuru','PA','Pará','Norte',302.586);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2925303','Porto Seguro','BA','Bahia','Nordeste',2285.734);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2910503','Entre Rios','BA','Bahia','Nordeste',1187.766);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4207304','Imbituba','SC','Santa Catarina','Sul',181.577);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3531100','Mongaguá','SP','São Paulo','Sudeste',142.755);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2205706','Luís Correia','PI','Piauí','Nordeste',1074.133);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2700508','Barra de Santo Antônio','AL','Alagoas','Nordeste',131.364);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2109056','Porto Rico do Maranhão','MA','Maranhão','Nordeste',244.979);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1502608','Colares','PA','Pará','Norte',384.068);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2804904','Pacatuba','SE','Sergipe','Nordeste',381.428);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2703601','Japaratinga','AL','Alagoas','Nordeste',85.699);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2702306','Coruripe','AL','Alagoas','Nordeste',897.431);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4212809','Balneário Piçarras','SC','Santa Catarina','Sul',99.355);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1507474','São João de Pirabas','PA','Pará','Norte',668.058);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2913606','Ilhéus','BA','Bahia','Nordeste',1588.555);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4313656','Palmares do Sul','RS','Rio Grande do Sul','Sul',949.201);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2105104','Icatu','MA','Maranhão','Nordeste',1124.446);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2408953','Rio do Fogo','RN','Rio Grande do Norte','Nordeste',151.097);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3550704','São Sebastião','SP','São Paulo','Sudeste',402.395);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2312403','São Gonçalo do Amarante','CE','Ceará','Nordeste',842.68);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2914901','Itacaré','BA','Bahia','Nordeste',726.265);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2304400','Fortaleza','CE','Ceará','Nordeste',312.353);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2921005','Mata de São João','BA','Bahia','Nordeste',605.168);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2414407','Touros','RN','Rio Grande do Norte','Nordeste',753.961);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4301057','Arroio do Sal','RS','Rio Grande do Sul','Sul',119.16);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2111003','São João Batista','MA','Maranhão','Nordeste',649.956);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2513703','Santa Rita','PB','Paraíba','Nordeste',718.576);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2304459','Fortim','CE','Ceará','Nordeste',285.024);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3300704','Cabo Frio','RJ','Rio de Janeiro','Sudeste',413.449);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4305454','Cidreira','RS','Rio Grande do Sul','Sul',243.419);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2102903','Carutapera','MA','Maranhão','Nordeste',1260.569);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2402600','Ceará-Mirim','RN','Rio Grande do Norte','Nordeste',724.838);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4201307','Araquari','SC','Santa Catarina','Sul',386.693);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2803203','Itaporanga d''Ajuda','SE','Sergipe','Nordeste',739.702);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1504406','Marapanim','PA','Pará','Norte',804.625);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2408102','Natal','RN','Rio Grande do Norte','Nordeste',167.401);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2609600','Olinda','PE','Pernambuco','Nordeste',41.3);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2610707','Paulista','PE','Pernambuco','Nordeste',96.932);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2906907','Caravelas','BA','Bahia','Nordeste',2377.889);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3304904','São Gonçalo','RJ','Rio de Janeiro','Sudeste',248.16);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2614204','Sirinhaém','PE','Pernambuco','Nordeste',374.321);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4318507','São José do Norte','RS','Rio Grande do Sul','Sul',1072.338);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2404408','Grossos','RN','Rio Grande do Norte','Nordeste',124.538);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2509057','Marcação','PB','Paraíba','Nordeste',122.665);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4216206','São Francisco do Sul','SC','Santa Catarina','Sul',493.266);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4205704','Garopaba','SC','Santa Catarina','Sul',114.773);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3555406','Ubatuba','SP','São Paulo','Sudeste',708.105);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2708709','São Miguel dos Milagres','AL','Alagoas','Nordeste',76.852);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1507102','São Caetano de Odivelas','PA','Pará','Norte',464.166);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2922003','Mucuri','BA','Bahia','Nordeste',1787.626);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2607901','Jaboatão dos Guararapes','PE','Pernambuco','Nordeste',258.724);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3304557','Rio de Janeiro','RJ','Rio de Janeiro','Sudeste',1200.33);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1508209','Vigia','PA','Pará','Norte',401.589);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2112407','Turiaçu','MA','Maranhão','Nordeste',2622.281);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3304524','Rio das Ostras','RJ','Rio de Janeiro','Sudeste',228.044);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2932903','Valença','BA','Bahia','Nordeste',1123.975);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3522109','Itanhaém','SP','São Paulo','Sudeste',601.711);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4212502','Penha','SC','Santa Catarina','Sul',57.752);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2109601','Rosário','MA','Maranhão','Nordeste',647.998);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2508604','Lucena','PB','Paraíba','Nordeste',93.8);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4118204','Paranaguá','PR','Paraná','Sul',822.838);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1600303','Macapá','AP','Amapá','Norte',6563.849);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4321600','Tramandaí','RS','Rio Grande do Sul','Sul',142.878);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2413201','Senador Georgino Avelino','RN','Rio Grande do Norte','Nordeste',26.1);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2101707','Barreirinhas','MA','Maranhão','Nordeste',3046.308);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3203205','Linhares','ES','Espírito Santo','Sudeste',3496.263);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3305000','São João da Barra','RJ','Rio de Janeiro','Sudeste',452.396);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2927705','Santa Cruz Cabrália','BA','Bahia','Nordeste',1462.942);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3520400','Ilhabela','SP','São Paulo','Sudeste',346.389);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2401404','Baía Formosa','RN','Rio Grande do Norte','Nordeste',247.484);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2101103','Axixá','MA','Maranhão','Nordeste',160.462);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4310330','Imbé','RS','Rio Grande do Sul','Sul',39.766);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3301702','Duque de Caxias','RJ','Rio de Janeiro','Sudeste',467.319);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4208807','Jaguaruna','SC','Santa Catarina','Sul',326.362);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2300200','Acaraú','CE','Ceará','Nordeste',842.47);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3520426','Ilha Comprida','SP','São Paulo','Sudeste',196.567);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2800308','Aracaju','SE','Sergipe','Nordeste',182.163);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2919207','Lauro de Freitas','BA','Bahia','Nordeste',57.942);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2706448','Paripueira','AL','Alagoas','Nordeste',92.813);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3200607','Aracruz','ES','Espírito Santo','Sudeste',1420.285);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2202083','Cajueiro da Praia','PI','Piauí','Nordeste',271.165);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2404507','Guamaré','RN','Rio Grande do Norte','Nordeste',258.307);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1504109','Magalhães Barata','PA','Pará','Norte',323.984);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2301109','Aracati','CE','Ceará','Nordeste',1227.196);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4208450','Itapoá','SC','Santa Catarina','Sul',245.394);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2905701','Camaçari','BA','Bahia','Nordeste',785.421);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2204659','Ilha Grande','PI','Piauí','Nordeste',129.696);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4301636','Balneário Pinhal','RS','Rio Grande do Sul','Sul',102.387);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2403251','Parnamirim','RN','Rio Grande do Norte','Nordeste',124.006);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2207702','Parnaíba','PI','Piauí','Nordeste',436.907);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4211306','Navegantes','SC','Santa Catarina','Sul',111.377);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3202405','Guarapari','ES','Espírito Santo','Sudeste',589.825);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4205407','Florianópolis','SC','Santa Catarina','Sul',674.844);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1508308','Viseu','PA','Pará','Norte',4972.936);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3303302','Niterói','RJ','Rio de Janeiro','Sudeste',133.757);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3302007','Itaguaí','RJ','Rio de Janeiro','Sudeste',282.607);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2313500','Trairi','CE','Ceará','Nordeste',928.726);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2802106','Estância','SE','Sergipe','Nordeste',647.344);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2107506','Paço do Lumiar','MA','Maranhão','Nordeste',127.193);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4201950','Balneário Arroio do Silva','SC','Santa Catarina','Sul',94.315);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2106201','Luís Domingues','MA','Maranhão','Nordeste',467.251);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2414209','Tibau do Sul','RN','Rio Grande do Norte','Nordeste',102.68);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2614857','Tamandaré','PE','Pernambuco','Nordeste',213.75);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2923001','Nova Viçosa','BA','Bahia','Nordeste',1316.379);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2704708','Marechal Deodoro','AL','Alagoas','Nordeste',340.987);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2707800','Roteiro','AL','Alagoas','Nordeste',128.869);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2304251','Cruz','CE','Ceará','Nordeste',335.921);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2706505','Passo de Camaragibe','AL','Alagoas','Nordeste',251.169);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4220000','Balneário Rincão','SC','Santa Catarina','Sul',63.512);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3541000','Praia Grande','SP','São Paulo','Sudeste',149.652);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3506359','Bertioga','SP','São Paulo','Sudeste',491.546);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2605459','Fernando de Noronha','PE','Pernambuco','Nordeste',18.609);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1502905','Curuçá','PA','Pará','Norte',676.322);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2300754','Amontada','CE','Ceará','Nordeste',1175.044);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3551009','São Vicente','SP','São Paulo','Sudeste',148.151);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3204203','Piúma','ES','Espírito Santo','Sudeste',74.046);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2707404','Porto de Pedras','AL','Alagoas','Nordeste',256.526);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3301850','Guapimirim','RJ','Rio de Janeiro','Sudeste',358.443);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2905800','Camamu','BA','Bahia','Nordeste',839.702);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2108058','Paulino Neves','MA','Maranhão','Nordeste',979.482);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2922607','Nilo Peçanha','BA','Bahia','Nordeste',388.936);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4115705','Matinhos','PR','Paraná','Sul',117.479);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2927408','Salvador','BA','Bahia','Nordeste',692.589);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2401107','Areia Branca','RN','Rio Grande do Norte','Nordeste',342.749);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4202453','Bombinhas','SC','Santa Catarina','Sul',35.143);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3301009','Campos dos Goytacazes','RJ','Rio de Janeiro','Sudeste',4032.487);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4313508','Osório','RS','Rio Grande do Sul','Sul',663.878);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2905404','Cairu','BA','Bahia','Nordeste',448.846);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2105005','Humberto de Campos','MA','Maranhão','Nordeste',1714.625);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3304755','São Francisco de Itabapoana','RJ','Rio de Janeiro','Sudeste',1118.037);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3510500','Caraguatatuba','SP','São Paulo','Sudeste',484.947);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2412559','São Miguel do Gostoso','RN','Rio Grande do Norte','Nordeste',431.445);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2111789','Serrano do Maranhão','MA','Maranhão','Nordeste',1185.31);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2900801','Alcobaça','BA','Bahia','Nordeste',1477.929);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2310209','Paracuru','CE','Ceará','Nordeste',304.736);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2932705','Uruçuca','BA','Bahia','Nordeste',510.098);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4212304','Paulo Lopes','SC','Santa Catarina','Sul',446.165);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2109403','Primeira Cruz','MA','Maranhão','Nordeste',1337.161);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1600105','Amapá','AP','Amapá','Norte',8454.846);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1508035','Tracuateua','PA','Pará','Norte',868.025);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2310258','Paraipaba','CE','Ceará','Nordeste',289.231);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4321436','Terra de Areia','RS','Rio Grande do Sul','Sul',142.304);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('1501709','Bragança','PA','Pará','Norte',2124.735);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2602902','Cabo de Santo Agostinho','PE','Pernambuco','Nordeste',445.386);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2109452','Raposa','MA','Maranhão','Nordeste',79.213);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2511905','Pitimbu','PB','Paraíba','Nordeste',135.801);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('4211900','Palhoça','SC','Santa Catarina','Sul',394.85);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2702702','Feliz Deserto','AL','Alagoas','Nordeste',110.062);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3537602','Peruíbe','SP','São Paulo','Sudeste',326.216);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3204302','Presidente Kennedy','ES','Espírito Santo','Sudeste',594.897);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3300233','Armação dos Búzios','RJ','Rio de Janeiro','Sudeste',70.977);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3300209','Araruama','RJ','Rio de Janeiro','Sudeste',638.276);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2933208','Vera Cruz','BA','Bahia','Nordeste',297.537);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('2100907','Araioses','MA','Maranhão','Nordeste',1789.73);
INSERT IGNORE INTO municipios(codigo_ibge,nome,uf,estado,regiao,area_km2) VALUES ('3205200','Vila Velha','ES','Espírito Santo','Sudeste',210.225);

-- ID da fonte ISO 9223 obtido por URL, evitando depender de um ID fixo.
INSERT IGNORE INTO faixas_corrosividade(material_codigo,categoria_iso,taxa_min_um_ano,taxa_max_um_ano,limite_min_inclusivo,fonte_id,observacoes)
SELECT v.material_codigo,v.categoria_iso,v.taxa_min,v.taxa_max,v.min_inclusivo,f.id,v.obs
FROM (
 SELECT 'ISO_ACO_CARBONO' material_codigo,'C1' categoria_iso,NULL taxa_min,1.3 taxa_max,TRUE min_inclusivo,'Faixa de aço carbono genérico ISO; não é específica para baixo, médio ou alto carbono.' obs UNION ALL
 SELECT 'ISO_ACO_CARBONO','C2',1.3,25,FALSE,'Faixa de aço carbono genérico ISO; não é específica para baixo, médio ou alto carbono.' UNION ALL
 SELECT 'ISO_ACO_CARBONO','C3',25,50,FALSE,'Faixa de aço carbono genérico ISO; não é específica para baixo, médio ou alto carbono.' UNION ALL
 SELECT 'ISO_ACO_CARBONO','C4',50,80,FALSE,'Faixa de aço carbono genérico ISO; não é específica para baixo, médio ou alto carbono.' UNION ALL
 SELECT 'ISO_ACO_CARBONO','C5',80,200,FALSE,'Faixa de aço carbono genérico ISO; não é específica para baixo, médio ou alto carbono.' UNION ALL
 SELECT 'ISO_ACO_CARBONO','CX',200,700,FALSE,'Faixa de aço carbono genérico ISO; não é específica para baixo, médio ou alto carbono.'
) v JOIN fontes f ON f.url='https://www.iso.org/standard/53499.html';

-- A tabela de faixas é uma referência de faixa para aço carbono em geral.
-- Não copiar automaticamente os valores para os tipos médio/alto carbono: requer evidência específica.



-- COMPLEMENTO: referencias ISO 9223 e medicoes verificadas de Sao Luis (MA)
-- Valores ISO: perda de espessura no PRIMEIRO ano de exposicao (um/ano).
-- Fonte: https://www.iso.org/standard/53499.html
INSERT IGNORE INTO faixas_corrosividade
(material_codigo,categoria_iso,taxa_min_um_ano,taxa_max_um_ano,limite_min_inclusivo,fonte_id,observacoes)
SELECT v.mat,v.cat,v.minimo,v.maximo,v.inclusivo,f.id,
       'Referencia ISO do primeiro ano; nao representa previsao por municipio.'
FROM (
 SELECT 'ZINCO' mat, 'C1' cat, NULL minimo, 0.1 maximo, TRUE inclusivo UNION ALL
 SELECT 'ZINCO','C2',0.1,0.7,FALSE UNION ALL
 SELECT 'ZINCO','C3',0.7,2.1,FALSE UNION ALL
 SELECT 'ZINCO','C4',2.1,4.2,FALSE UNION ALL
 SELECT 'ZINCO','C5',4.2,8.4,FALSE UNION ALL
 SELECT 'ZINCO','CX',8.4,25.0,FALSE UNION ALL
 SELECT 'COBRE','C1',NULL,0.1,TRUE UNION ALL
 SELECT 'COBRE','C2',0.1,0.6,FALSE UNION ALL
 SELECT 'COBRE','C3',0.6,1.3,FALSE UNION ALL
 SELECT 'COBRE','C4',1.3,2.8,FALSE UNION ALL
 SELECT 'COBRE','C5',2.8,5.6,FALSE UNION ALL
 SELECT 'COBRE','CX',5.6,10.0,FALSE
) v
JOIN fontes f ON f.url='https://www.iso.org/standard/53499.html';

CREATE TABLE IF NOT EXISTS medicoes_corrosao (
  id INT AUTO_INCREMENT PRIMARY KEY,
  municipio_id INT NOT NULL,
  local_medicao VARCHAR(150) NOT NULL,
  material_id INT NOT NULL,
  periodo_dias INT NOT NULL,
  perda_espessura_um DECIMAL(12,4),
  fonte_id INT NOT NULL,
  observacoes TEXT,
  FOREIGN KEY (municipio_id) REFERENCES municipios(id),
  FOREIGN KEY (material_id) REFERENCES materiais(id),
  FOREIGN KEY (fonte_id) REFERENCES fontes(id)
);

INSERT IGNORE INTO fontes
(titulo,autores_instituicao,ano,url,doi,tipo_fonte,observacoes,verificada)
VALUES
('Atmospheric corrosion performance of carbon steel, galvanized steel, aluminum and copper in the North Brazilian coast',
 'Y. C. Sica; E. D. Kenny; K. F. Portella; D. F. Campos Filho',2007,
 'https://doi.org/10.1590/S0103-50532007000100017',
 '10.1590/S0103-50532007000100017','Artigo cientifico',
 'Sica et al., J. Braz. Chem. Soc. 18(1), 153-166. Tabelas 8 e 9 (p. 160). Quatro locais e periodo observado.',TRUE);

-- 12 perdas de espessura medidas. 'ACS' identifica o sitio de exposicao.
-- Nao incluir aco galvanizado como se fosse zinco puro.
INSERT INTO medicoes_corrosao
(municipio_id,local_medicao,material_id,periodo_dias,perda_espessura_um,fonte_id,observacoes)
SELECT m.id,d.local,mat.id,d.dias,d.perda,f.id,d.obs
FROM (
 SELECT 'ACS 1 - Complexo Industrial Norte (Itaqui)' local,'ACO_BAIXO_CARBONO' codigo,390 dias,31.6 perda,'S1; Tabela 8; taxa reportada 29.5 um/ano' obs UNION ALL
 SELECT 'ACS 2 - Renascenca','ACO_BAIXO_CARBONO',477,19.7,'S5; Tabela 8; taxa reportada 15.0 um/ano' UNION ALL
 SELECT 'ACS 11 - Complexo Industrial Sul','ACO_BAIXO_CARBONO',371,135.5,'S17; Tabela 9; taxa reportada 133.3 um/ano' UNION ALL
 SELECT 'ACS 13 - Miranda','ACO_BAIXO_CARBONO',364,19.7,'S26; Tabela 9; taxa reportada 19.8 um/ano' UNION ALL
 SELECT 'ACS 1 - Complexo Industrial Norte (Itaqui)','ALUMINIO',390,1.2,'A3; Tabela 8; taxa reportada 1.1 um/ano; possivel ataque localizado' UNION ALL
 SELECT 'ACS 2 - Renascenca','ALUMINIO',477,1.7,'A10; Tabela 8; taxa reportada 1.3 um/ano; possivel ataque localizado' UNION ALL
 SELECT 'ACS 11 - Complexo Industrial Sul','ALUMINIO',371,0.5,'A17; Tabela 9; taxa reportada 0.5 um/ano; possivel ataque localizado' UNION ALL
 SELECT 'ACS 13 - Miranda','ALUMINIO',364,0.1,'A26; Tabela 9; taxa reportada 0.1 um/ano; possivel ataque localizado' UNION ALL
 SELECT 'ACS 1 - Complexo Industrial Norte (Itaqui)','COBRE',390,6.5,'C2; Tabela 8; taxa reportada 6.1 um/ano' UNION ALL
 SELECT 'ACS 2 - Renascenca','COBRE',391,5.6,'C5; Tabela 8; taxa reportada 5.3 um/ano' UNION ALL
 SELECT 'ACS 11 - Complexo Industrial Sul','COBRE',371,6.5,'C17; Tabela 9; taxa reportada 6.2 um/ano' UNION ALL
 SELECT 'ACS 13 - Miranda','COBRE',364,2.9,'C26; Tabela 9; taxa reportada 2.9 um/ano'
) d
JOIN municipios m ON m.nome='São Luís' AND m.uf='MA'
JOIN materiais mat ON mat.codigo=d.codigo
JOIN fontes f ON f.url='https://doi.org/10.1590/S0103-50532007000100017'
WHERE NOT EXISTS (
 SELECT 1 FROM medicoes_corrosao mc
 WHERE mc.municipio_id=m.id AND mc.material_id=mat.id
 AND mc.local_medicao=d.local AND mc.periodo_dias=d.dias
 AND mc.perda_espessura_um=d.perda
);

-- Conferencia da instalacao
SELECT (SELECT COUNT(*) FROM municipios) municipios,
       (SELECT COUNT(*) FROM materiais WHERE ativo=1) materiais_ativos,
       (SELECT COUNT(*) FROM faixas_corrosividade) faixas_iso,
       (SELECT COUNT(*) FROM medicoes_corrosao) medicoes_cadastradas;

-- AMPLIACAO 2026: dados meteorologicos identificados por municipio e auditaveis.
-- Esta tabela inicia vazia: os valores sao baixados da NASA POWER pelo Python
-- na primeira consulta online, nunca inventados pelo SQL.
CREATE TABLE IF NOT EXISTS clima_municipio (
  codigo_ibge VARCHAR(12) PRIMARY KEY,
  latitude DECIMAL(10,6) NOT NULL,
  longitude DECIMAL(10,6) NOT NULL,
  temperatura_c DECIMAL(8,3) NOT NULL,
  umidade_pct DECIMAL(8,3) NOT NULL,
  periodo_referencia VARCHAR(80) NOT NULL,
  fonte_url VARCHAR(1000) NOT NULL,
  atualizado_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (codigo_ibge) REFERENCES municipios(codigo_ibge)
);
-- O programa salva taxa e perda calculada em simulacoes, mas os rotula
-- explicitamente como hipoteticos quando Pd e Sd nao forem medidos.


-- COMPLEMENTO 1.1: Distância geográfica estimada (não salinidade medida).
CREATE TABLE IF NOT EXISTS distancia_costa_municipio (
 codigo_ibge VARCHAR(12) PRIMARY KEY,
 distancia_km DECIMAL(9,3) NOT NULL,
 origem VARCHAR(255) NOT NULL,
 obtido_em TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (codigo_ibge) REFERENCES municipios(codigo_ibge)
);
