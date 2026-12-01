# Projeto Pizzaria aula 10
---

**Estruturação do Banco (`banco.sql`):** Criação das tabelas relacionais (`clientes`, `pizzas`, `pedidos` e `itens_pedido`) e carga inicial de dados para os testes.
**Functions (`functions.sql`):** Criação da função `moeda()`, responsável por receber um valor numérico e retorná-lo formatado no padrão monetário brasileiro (`R$ XX,XX`).
**Stored Procedures (`procedures.sql`):** 
   * Criação da procedure `atualizaValorPedido()` para recalcular o total de um pedido existente.
   * **Desafio 01:** Criação da procedure `pedidoDeUmItem(cli_id, piz_id, qtd)`, que automatiza em uma única chamada o registro de um novo pedido, a inserção do item e o cálculo do valor total.
**Triggers (`triggers.sql`):**
   * **Desafio 02:** Criação do gatilho `trg_atualiza_valor_pedido` (`AFTER INSERT` em `itens_pedido`), que monitora cada novo item adicionado a um pedido e atualiza automaticamente o valor total na tabela `pedidos`, dispensando chamadas manuais.

---

## (MER / DER)

### Modelo Lógico (MER / DER)
![MER DER Lógico](./Imagens/mer_der_logico.png)

### Modelo Conceitual (MER / DER)
![MER DER Conceitual](./Imagens/mer_der_conceitual.png)

---

## Scripts SQL

### (banco.sql)
```sql
DROP DATABASE IF EXISTS pizzaria;
CREATE DATABASE pizzaria CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE pizzaria;

CREATE TABLE clientes (
    cliente_id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    telefone VARCHAR(20)
);

CREATE TABLE pizzas (
    pizza_id INT AUTO_INCREMENT PRIMARY KEY,
    nome VARCHAR(100) NOT NULL,
    valor DECIMAL(10,2) NOT NULL
);

CREATE TABLE pedidos (
    pedido_id INT AUTO_INCREMENT PRIMARY KEY,
    cliente_id INT NOT NULL,
    data DATE NOT NULL,
    hora TIME NOT NULL,
    valor DECIMAL(10,2),
    FOREIGN KEY (cliente_id) REFERENCES clientes(cliente_id)
);

CREATE TABLE itens_pedido (
    pedido_id INT NOT NULL,
    pizza_id INT NOT NULL,
    quantidade INT NOT NULL,
    valor DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (pedido_id, pizza_id),
    FOREIGN KEY (pedido_id) REFERENCES pedidos(pedido_id),
    FOREIGN KEY (pizza_id) REFERENCES pizzas(pizza_id)
);

INSERT INTO clientes (cliente_id, nome, telefone) VALUES
(91, 'Sara Luzia de Melo', '1199999-0001'),
(98, 'Walter Paulo Costenaro', '1199999-0002'),
(99, 'Thamires de Campos Luz', '1199999-0003'),
(100, 'Everton Jose de Souza', '1199999-0004'),
(101, 'Silvia Roberta de Jesus Garcia', '1199999-0005');

INSERT INTO pizzas (pizza_id, nome, valor) VALUES
(5, 'Atum', 32.29),
(28, 'Napolitana', 33.41),
(29, 'Vienense', 38.50),
(30, 'Toscana', 36.00),
(31, 'Canadense', 41.00),
(32, 'Cubana', 39.90);

ALTER TABLE pedidos AUTO_INCREMENT = 27;
```

### (functions.sql)
```sql
USE pizzaria;

SET GLOBAL log_bin_trust_function_creators = 1;

DROP FUNCTION IF EXISTS moeda;

DELIMITER //
CREATE FUNCTION moeda(v FLOAT) RETURNS TEXT
BEGIN
    DECLARE x VARCHAR(20);
    SET x = FORMAT(v, 2, 'de_DE');
    RETURN CONCAT('R$ ', x);
END //
DELIMITER ;

SELECT pizza_id, nome, moeda(valor) AS 'preço' FROM pizzas;
```

