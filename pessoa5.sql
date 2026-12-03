USE estacionamento_db;

DROP PROCEDURE IF EXISTS consultar_total_financeiro;

DELIMITER //

CREATE PROCEDURE consultar_total_financeiro(
    IN p_mes INT,
    IN p_ano INT
)
BEGIN
    DECLARE v_inicio DATE;
    DECLARE v_fim DATE;

    DECLARE v_recebido_contratos DECIMAL(12,2) DEFAULT 0;
    DECLARE v_a_receber_contratos DECIMAL(12,2) DEFAULT 0;
    DECLARE v_recebido_avulsos DECIMAL(12,2) DEFAULT 0;

    IF p_mes IS NULL OR p_mes NOT BETWEEN 1 AND 12 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Mes invalido. Informe um valor de 1 a 12.';
    END IF;

    IF p_ano IS NULL OR p_ano < 2000 OR p_ano > 2100 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Ano invalido.';
    END IF;

    SET v_inicio = STR_TO_DATE(
        CONCAT(p_ano, '-', LPAD(p_mes, 2, '0'), '-01'),
        '%Y-%m-%d'
    );

    SET v_fim = DATE_ADD(v_inicio, INTERVAL 1 MONTH);


    SELECT COALESCE(SUM(valor), 0)
    INTO v_recebido_contratos
    FROM parcela_contrato
    WHERE pago = TRUE
      AND data_pagamento >= v_inicio
      AND data_pagamento < v_fim;


    SELECT COALESCE(SUM(valor), 0)
    INTO v_a_receber_contratos
    FROM parcela_contrato
    WHERE pago = FALSE
      AND data_vencimento >= v_inicio
      AND data_vencimento < v_fim;


    SELECT COALESCE(SUM(valor_cobrado), 0)
    INTO v_recebido_avulsos
    FROM locacao_avulsa
    WHERE data_saida IS NOT NULL
      AND valor_cobrado IS NOT NULL
      AND data_saida >= v_inicio
      AND data_saida < v_fim;

    SELECT
        p_mes AS mes,
        p_ano AS ano,
        v_recebido_contratos AS recebido_contratos,
        v_recebido_avulsos AS recebido_avulsos,
        v_recebido_contratos + v_recebido_avulsos AS total_recebido,
        v_a_receber_contratos AS total_a_receber;

END //

DELIMITER ;



DROP PROCEDURE IF EXISTS gerar_inadimplentes;

DELIMITER //

CREATE PROCEDURE gerar_inadimplentes(
    IN p_data_referencia DATE
)
BEGIN

    DECLARE v_hoje DATE;
    DECLARE v_inicio_mes_anterior DATE;
    DECLARE v_fim_mes_anterior DATE;

    SET v_hoje = COALESCE(p_data_referencia, CURDATE());

    SET v_inicio_mes_anterior =
        DATE_SUB(
            DATE_FORMAT(v_hoje, '%Y-%m-01'),
            INTERVAL 1 MONTH
        );

    SET v_fim_mes_anterior =
        LAST_DAY(v_inicio_mes_anterior);

    DROP TEMPORARY TABLE IF EXISTS inadimplentes;

    CREATE TEMPORARY TABLE inadimplentes (

        id_cliente INT NOT NULL,
        nome VARCHAR(120) NOT NULL,
        documento VARCHAR(20) NOT NULL,
        endereco VARCHAR(150) NOT NULL,
        cep VARCHAR(10) NOT NULL,
        cidade VARCHAR(80) NOT NULL,
        uf CHAR(2) NOT NULL,
        id_contrato INT NOT NULL,
        numero_parcela INT NOT NULL,
        data_vencimento DATE NOT NULL,
        valor_em_atraso DECIMAL(10,2) NOT NULL,
        dias_em_atraso INT NOT NULL

    );

    INSERT INTO inadimplentes (

        id_cliente,
        nome,
        documento,
        endereco,
        cep,
        cidade,
        uf,
        id_contrato,
        numero_parcela,
        data_vencimento,
        valor_em_atraso,
        dias_em_atraso

    )

    SELECT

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
        DATEDIFF(v_hoje, pc.data_vencimento)

    FROM parcela_contrato pc

    INNER JOIN contrato ct
        ON ct.id_contrato = pc.id_contrato

    INNER JOIN cliente cl
        ON cl.id_cliente = ct.id_cliente

    WHERE pc.pago = FALSE

      AND pc.data_vencimento >= v_inicio_mes_anterior
      AND pc.data_vencimento < DATE_ADD(
          v_fim_mes_anterior,
          INTERVAL 1 DAY
      );

    SELECT *
    FROM inadimplentes
    ORDER BY nome, id_contrato, numero_parcela;

END //

DELIMITER ;