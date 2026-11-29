use estacionamento_db;

drop trigger if exists trg_gerar_parcelas_contrato;

DELIMITER //

create trigger trg_gerar_parcelas_contrato
after insert on contrato
for each row
begin
    declare v_qtd int default 1;
    declare v_valor_parcela decimal(10,2);
    declare v_i int default 1;

    if new.forma_pagamento = 'a_vista' then

        insert into parcela_contrato
            (id_contrato, numero_parcela, data_vencimento, valor, pago, data_pagamento)
        values
            (new.id_contrato, 1, new.data_inicio, new.valor_total, true, curdate());
    else

        set v_qtd = timestampdiff(month, new.data_inicio, new.data_fim) + 1;
        set v_valor_parcela = round(new.valor_total / v_qtd, 2);

        while v_i <= v_qtd do
            insert into parcela_contrato
                (id_contrato, numero_parcela, data_vencimento, valor, pago, data_pagamento)
            values (
                new.id_contrato,
                v_i,
                date_add(new.data_inicio, interval v_i - 1 month),

                if(v_i = v_qtd, new.valor_total - (v_valor_parcela * (v_qtd - 1)), v_valor_parcela),
                false,
                null
            );
            set v_i = v_i + 1;
        end while;
    end if;
end //

DELIMITER ;

use estacionamento_db;

insert into contrato (id_cliente, tipo_locacao, qtd_vagas, data_inicio, data_fim, forma_pagamento, valor_total)
values (1, 'regular', 1, '2026-12-01', '2027-02-28', 'parcelado', 1000.00);


insert into contrato (id_cliente, tipo_locacao, qtd_vagas, data_inicio, data_fim, forma_pagamento, valor_total)
values (3, 'regular', 1, '2026-12-01', '2026-12-31', 'a_vista', 300.00);


select id_contrato, numero_parcela, data_vencimento, valor, pago, data_pagamento
from parcela_contrato
where id_contrato > 8
order by id_contrato, numero_parcela;