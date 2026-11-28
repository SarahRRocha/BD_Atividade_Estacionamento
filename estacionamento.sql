create database estacionamento_db;
use estacionamento_db;

create table cliente (
    id_cliente int auto_increment primary key,
    nome varchar(120) not null,
    tipo_cliente varchar(15) not null,
    documento varchar(20) not null unique,
    endereco varchar(150) not null,
    cep varchar(10) not null,
    cidade varchar(80) not null,
    uf char(2) not null,
    constraint chk_cliente_tipo check (tipo_cliente in ('regular', 'juridico', 'avulso'))
);

create table convenio (
    id_convenio int auto_increment primary key,
    nome_empresa varchar(120) not null,
    percentual_desconto decimal(5,2) not null,
    constraint chk_convenio_desconto check (percentual_desconto > 0 and percentual_desconto <= 100)
);

create table vaga (
    id_vaga int auto_increment primary key,
    numero_vaga varchar(20) not null,
    periodo varchar(10) not null,
    valor decimal(10,2) not null,
    status_vaga varchar(15) not null default 'disponivel',
    constraint chk_vaga_periodo check (periodo in ('diurno', 'pernoite')),
    constraint chk_vaga_valor check (valor > 0),
    constraint chk_vaga_status check (status_vaga in ('disponivel', 'ocupada'))
);


create table contrato (
    id_contrato int auto_increment primary key,
    id_cliente int not null,
    tipo_locacao varchar(15) not null,
    qtd_vagas int not null,
    data_inicio date not null,
    data_fim date not null,
    forma_pagamento varchar(15) not null,
    valor_total decimal(10,2) not null,
    situacao varchar(20) not null default 'ativo',
    constraint fk_contrato_cliente foreign key (id_cliente) references cliente(id_cliente),
    constraint chk_contrato_tipo_locacao check (tipo_locacao in ('regular', 'juridico', 'evento')),
    constraint chk_contrato_qtd_vagas check (qtd_vagas > 0),
    constraint chk_contrato_datas check (data_fim >= data_inicio),
    constraint chk_contrato_forma_pagto check (forma_pagamento in ('a_vista', 'parcelado')),
    constraint chk_contrato_valor check (valor_total > 0),
    constraint chk_contrato_situacao check (situacao in ('ativo', 'encerrado_quitado'))
);

create table parcela_contrato (
    id_parcela int auto_increment primary key,
    id_contrato int not null,
    numero_parcela int not null,
    data_vencimento date not null,
    valor decimal(10,2) not null,
    pago boolean not null default false,
    data_pagamento date null,
    constraint fk_parcela_contrato foreign key (id_contrato) references contrato(id_contrato),
    constraint chk_parcela_numero check (numero_parcela >= 1),
    constraint chk_parcela_valor check (valor > 0)
);

create table locacao_avulsa (
    id_locacao int auto_increment primary key,
    id_cliente int not null,
    id_vaga int not null,
    id_convenio int null,
    comprovante_convenio boolean not null default false,
    data_entrada datetime not null,
    data_saida datetime null,
    valor_cobrado decimal(10,2) null,
    constraint fk_avulsa_cliente foreign key (id_cliente) references cliente(id_cliente),
    constraint fk_avulsa_vaga foreign key (id_vaga) references vaga(id_vaga),
    constraint fk_avulsa_convenio foreign key (id_convenio) references convenio(id_convenio),
    constraint chk_avulsa_valor check (valor_cobrado is null or valor_cobrado >= 0)
);

create table contratos_finalizados (
    id_contrato int primary key,
    id_cliente int not null,
    tipo_locacao varchar(15) not null,
    qtd_vagas int not null,
    data_inicio date not null,
    data_fim date not null,
    forma_pagamento varchar(15) not null,
    valor_total decimal(10,2) not null,
    constraint chk_finalizados_tipo check (tipo_locacao in ('regular', 'juridico', 'evento')),
    constraint chk_finalizados_qtd check (qtd_vagas > 0),
    constraint chk_finalizados_valor check (valor_total > 0)
);

