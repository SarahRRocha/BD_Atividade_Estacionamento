use estacionamento_db;

drop procedure if exists consultar_total_financeiro;

DELIMITER //

create procedure consultar_total_financeiro(
    in p_mes int,
    in p_ano int
)
begin
    declare v_recebido_contratos decimal(12,2) default 0;
    declare v_a_receber_contratos decimal(12,2) default 0;
    declare v_recebido_avulsos decimal(12,2) default 0;

    if p_mes is null or p_mes not between 1 and 12 then
        signal sqlstate '45000'
        set message_text = 'Mes invalido. Informe um valor de 1 a 12.';
    end if;

    if p_ano is null or p_ano < 2000 or p_ano > 2100 then
        signal sqlstate '45000'
        set message_text = 'Ano invalido. Informe um ano entre 2000 e 2100.';
    end if;

    select
        coalesce(sum(case when pc.pago = true  then pc.valor end), 0),
        coalesce(sum(case when pc.pago = false then pc.valor end), 0)
    into v_recebido_contratos, v_a_receber_contratos
    from parcela_contrato pc
    where month(pc.data_vencimento) = p_mes
      and year(pc.data_vencimento)  = p_ano;

    select coalesce(sum(la.valor_cobrado), 0)
    into v_recebido_avulsos
    from locacao_avulsa la
    where la.data_saida is not null
      and la.valor_cobrado is not null
      and month(la.data_saida) = p_mes
      and year(la.data_saida)  = p_ano;

    select
        p_mes                                           as mes,
        p_ano                                           as ano,
        v_recebido_contratos                            as recebido_contratos,
        v_recebido_avulsos                              as recebido_avulsos,
        v_recebido_contratos + v_recebido_avulsos       as total_recebido,
        v_a_receber_contratos                           as total_a_receber,
        v_recebido_contratos + v_recebido_avulsos
            + v_a_receber_contratos                     as total_previsto_no_mes;
end //

DELIMITER ;

call consultar_total_financeiro(10, 2026);
call consultar_total_financeiro(11, 2026);
call consultar_total_financeiro(12, 2026);

drop procedure if exists gerar_inadimplentes;

DELIMITER //

create procedure gerar_inadimplentes(
    in p_data_referencia date
)
begin
    declare v_hoje date;
    declare v_inicio_mes_anterior date;
    declare v_fim_mes_anterior date;

    set v_hoje = coalesce(p_data_referencia, curdate());

    set v_inicio_mes_anterior = date_sub(date_format(v_hoje, '%Y-%m-01'), interval 1 month);
    set v_fim_mes_anterior    = last_day(v_inicio_mes_anterior);

    drop temporary table if exists inadimplentes;

    create temporary table inadimplentes (
        id_cliente       int            not null,
        nome             varchar(120)   not null,
        documento        varchar(20)    not null,
        endereco         varchar(150)   not null,
        cep              varchar(10)    not null,
        cidade           varchar(80)    not null,
        uf               char(2)        not null,
        id_contrato      int            not null,
        numero_parcela   int            not null,
        data_vencimento  date           not null,
        valor_em_atraso  decimal(10,2)  not null,
        dias_em_atraso   int            not null
    );

    insert into inadimplentes (
        id_cliente, nome, documento, endereco, cep, cidade, uf,
        id_contrato, numero_parcela, data_vencimento, valor_em_atraso, dias_em_atraso
    )
    select
        cl.id_cliente,
        cl.nome,
        cl.documento,
        cl.endereco,
        cl.cep,
        cl.cidade,
        cl.uf,
        ct.id_contrato,
        pc.numero_parcela,
        pc.data_vencimento,
        pc.valor,
        datediff(v_hoje, pc.data_vencimento)
    from parcela_contrato pc
    inner join contrato ct on ct.id_contrato = pc.id_contrato
    inner join cliente  cl on cl.id_cliente  = ct.id_cliente
    where pc.pago = false
      and pc.data_vencimento between v_inicio_mes_anterior and v_fim_mes_anterior;

    select *
    from inadimplentes
    order by nome, id_contrato, numero_parcela;
end //

DELIMITER ;

call gerar_inadimplentes(null);

select id_cliente, nome, sum(valor_em_atraso) as total_devido
from inadimplentes
group by id_cliente, nome
order by nome;
