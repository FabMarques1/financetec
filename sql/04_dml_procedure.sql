
USE db_financetec_23524;

DELIMITER $$

CREATE PROCEDURE sp_popular_banco(
    IN p_quantidade_clientes INT,
    IN p_transacoes_por_cliente INT
)
BEGIN
    DECLARE v_i INT DEFAULT 1;
    DECLARE v_j INT DEFAULT 1;

    DECLARE v_id_cliente MEDIUMINT UNSIGNED;
    DECLARE v_id_agencia SMALLINT UNSIGNED;
    DECLARE v_id_tipo TINYINT UNSIGNED;
    DECLARE v_id_status TINYINT UNSIGNED;

    DECLARE v_numero_agencia CHAR(6);
    DECLARE v_cpf CHAR(11);
    DECLARE v_valor DECIMAL(10,2);

SELECT 
    MIN(id)
INTO v_id_agencia FROM
    tbl_agencias;

    IF v_id_agencia IS NULL THEN

        INSERT INTO tbl_agencias(codigo_agencia, id_cidade)
        SELECT '000001', MIN(id)
        FROM tbl_cidades;

        SET v_id_agencia = LAST_INSERT_ID();
    END IF;

    IF NOT EXISTS (SELECT 1 FROM tbl_tipos_operacao) THEN
        INSERT INTO tbl_tipos_operacao(descricao, taxa_base)
        VALUES
        ('PIX', 1),
        ('TED', 2),
        ('SAQUE', 3);
    END IF;

    SET v_id_tipo = (
        SELECT MIN(id) FROM tbl_tipos_operacao
    );

    SET v_id_status = 1;
    WHILE v_i <= p_quantidade_clientes DO
        SET v_cpf = LPAD(v_i, 11, '0');

        INSERT INTO tbl_clientes(
            cpf,
            nome,
            email,
            score_credito,
            status_conta,
            id_agencia
        )
        VALUES(v_cpf,CONCAT('CLIENTE ', v_i),CONCAT('cliente', v_i, '@teste.com'),MOD(v_i * 37, 1001),'Ativa',v_id_agencia);

        SET v_id_cliente = LAST_INSERT_ID();

        SET v_j = 1;

        WHILE v_j <= p_transacoes_por_cliente DO
            SET v_valor = 100.00 + MOD(v_i * 13 + v_j * 17, 20000);

            INSERT INTO tbl_transacoes(
                id_cliente,
                id_tipo,
                valor,
                taxa_aplicada,
                id_status_auditoria
            )
            VALUES(
                v_id_cliente,
                v_id_tipo,
                v_valor,
                0,
                v_id_status
            );
            SET v_j = v_j + 1;
        END WHILE;
        SET v_i = v_i + 1;
    END WHILE;
END$$

DELIMITER ;
