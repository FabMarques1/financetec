USE db_financetec_23524;

INSERT INTO tbl_agencias (codigo_agencia, id_cidade)
VALUES ('P00001', (SELECT id FROM tbl_cidades WHERE nome = 'CAMPINAS' LIMIT 1));
SET @ag = LAST_INSERT_ID();

INSERT INTO tbl_clientes (cpf, nome, email, score_credito, status_conta, id_agencia)
VALUES ('00000000011', 'Teste Ativo', 'ativo@exemplo.com', 800, 'Ativa', @ag);
SET @ativo = LAST_INSERT_ID();

INSERT INTO tbl_clientes (cpf, nome, email, score_credito, status_conta, id_agencia)
VALUES ('00000000012', 'Teste Bloqueado', 'bloq@exemplo.com', 200, 'Bloqueada', @ag);
SET @bloqueado = LAST_INSERT_ID();

INSERT INTO tbl_tipos_operacao (descricao, taxa_base)
SELECT 'PIX', 1 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM tbl_tipos_operacao WHERE descricao = 'PIX');
SET @pix = (SELECT id FROM tbl_tipos_operacao WHERE descricao = 'PIX' LIMIT 1);


INSERT INTO tbl_transacoes (id_cliente, id_tipo, valor, taxa_aplicada, id_status_auditoria) VALUES
(@ativo, @pix, 1000.00, 0, 1),
(@ativo, @pix, 22500.00, 0, 1);

SELECT v.* FROM vw_operacoes_validas v WHERE v.cliente = 'Teste Ativo';

-- Testes de bloqueio
INSERT INTO tbl_transacoes (id_cliente, id_tipo, valor, taxa_aplicada, id_status_auditoria)
VALUES (@ativo, @pix, 22500.01, 0, 1);

INSERT INTO tbl_transacoes (id_cliente, id_tipo, valor, taxa_aplicada, id_status_auditoria)
VALUES (@bloqueado, @pix, 100.00, 0, 1);

UPDATE vw_operacoes_validas SET id_status_auditoria = 2 WHERE cliente = 'Teste Ativo';
