-- RM : 23524
-- Antepenultimo : 5
-- Penultimo : 2
-- Ultimo : 4

CREATE DATABASE IF NOT EXISTS db_financetec_23524;
USE db_financetec_23524;

-- Código com cada etapa e passo a passo de execução montado (como foi estruturado)

-- Permitir inserção de arquivos .csv locais
SET GLOBAL local_infile = 1;

CREATE DATABASE IF NOT EXISTS db_financetec_23524;
USE db_financetec_23524;

CREATE TABLE IF NOT EXISTS tbl_estados(
	id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    nome VARCHAR(30) NOT NULL,
    uf CHAR(2) NOT NULL,
    
    PRIMARY KEY(id)
);

LOAD DATA LOCAL INFILE 'C:/Users/aluno.etec/Downloads/estados.csv'
INTO TABLE tbl_estados
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ";"
LINES TERMINATED BY "\r\n"
IGNORE 1 LINES
(id, uf, @nome, @dummy, @dummy, @dummy);

SELECT * FROM tbl_estados;
-- Retornou êxito para os 27 estados;

CREATE TABLE IF NOT EXISTS tbl_cidades(
	id SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    nome VARCHAR(32) NOT NULL,
    uf CHAR(2) NOT NULL,
    
    PRIMARY KEY (id)
);

LOAD DATA LOCAL INFILE 'C:/Users/aluno.etec/Downloads/municipios (1).csv'
INTO TABLE tbl_cidades
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ";"
LINES TERMINATED BY "\r\n"
IGNORE 1 LINES
(@dummy, @dummy, @nome, @dummy, uf)
SET nome = UPPER(TRIM(@nome));

SELECT * FROM tbl_cidades;
-- Retornou êxito para os 5570 municípios oficiais

UPDATE tbl_cidades c INNER JOIN tbl_estados e ON c.uf = e.uf
SET c.uf = e.id;

ALTER TABLE tbl_cidades
MODIFY COLUMN uf TINYINT UNSIGNED NOT NULL;

ALTER TABLE tbl_cidades
RENAME COLUMN uf TO id_uf,
ADD CONSTRAINT fk_unidade_federacao
FOREIGN KEY (id_uf) REFERENCES tbl_estados (id);

-- Agências

CREATE TABLE IF NOT EXISTS tbl_agencias(
	id SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    codigo_agencia CHAR(6) NOT NULL UNIQUE,
    id_cidade SMALLINT UNSIGNED NOT NULL,
    
    PRIMARY KEY (id),
    FOREIGN KEY (id_cidade) REFERENCES tbl_cidades (id)
);

CREATE TABLE IF NOT EXISTS tbl_clientes(
	id MEDIUMINT UNSIGNED NOT NULL AUTO_INCREMENT,
    cpf CHAR(11) NOT NULL UNIQUE,
    nome VARCHAR(50) NOT NULL,
    email VARCHAR(45) NOT NULL,
    score_credito SMALLINT UNSIGNED NOT NULL CHECK (score_credito >= 0 AND score_credito <= 1000),
    status_conta ENUM('Ativa', 'Bloqueada') NOT NULL DEFAULT 'Ativa',
    id_agencia SMALLINT UNSIGNED NOT NULL,
    
    PRIMARY KEY (id),
    FOREIGN KEY (id_agencia) REFERENCES tbl_agencias (id)
);

CREATE TABLE IF NOT EXISTS tbl_tipos_operacao (
	id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    descricao VARCHAR(10) NOT NULL,
    taxa_base TINYINT UNSIGNED NOT NULL,
    
    PRIMARY KEY (id)
);

INSERT INTO tbl_tipos_operacao (descricao, taxa_base) VALUES
("PIX", 0),
("TED", 3),
("Empréstimo", 5),
("Cartão", 2);

CREATE TABLE IF NOT EXISTS tbl_status_auditoria(
	id TINYINT UNSIGNED NOT NULL AUTO_INCREMENT,
    nome VARCHAR(9) NOT NULL,
    
    PRIMARY KEY(id)
);