create table historico_precos (
    id_historico int auto_increment primary key,
    id_vaga int not null,
    data_alteracao datetime not null default current_timestamp,
    preco_antigo decimal(10,2) not null,
    preco_novo decimal(10,2) not null,
    usuario varchar(100) not null,
    constraint fk_historico_vaga foreign key (id_vaga) references vaga(id_vaga),
    constraint chk_historico_precos check (preco_antigo > 0 and preco_novo > 0)
);

CREATE TABLE contrato_vaga (
    id_contrato INT NOT NULL,
    id_vaga INT NOT NULL,

    PRIMARY KEY (id_contrato, id_vaga),

    CONSTRAINT fk_contrato_vaga_contrato
        FOREIGN KEY (id_contrato)
        REFERENCES contrato(id_contrato),

    CONSTRAINT fk_contrato_vaga_vaga
        FOREIGN KEY (id_vaga)
        REFERENCES vaga(id_vaga)
);

insert into cliente (nome, tipo_cliente, documento, endereco, cep, cidade, uf)
values
    ('Ana Paula Silva',       'regular',  '12345678901',    'Rua das Flores, 100',         '11310000', 'São Vicente', 'SP'),
    ('Bruno Henrique Costa',  'regular',  '23456789012',    'Av. Marechal Deodoro, 420',   '11310200', 'São Vicente', 'SP'),
    ('Camila Almeida Souza',  'regular',  '34567890123',    'Rua XV de Novembro, 85',      '11310010', 'São Vicente', 'SP'),
    ('Tech Solutions Ltda',   'juridico', '12345678000199', 'Av. Presidente Wilson, 1500', '11320000', 'São Vicente', 'SP'),
    ('Eventos Costa Sul Ltda','juridico', '45678912000155', 'Av. Antonio Emmerich, 3000',  '11370000', 'São Vicente', 'SP'),
    ('Logística Baixada SA',  'juridico', '78912345000188', 'Rua João Ramalho, 910',       '11310100', 'São Vicente', 'SP'),
    ('Carlos Eduardo Lima',   'avulso',   '98765432100',    'Rua Frei Gaspar, 500',        '11310001', 'São Vicente', 'SP'),
    ('Daniela Mendes Rocha',  'avulso',   '87654321099',    'Av. Capitão Luís Antônio, 77','11310150', 'São Vicente', 'SP'),
    ('Eduardo Tavares Nunes', 'avulso',   '76543210988',    'Rua Jacob Emmerich, 230',     '11310070', 'São Vicente', 'SP');


insert into convenio (nome_empresa, percentual_desconto)
values
    ('Restaurante Sabor & Arte', 15.00),
    ('Clínica Saúde Total',      20.00),
    ('Padaria Pão Quente',       10.00),
    ('Academia Corpo & Movimento',25.00);

insert into vaga (numero_vaga, periodo, valor, status_vaga)
values
    ('V-01', 'diurno',   25.00, 'disponivel'),
    ('V-01', 'pernoite', 18.00, 'disponivel'),
    ('V-02', 'diurno',   25.00, 'disponivel'),
    ('V-02', 'pernoite', 18.00, 'disponivel'),
    ('V-03', 'diurno',   30.00, 'ocupada'),
    ('V-03', 'pernoite', 20.00, 'disponivel'),
    ('V-04', 'diurno',   25.00, 'disponivel'),
    ('V-04', 'pernoite', 18.00, 'ocupada'),
    ('V-05', 'diurno',   35.00, 'disponivel'),
    ('V-05', 'pernoite', 22.00, 'disponivel'),
    ('V-06', 'diurno',   35.00, 'ocupada'),
    ('V-06', 'pernoite', 22.00, 'disponivel');

