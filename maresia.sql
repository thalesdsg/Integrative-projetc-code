create table cidades (
	idcidades int not null,
	nome varchar(45) not null,
    estado varchar(2),
	fator_maresia int not null,
    primary key (idcidades)
    
);

create table metais (
	idmetais int not null,
    nome varchar(45) not null,
	corrosao varchar (45) not null,
    resistencia varchar(500) not null,
    primary key (idmetais)
    
);