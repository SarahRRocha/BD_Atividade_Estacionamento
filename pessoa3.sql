
USE estacionamento_db;

DROP PROCEDURE IF EXISTS indicar_proxima_vaga_avulsa;

DELIMITER //

CREATE PROCEDURE indicar_proxima_vaga_avulsa(
    IN p_periodo VARCHAR(15)
)
BEGIN
    IF p_periodo IS NOT NULL
       AND p_periodo NOT IN ('diurno', 'pernoite') THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Periodo invalido. Use diurno ou pernoite.';
    END IF;

    SELECT v.id_vaga, v.numero_vaga, v.periodo, v.valor, v.status_vaga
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
            AND CURDATE() BETWEEN c.data_inicio AND c.data_fim
      )
    ORDER BY v.numero_vaga, v.id_vaga
    LIMIT 1;
END //

DELIMITER ;

CALL indicar_proxima_vaga_avulsa('diurno');
CALL indicar_proxima_vaga_avulsa('pernoite');
CALL indicar_proxima_vaga_avulsa(NULL);


DROP TRIGGER IF EXISTS trg_gerar_parcelas_contrato;

DELIMITER //

CREATE TRIGGER trg_gerar_parcelas_contrato
AFTER INSERT ON contrato
FOR EACH ROW
BEGIN
    DECLARE v_qtd INT DEFAULT 1;
    DECLARE v_valor_parcela DECIMAL(10,2);
    DECLARE v_i INT DEFAULT 1;

    IF NEW.forma_pagamento = 'a_vista' THEN

        INSERT INTO parcela_contrato (
            id_contrato,
            numero_parcela,
            data_vencimento,
            valor,
            pago,
            data_pagamento
        )
        VALUES (
            NEW.id_contrato,
            1,
            NEW.data_inicio,
            NEW.valor_total,
            TRUE,
            CURDATE()
        );

    ELSEIF NEW.forma_pagamento = 'parcelado' THEN

        SET v_qtd = TIMESTAMPDIFF(
            MONTH,
            DATE_FORMAT(NEW.data_inicio, '%Y-%m-01'),
            DATE_FORMAT(NEW.data_fim, '%Y-%m-01')
        ) + 1;

        SET v_valor_parcela = ROUND(
            NEW.valor_total / v_qtd,
            2
        );

        WHILE v_i <= v_qtd DO

            INSERT INTO parcela_contrato (
                id_contrato,
                numero_parcela,
                data_vencimento,
                valor,
                pago,
                data_pagamento
            )
            VALUES (
                NEW.id_contrato,
                v_i,
                LAST_DAY(
                    DATE_ADD(
                        NEW.data_inicio,
                        INTERVAL (v_i - 1) MONTH
                    )
                ) - INTERVAL (
                    DAY(LAST_DAY(
                        DATE_ADD(
                            NEW.data_inicio,
                            INTERVAL (v_i - 1) MONTH
                        )
                    )) - DAY(NEW.data_inicio)
                ) DAY,
                IF(
                    v_i = v_qtd,
                    NEW.valor_total -
                    (v_valor_parcela * (v_qtd - 1)),
                    v_valor_parcela
                ),
                FALSE,
                NULL
            );

            SET v_i = v_i + 1;

        END WHILE;

    END IF;
END //

DELIMITER ;


INSERT INTO contrato (
    id_cliente,
    tipo_locacao,
    qtd_vagas,
    data_inicio,
    data_fim,
    forma_pagamento,
    valor_total
)
VALUES (
    1,
    'regular',
    1,
    '2026-12-01',
    '2027-02-28',
    'parcelado',
    1000.00
);


INSERT INTO contrato (
    id_cliente,
    tipo_locacao,
    qtd_vagas,
    data_inicio,
    data_fim,
    forma_pagamento,
    valor_total
)
VALUES (
    3,
    'regular',
    1,
    '2026-12-01',
    '2026-12-31',
    'a_vista',
    300.00
);


SELECT c.id_contrato, c.forma_pagamento, p.numero_parcela, p.data_vencimento, p.valor, p.pago, p.data_pagamento
FROM contrato c
INNER JOIN parcela_contrato p
    ON p.id_contrato = c.id_contrato
ORDER BY c.id_contrato, p.numero_parcela;


SELECT c.id_contrato, c.valor_total, SUM(p.valor) AS total_parcelado
FROM contrato c
INNER JOIN parcela_contrato p
    ON p.id_contrato = c.id_contrato
GROUP BY c.id_contrato, c.valor_total
ORDER BY c.id_contrato;
