-- =====================================================
-- Banco de dados: TendiTudo - Controle de Estoque
-- Dialeto: MySQL / MariaDB
-- =====================================================

DROP DATABASE IF EXISTS estoque;
CREATE DATABASE estoque CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE estoque;

-- -----------------------------------------------------
-- 1) Categorias (as mesmas opções do formulário)
-- -----------------------------------------------------
CREATE TABLE categorias (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nome         VARCHAR(60) NOT NULL UNIQUE
);

-- -----------------------------------------------------
-- 2) Produtos (campos do formulário: código, nome,
--    categoria, preço, quantidade, estoque mínimo)
-- -----------------------------------------------------
CREATE TABLE produtos (
    id_produto     INT AUTO_INCREMENT PRIMARY KEY,
    codigo         VARCHAR(30)   NOT NULL UNIQUE,
    nome           VARCHAR(120)  NOT NULL,
    id_categoria   INT           NOT NULL,
    preco          DECIMAL(10,2) NOT NULL CHECK (preco >= 0),
    quantidade     INT           NOT NULL DEFAULT 0 CHECK (quantidade >= 0),
    estoque_minimo INT           NOT NULL DEFAULT 0 CHECK (estoque_minimo >= 0),
    criado_em      TIMESTAMP     DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_categoria) REFERENCES categorias(id_categoria)
);

-- -----------------------------------------------------
-- 3) Movimentações (histórico de entradas e saídas)
-- -----------------------------------------------------
CREATE TABLE movimentacoes (
    id_mov      INT AUTO_INCREMENT PRIMARY KEY,
    id_produto  INT NOT NULL,
    tipo        ENUM('ENTRADA','SAIDA') NOT NULL,
    quantidade  INT NOT NULL CHECK (quantidade > 0),
    observacao  VARCHAR(200),
    responsavel VARCHAR(80),                -- nome do estoquista
    data_mov    TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (id_produto) REFERENCES produtos(id_produto)
);

-- -----------------------------------------------------
-- 4) Trigger: atualiza a quantidade automaticamente
--    a cada entrada/saída registrada
-- -----------------------------------------------------
DELIMITER //
CREATE TRIGGER trg_atualiza_estoque
AFTER INSERT ON movimentacoes
FOR EACH ROW
BEGIN
    IF NEW.tipo = 'ENTRADA' THEN
        UPDATE produtos SET quantidade = quantidade + NEW.quantidade
        WHERE id_produto = NEW.id_produto;
    ELSE
        UPDATE produtos SET quantidade = quantidade - NEW.quantidade
        WHERE id_produto = NEW.id_produto;
    END IF;
END//
DELIMITER ;

-- -----------------------------------------------------
-- 5) View: lista de produtos com o status (igual à tela)
-- -----------------------------------------------------
CREATE VIEW vw_produtos_status AS
SELECT p.codigo, p.nome, c.nome AS categoria, p.preco, p.quantidade,
       p.estoque_minimo,
       CASE
           WHEN p.quantidade = 0                     THEN 'Sem estoque'
           WHEN p.quantidade <= p.estoque_minimo     THEN 'Estoque baixo'
           ELSE 'Normal'
       END AS status
FROM produtos p
JOIN categorias c ON c.id_categoria = p.id_categoria;

-- -----------------------------------------------------
-- 6) Dados de exemplo
-- -----------------------------------------------------
INSERT INTO categorias (nome) VALUES
 ('Materiais de Construção'), ('Ferramentas'), ('Tintas'),
 ('Hidráulica'), ('Elétrica');

INSERT INTO produtos (codigo, nome, id_categoria, preco, quantidade, estoque_minimo) VALUES
 ('CIM001', 'Cimento CP-II 50kg', 1, 38.90, 120, 30),
 ('MAR001', 'Martelo de unha 27mm', 2, 29.50, 8, 10),
 ('TIN001', 'Tinta acrílica branca 18L', 3, 289.00, 0, 5);

-- Exemplo de movimentação (o trigger atualiza o estoque)
INSERT INTO movimentacoes (id_produto, tipo, quantidade, observacao, responsavel)
VALUES (2, 'ENTRADA', 20, 'Reposição fornecedor', 'Estoquista');

-- =====================================================
-- CONSULTAS ÚTEIS (equivalem aos indicadores do site)
-- =====================================================

-- Total de itens em estoque
SELECT SUM(quantidade) AS total_produtos FROM produtos;

-- Quantidade de produtos com estoque baixo
SELECT COUNT(*) AS estoque_baixo
FROM produtos WHERE quantidade <= estoque_minimo;

-- Valor total em estoque
SELECT SUM(preco * quantidade) AS valor_estoque FROM produtos;

-- Pesquisar por nome
SELECT * FROM vw_produtos_status WHERE nome LIKE '%cimento%';

-- Filtrar por categoria
SELECT * FROM vw_produtos_status WHERE categoria = 'Tintas';

-- Histórico de movimentações de um produto
SELECT m.data_mov, m.tipo, m.quantidade, m.responsavel
FROM movimentacoes m
JOIN produtos p ON p.id_produto = m.id_produto
WHERE p.codigo = 'MAR001'
ORDER BY m.data_mov DESC;