### (procedures.sql)
```sql
USE pizzaria;

DROP PROCEDURE IF EXISTS atualizaValorPedido;
DELIMITER //
CREATE PROCEDURE atualizaValorPedido(id INT)
BEGIN
    UPDATE pedidos
    SET valor = (SELECT SUM(valor * quantidade) FROM itens_pedido WHERE pedido_id = id)
    WHERE pedido_id = id;
END //
DELIMITER ;

DROP PROCEDURE IF EXISTS pedidoDeUmItem;

DELIMITER //
CREATE PROCEDURE pedidoDeUmItem(cli_id INT, piz_id INT, qtd INT)
BEGIN
    DECLARE preco_unitario DECIMAL(10,2);
    DECLARE novo_pedido_id INT;

    SELECT valor INTO preco_unitario FROM pizzas WHERE pizza_id = piz_id;

    INSERT INTO pedidos (cliente_id, data, hora, valor)
    VALUES (cli_id, CURDATE(), NOW(), (preco_unitario * qtd));

    SET novo_pedido_id = LAST_INSERT_ID();

    INSERT INTO itens_pedido (pedido_id, pizza_id, quantidade, valor)
    VALUES (novo_pedido_id, piz_id, qtd, preco_unitario);
END //
DELIMITER ;

CALL pedidoDeUmItem(99, 29, 1);
CALL pedidoDeUmItem(100, 30, 2);
CALL pedidoDeUmItem(101, 31, 1);
CALL pedidoDeUmItem(101, 32, 2);
SELECT 
    p.pedido_id,
    c.nome AS cliente,
    pz.nome AS pizza,
    ip.quantidade,
    moeda(p.valor) AS total_pedido
FROM pedidos p
JOIN clientes c ON p.cliente_id = c.cliente_id
JOIN itens_pedido ip ON p.pedido_id = ip.pedido_id
JOIN pizzas pz ON ip.pizza_id = pz.pizza_id;
```

### (triggers.sql)
```sql
USE pizzaria;

DROP TRIGGER IF EXISTS trg_atualiza_valor_pedido;

DELIMITER //
CREATE TRIGGER trg_atualiza_valor_pedido
AFTER INSERT ON itens_pedido
FOR EACH ROW
BEGIN
    UPDATE pedidos
    SET valor = (
        SELECT SUM(valor * quantidade)
        FROM itens_pedido
        WHERE pedido_id = NEW.pedido_id
    )
    WHERE pedido_id = NEW.pedido_id;
END //
DELIMITER ;

INSERT INTO pedidos (cliente_id, data, hora, valor)
VALUES (101, CURDATE(), NOW(), NULL);

SET @pedido_teste = LAST_INSERT_ID();

SELECT * FROM pedidos WHERE pedido_id = @pedido_teste;

INSERT INTO itens_pedido (pedido_id, pizza_id, quantidade, valor)
VALUES (@pedido_teste, 31, 1, (SELECT valor FROM pizzas WHERE pizza_id = 31));

SELECT pedido_id, cliente_id, moeda(valor) AS valor_apos_item_1 
FROM pedidos WHERE pedido_id = @pedido_teste;

INSERT INTO itens_pedido (pedido_id, pizza_id, quantidade, valor)
VALUES (@pedido_teste, 32, 2, (SELECT valor FROM pizzas WHERE pizza_id = 32));

SELECT pedido_id, cliente_id, moeda(valor) AS valor_final_automatico 
FROM pedidos WHERE pedido_id = @pedido_teste;

SHOW TRIGGERS FROM pizzaria;
```