INSERT INTO tbl_status_auditoria(nome) VALUES
("Normal"),
("Suspeita"),
("Bloqueada");

CREATE TABLE IF NOT EXISTS tbl_transacoes(
	id MEDIUMINT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_cliente MEDIUMINT UNSIGNED NOT NULL,
    id_tipo TINYINT UNSIGNED NOT NULL,
    valor DECIMAL(10, 2) NOT NULL CHECK (valor > 0),
    taxa_aplicada DECIMAL(10, 2) NOT NULL,
    data_hora TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    id_status_auditoria TINYINT UNSIGNED NOT NULL,
    
    PRIMARY KEY(id),
    FOREIGN KEY (id_cliente) REFERENCES tbl_clientes (id),
    FOREIGN KEY (id_tipo) REFERENCES tbl_tipos_operacao (id),
    FOREIGN KEY (id_status_auditoria) REFERENCES tbl_status_auditoria (id)
);

CREATE TABLE IF NOT EXISTS tbl_log_fraudes(
	id_log SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,
    id_cliente MEDIUMINT UNSIGNED NOT NULL,
    valor_tentado DECIMAL(10, 2) NOT NULL CHECK (valor_tentado > 0),
    motivo TEXT NOT NULL,
    data_tentativa DATE NOT NULL,
    usuario_mysql VARCHAR(30) NOT NULL,
    
    PRIMARY KEY (id_log),
    FOREIGN KEY (id_cliente) REFERENCES tbl_clientes (id)
);

DELIMITER $$

CREATE FUNCTION fn_calcular_custo_operacao(p_valor DECIMAL(10, 2), p_taxa_base TINYINT)
RETURNS DECIMAL(10, 2)
DETERMINISTIC
BEGIN
	DECLARE custo_operacao DECIMAL(10, 2);
	DECLARE taxa SMALLINT UNSIGNED;
    
    SET taxa = p_taxa_base + 2;
    SET custo_operacao = p_valor - (p_valor * (taxa / 100));
    
    RETURN custo_operacao;
END;

CREATE TRIGGER trg_before_insert_transacoes
BEFORE INSERT ON tbl_transacoes
FOR EACH ROW
BEGIN
	DECLARE v_status_conta VARCHAR(9);
    DECLARE v_taxa_base TINYINT UNSIGNED;

	IF NEW.valor > 22500 THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Erro: Limite de risco ultrapassado.';
	END IF;
    
    SELECT status_conta INTO v_status_conta
    FROM tbl_clientes
    WHERE id = NEW.id_cliente;

    IF v_status_conta IS NULL OR v_status_conta = "Bloqueada" THEN
		SIGNAL SQLSTATE '45000'
			SET MESSAGE_TEXT = 'Erro: A conta está bloqueada para transação.';
	END IF;
    
    SELECT taxa_base INTO v_taxa_base
    FROM tbl_tipos_operacao
    WHERE id = NEW.id_tipo;
    
    SET NEW.taxa_aplicada = fn_calcular_custo_operacao(NEW.valor, v_taxa_base);
END;

CREATE VIEW vw_operacoes_validas AS 
SELECT
	c.nome AS cliente,
	t.valor AS valor,
    o.descricao AS tipo,
	t.taxa_aplicada AS taxa_aplicada,
    data_hora,
    s.nome AS status_auditoria,
    t.id_status_auditoria
FROM tbl_transacoes t
INNER JOIN tbl_clientes c
	ON t.id_cliente = c.id
INNER JOIN tbl_tipos_operacao o
	ON t.id_tipo = o.id
INNER JOIN tbl_status_auditoria s
	ON t.id_status_auditoria = s.id
WHERE c.status_conta = "Ativa"
	AND t.id_status_auditoria = 1
WITH CHECK OPTION $$

DELIMITER ;
