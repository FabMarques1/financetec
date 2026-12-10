USE db_financetec_23524;

-- Q1
SELECT
    t.id AS transacao,
    UPPER(c.nome) AS cliente,
    DATE_FORMAT(t.data_hora, '%d/%m/%Y %H:%i') AS data_hora,
    o.descricao AS operacao,
    CONCAT('R$ ', FORMAT(ROUND(t.valor, 2), 2, 'pt_BR')) AS valor,
    CONCAT(FORMAT(ROUND(t.taxa_aplicada, 2), 2, 'pt_BR'), '%') AS taxa
FROM tbl_transacoes t
INNER JOIN tbl_clientes c ON c.id = t.id_cliente
INNER JOIN tbl_tipos_operacao o ON o.id = t.id_tipo
ORDER BY t.data_hora;

-- Q2
SELECT
    c.nome AS cliente,
    o.descricao AS operacao,
    t.valor,
    t.data_hora,
    s.nome AS status_auditoria
FROM tbl_transacoes t
INNER JOIN tbl_clientes c ON c.id = t.id_cliente
INNER JOIN tbl_tipos_operacao o ON o.id = t.id_tipo
INNER JOIN tbl_status_auditoria s ON s.id = t.id_status_auditoria
WHERE t.data_hora BETWEEN '2026-01-01 00:00:00' AND '2026-12-31 23:59:59'
  AND s.nome IN ('Normal', 'Suspeita')
ORDER BY t.data_hora;

-- Q3
SELECT 'Cliente' AS tipo, c.id, c.nome AS identificacao
FROM tbl_clientes c
LEFT JOIN tbl_transacoes t ON t.id_cliente = c.id
WHERE t.id IS NULL
UNION ALL
SELECT 'Agência', a.id, a.codigo_agencia
FROM tbl_agencias a
LEFT JOIN (tbl_clientes c INNER JOIN tbl_transacoes t ON t.id_cliente = c.id)
    ON c.id_agencia = a.id
WHERE t.id IS NULL;

-- Q4
SELECT
    ci.nome AS cidade,
    o.descricao AS operacao,
    COUNT(*) AS quantidade,
    SUM(t.valor) AS total,
    ROUND(AVG(t.valor), 2) AS media,
    MAX(t.valor) AS maior_valor
FROM tbl_transacoes t
INNER JOIN tbl_clientes c ON c.id = t.id_cliente
INNER JOIN tbl_agencias a ON a.id = c.id_agencia
INNER JOIN tbl_cidades ci ON ci.id = a.id_cidade
INNER JOIN tbl_tipos_operacao o ON o.id = t.id_tipo
GROUP BY ci.id, ci.nome, o.descricao
HAVING AVG(t.valor) > 2000
ORDER BY media DESC;

-- Q5
WITH volume AS (
    SELECT c.id, c.nome, c.id_agencia, SUM(t.valor) AS total
    FROM tbl_clientes c
    INNER JOIN tbl_transacoes t ON t.id_cliente = c.id
    GROUP BY c.id, c.nome, c.id_agencia
)
SELECT a.codigo_agencia, v.nome AS cliente, v.total
FROM volume v
INNER JOIN tbl_agencias a ON a.id = v.id_agencia
WHERE v.total > (
    SELECT AVG(v2.total) FROM volume v2 WHERE v2.id_agencia = v.id_agencia
)
ORDER BY a.codigo_agencia, v.total DESC;

-- Q6

SELECT
    v.cliente,
    v.tipo AS tipo_operacao,
    v.valor AS valor_original,
    o.taxa_base,
    fn_calcular_custo_operacao(v.valor, o.taxa_base) AS valor_liquido_calculado,
    v.taxa_aplicada AS valor_liquido_gravado,
    v.data_hora,
    v.status_auditoria
FROM vw_operacoes_validas v
INNER JOIN tbl_tipos_operacao o
    ON v.tipo = o.descricao
ORDER BY v.data_hora DESC;