insert into contrato (id_cliente, tipo_locacao, qtd_vagas, data_inicio, data_fim, forma_pagamento, valor_total, situacao)
values
    (1, 'regular',  1, '2026-10-01', '2026-11-30', 'parcelado', 600.00,  'ativo'),
    (2, 'regular',  1, '2026-10-01', '2026-12-31', 'parcelado', 900.00,  'ativo'),
    (3, 'regular',  1, '2026-11-01', '2026-11-30', 'a_vista',   300.00,  'ativo'),
    (4, 'juridico', 2, '2026-11-01', '2026-11-30', 'a_vista',   1200.00, 'ativo'),
    (5, 'evento',   3, '2026-11-20', '2026-11-22', 'a_vista',   900.00,  'ativo'),
    (6, 'juridico', 4, '2026-10-01', '2026-11-30', 'parcelado', 2400.00, 'ativo'),
    (1, 'regular',  1, '2026-08-01', '2026-08-31', 'a_vista',   300.00,  'encerrado_quitado'),
    (2, 'evento',   2, '2026-09-10', '2026-09-12', 'a_vista',   600.00,  'encerrado_quitado');

insert into parcela_contrato (id_contrato, numero_parcela, data_vencimento, valor, pago, data_pagamento)
values
    (1, 1, '2026-10-10', 300.00,  false, null),
    (1, 2, '2026-11-10', 300.00,  false, null),
    (2, 1, '2026-10-10', 300.00,  true,  '2026-10-09'),
    (2, 2, '2026-11-10', 300.00,  false, null),
    (2, 3, '2026-12-10', 300.00,  false, null),
    (3, 1, '2026-11-01', 300.00,  true,  '2026-11-01'),
    (4, 1, '2026-11-01', 1200.00, true,  '2026-11-01'),
    (5, 1, '2026-11-20', 900.00,  true,  '2026-11-20'),
    (6, 1, '2026-10-15', 1200.00, false, null),
    (6, 2, '2026-11-15', 1200.00, false, null),
    (7, 1, '2026-08-01', 300.00,  true,  '2026-08-01'),
    (8, 1, '2026-09-10', 600.00,  true,  '2026-09-10');

insert into locacao_avulsa (id_cliente, id_vaga, id_convenio, comprovante_convenio, data_entrada, data_saida, valor_cobrado)
values
    (7, 5, 1,    true,  '2026-11-28 09:00:00', null,                  null),
    (7, 2, null, false, '2026-11-27 20:00:00', '2026-11-28 06:00:00', 18.00),
    (8, 7, 2,    true,  '2026-11-28 10:30:00', '2026-11-28 15:00:00', 20.00),
    (9, 11, 3,   false, '2026-11-28 13:00:00', null,                  null);
    
    
DELIMITER //

CREATE PROCEDURE vagas_disponiveis_locacao(
    IN p_periodo VARCHAR(15),
    IN p_data_inicio DATE,
    IN p_data_fim DATE
)
BEGIN
    SELECT
        v.id_vaga,
        v.numero_vaga,
        
        CASE
            WHEN v.periodo = 'diurno' THEN 'diurno'
            WHEN v.periodo = 'pernoite' THEN 'noturno'
        END AS periodo_disponivel, v.valor, v.status_vaga,
               p_data_inicio AS inicio_disponibilidade,
               p_data_fim AS fim_disponibilidade
    FROM vaga v
    WHERE v.status_vaga = 'disponivel'
    
      AND (
          p_periodo IS NULL
          OR v.periodo = p_periodo
      )
      AND NOT EXISTS (
          SELECT 1
          FROM locacao_avulsa la
          WHERE la.id_vaga = v.id_vaga
            AND la.data_saida IS NULL
      )
      AND NOT EXISTS (
          SELECT 1
          FROM contrato_vaga cv
          INNER JOIN contrato c
              ON c.id_contrato = cv.id_contrato
          WHERE cv.id_vaga = v.id_vaga
            AND c.situacao = 'ativo'
            AND c.data_inicio <= p_data_fim
            AND c.data_fim >= p_data_inicio
      )
    ORDER BY v.numero_vaga, v.periodo;
END //

DELIMITER ;

call vagas_disponiveis_locacao(
    null,
    '2026-12-01',
    '2026-12-31'
);