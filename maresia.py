import mysql.connector

try:
  
  conexao = mysql.connector.connect(
      host='localhost', 
      user='root', 
      password='nico',  
      port=3307,  
      database='maresia', 
  )

  if conexao.is_connected():
    print('Conectado ao banco "maresia" com sucesso!')
    cursor = conexao.cursor()

   
    cursor.execute('''
            CREATE TABLE IF NOT EXISTS cidades (
                idcidades INT NOT NULL,
                nome VARCHAR(45) NOT NULL,
                estado VARCHAR(2),
                fator_maresia INT NOT NULL,
                PRIMARY KEY (idcidades)
            )
        ''')
    print('Tabela "cidades" verificada/criada.')

    
    cursor.execute('''
            CREATE TABLE IF NOT EXISTS metais (
                idmetais INT NOT NULL,
                nome VARCHAR(45) NOT NULL,
                corrosao FLOAT NOT NULL, 
                resistencia VARCHAR(500) NOT NULL,
                PRIMARY KEY (idmetais)
            )
        ''')
    print('Tabela "metais" verificada/criada.')

    conexao.commit()

except mysql.connector.Error as erro:
  print(f'Erro ao conectar ou operar no MySQL: {erro}')

finally:
  if 'conexao' in locals() and conexao.is_connected():
    cursor.close()
    conexao.close()
    print('Conexão encerrada com segurança.')
