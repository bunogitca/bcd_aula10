use pizzaria;

show triggers;

drop trigger if exists atualizaValorAposInserirItem;

delimiter $
create trigger atualizaValorAposInserirItem
after insert on itens_pedido
for each row
begin
    update pedidos
    set valor = (select sum(valor * quantidade)
                 from itens_pedido
                 where pedido_id = new.pedido_id)
    where pedido_id = new.pedido_id;
end $
delimiter ;

insert into pedidos values (default, 91, curdate(), now(), null);
set @p = last_insert_id();
select * from pedidos where pedido_id = @p;

insert into itens_pedido values
(@p, 5, 1, (select valor from pizzas where pizza_id = 5));
select * from pedidos where pedido_id = @p;

insert into itens_pedido values
(@p, 28, 2, (select valor from pizzas where pizza_id = 28));
select * from pedidos where pedido_id = @p;
