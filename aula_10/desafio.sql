use pizzaria;

drop procedure if exists pedidodeumitem;

delimiter $$

create procedure pedidodeumitem(in cli_id int, in piz_id int, in qtd int)
begin
    declare novo_pedido_id int;
    declare preco_pizza decimal(10,2);
    
    select valor into preco_pizza from pizzas where pizza_id = piz_id;
    
    insert into pedidos (pedido_id, cliente_id, data, hora, valor) 
    values (default, cli_id, curdate(), now(), null);
    
    set novo_pedido_id = last_insert_id();
    
    insert into itens_pedido (pedido_id, pizza_id, quantidade, valor) 
    values (novo_pedido_id, piz_id, qtd, preco_pizza);
    
    call atulizavalorpedido(novo_pedido_id);
    
    select * from pedidos where pedido_id = novo_pedido_id;
end $$

delimiter ;

select cliente_id from clientes where nome like '%thamires%';
select pizza_id from pizzas where nome like '%vienense%';
call pedidodeumitem(10, 5, 1);

select cliente_id from clientes where nome like '%everton%';
select pizza_id from pizzas where nome like '%toscana%';
call pedidodeumitem(11, 8, 2);

select cliente_id from clientes where nome like '%silvia%';
select pizza_id from pizzas where nome like '%canadense%';
select pizza_id from pizzas where nome like '%cubana%';
call pedidodeumitem(12, 14, 1);
call pedidodeumitem(12, 15, 2);
