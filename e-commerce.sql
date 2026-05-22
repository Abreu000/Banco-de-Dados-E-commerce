DATABASE lab_ecommerce;
USE lab_ecommerce;

CREATE TABLE produtos (
	id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100),
    preco DECIMAL(10,2),
	estoque INT
);

CREATE TABLE vendas (
id INT AUTO_INCREMENT PRIMARY KEY,
produto_id INT,
quantidade INT,
total DECIMAL(10,2),
data_venda DATETIME DEFAULT CURRENT_TIMESTAMP,
FOREIGN KEY (produto_id) REFERENCES produtos(id)
);

CREATE TABLE auditoria_precos (
id INT AUTO_INCREMENT PRIMARY KEY,
produto_id INT,
preco_antigo DECIMAL(10,2),
preco_novo DECIMAL(10,2),
data_alteracao DATETIME DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO produtos (nome, preco, estoque) VALUES
('Notebook', 35000.00, 10),
('Smartphone', 2000.00, 20),
('Teclado Mecânico', 350.00, 15);

CREATE VIEW vw_produtos_disponiveis AS
SELECT
nome AS 'produto',
preco AS 'valor',
estoque AS 'quantidade_disponivel'
FROM produtos
WHERE estoque > 0;

-- PARA TESTE --
-- SELECT*FROM vw_produtos_disponiveis;

DELIMITER // 

CREATE FUNCTION fn_calcular_desconto(valor DECIMAL(10,2), qtd INT)
RETURNS DECIMAL(10,2)
DETERMINISTIC
BEGIN
DECLARE valor_final DECIMAL(10,2);

IF qtd >= 3 THEN
SET valor_final = (valor * qtd) * 0.90;
ELSE
SET valor_final = valor * qtd;
END IF;

RETURN valor_final;
END //

DELIMITER ;
-- PARA TESTAR
-- SELECT fn_calcular_desconto(350.00,4) AS Total_Com_Desconto; 


DELIMITER // 
CREATE TRIGGER trg_auditoria_preco
AFTER UPDATE ON produtos
FOR EACH ROW
BEGIN

	IF OLD.preco <> NEW.preco THEN
		INSERT INTO auditoria_precos (produto_id, preco_antigo, preco_novo)
		VALUES (OLD.id, OLD.preco, NEW.preco) ;
	END IF;
END //

DELIMITER ;

-- PARA TESTAr
UPDATE produtos SET preco = 3200.00 WHERE id = 1;
SELECT * FROM auditoria_precos;

DELIMITER // 
CREATE PROCEDURE sp_adicionar_estoque (in p_produto_id INT, IN p_quantidade INT)
BEGIN
UPDATE produtos
SET estoque = estoque + p_quantidade
WHERE id = p_produto_id;
SELECT CONCAT('Estoque atualizado com sucesso. Foram adicionados ', p_quantidade, ' intens.') AS Mensagem;
END //

DELIMITER ;

-- Para testar;
CALL sp_adicionar_estoque(2, 5);


-- 1. CRIA A "VIEW MATERIALIZADA " (tabela fisica)

CREATE TABLE mv_resumo_vendas (
	produtos_nome VARCHAR(100),
	total_vendido DECIMAL(10, 2),
	ultima_atualizacao DATETIME
);

-- 2. CRIA A PROCEDURE QUE ATUALIZA A VIEW MATERIALIZADA

DELIMITER //
CREATE PROCEDURE sp_refresh_mv_resumo_vedas()
BEGIN
	-- limpa os dados antigos
    TRUNCATE TABLE mv_resumo_vendas;
    
    -- INSERE OS DADOS PROCESSADOS PESADOS
    
    INSERT INTO mv_resumo_vendas
    SELECT p.nome, SUM(v.total), CURRENT_TIMESTAMP
    FROM produtos p
    JOIN vendas v ON p.id = v.produto_id
    GROUP BY p.nome;
    
END //
DELIMITER ;

-- PARA TESTAR GERALMENTE ESSA PROCEDURE É CHAMADA VIA MYSQL EVENTS A CADA X HORAS:
CALL sp_refresh_mv_resumo_vendas();

-- 1. CRIAR UM USUARIO FICTICIO PARA UM ANALISTA
CREATE USER 'analista_dados'@'localhost' IDENTIFIED BY 'senha_segura_123';

-- 2. LIBERAR ACESSO (GART) APENASS DE LEITURA E APENAS NA VIES
GRANT SELECT ON lab_ecommerce.vw_produtos_disponiveis TO 'analista_dados'@'localhost';

-- 3. ATUALIZAR PRIVILEGIOS
FLUSH PRIVILEGES;

-- 4. SE O ANALISTA MUDAR DE CARGO, VOCE REMOVE O ACESSO ( REVOKE)
REVOKE SELECT ON lab_ecommerce.vw_produtos_disponiveis FROM 'analista_dados'@'localhost';