```sql
INSERT IGNORE INTO clientes (nome, telefone) VALUES
('Claudiane Mendes Trigueiro Silva', '1199999-1001'),
('Diogo Matos da Silva', '1199999-1002'),
('Eder Almeida Batista de Oliveira', '1199999-1003');

INSERT IGNORE INTO pizzas (nome, valor) VALUES
('Aliche', 42.00),
('Firense', 44.50),
('Toscana', 36.00),
('Grega', 39.00),
('Canadense', 41.00),
('Margherita', 35.50);
```

### Inserir pedido 1
```sql
INSERT INTO pedidos (cliente_id, data, hora, valor)
VALUES (
    (SELECT cliente_id FROM clientes WHERE nome = 'Claudiane Mendes Trigueiro Silva' LIMIT 1),
    CURDATE(), NOW(), NULL
);
SET @pedido_claudiane = LAST_INSERT_ID();

INSERT INTO itens_pedido (pedido_id, pizza_id, quantidade, valor) VALUES
(@pedido_claudiane, (SELECT pizza_id FROM pizzas WHERE nome = 'Aliche' LIMIT 1), 2, (SELECT valor FROM pizzas WHERE nome = 'Aliche' LIMIT 1)),
(@pedido_claudiane, (SELECT pizza_id FROM pizzas WHERE nome = 'Firense' LIMIT 1), 1, (SELECT valor FROM pizzas WHERE nome = 'Firense' LIMIT 1));
```

### Inserir pedido 2
```sql
INSERT INTO pedidos (cliente_id, data, hora, valor)
VALUES (
    (SELECT cliente_id FROM clientes WHERE nome = 'Diogo Matos da Silva' LIMIT 1),
    CURDATE(), NOW(), NULL
);
SET @pedido_diogo = LAST_INSERT_ID();

INSERT INTO itens_pedido (pedido_id, pizza_id, quantidade, valor) VALUES
(@pedido_diogo, (SELECT pizza_id FROM pizzas WHERE nome = 'Toscana' LIMIT 1), 2, (SELECT valor FROM pizzas WHERE nome = 'Toscana' LIMIT 1)),
(@pedido_diogo, (SELECT pizza_id FROM pizzas WHERE nome = 'Grega' LIMIT 1), 1, (SELECT valor FROM pizzas WHERE nome = 'Grega' LIMIT 1));
```

### Inserir pedido 3
```sql
INSERT INTO pedidos (cliente_id, data, hora, valor)
VALUES (
    (SELECT cliente_id FROM clientes WHERE nome = 'Eder Almeida Batista de Oliveira' LIMIT 1),
    CURDATE(), NOW(), NULL
);
SET @pedido_eder = LAST_INSERT_ID();

INSERT INTO itens_pedido (pedido_id, pizza_id, quantidade, valor) VALUES
(@pedido_eder, (SELECT pizza_id FROM pizzas WHERE nome = 'Canadense' LIMIT 1), 1, (SELECT valor FROM pizzas WHERE nome = 'Canadense' LIMIT 1)),
(@pedido_eder, (SELECT pizza_id FROM pizzas WHERE nome = 'Margherita' LIMIT 1), 2, (SELECT valor FROM pizzas WHERE nome = 'Margherita' LIMIT 1));
```

### Confere se o triggers.sql calculou corretamente 
```sql
SELECT 
    p.pedido_id,
    c.nome AS cliente,
    GROUP_CONCAT(CONCAT(ip.quantidade, 'x ', pz.nome, ' (', moeda(ip.valor), ')') SEPARATOR ' + ') AS itens_do_pedido,
    moeda(SUM(ip.valor * ip.quantidade)) AS soma_esperada,
    moeda(p.valor) AS valor_calculado_pelo_trigger
FROM pedidos p
JOIN clientes c ON p.cliente_id = c.cliente_id
JOIN itens_pedido ip ON p.pedido_id = ip.pedido_id
JOIN pizzas pz ON ip.pizza_id = pz.pizza_id
WHERE p.pedido_id IN (@pedido_claudiane, @pedido_diogo, @pedido_eder)
GROUP BY p.pedido_id, c.nome, p.valor;
```
