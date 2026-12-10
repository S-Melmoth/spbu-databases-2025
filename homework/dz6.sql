
with recursive Product as (           -- рекурсивно считаем умножение по модулю 1000
	select id, num, num % 1000 as product from nums where id = 1
	union all
	select n.id, n.num, (p.product * n.num) % 1000 from nums n
	join Product p on n.id = p.id + 1
)
select TO_CHAR(product, 'FM000') --  Форматируем с нулями в начале
as last_3_digits
from Product
order by id desc limit 1;




with recursive mt as (    -- здесь подсчитываем данные за месяц
    select 
        month,
        sum(amount) as total_amount,
		sum(case when amount > 0 then amount else 0 end) as arrivals,
		sum(case when amount < 0 then amount else 0 end) as departures
    from factory group by month
), tabl as(              -- здесь рекурсивно добавляем их в таблицу
	select
        month, 
		cast(0 as bigint) as beg_inv, 
        mt.total_amount as end_inv,
		mt.arrivals as arrivals,
		mt.departures as departures
    from mt where mt.month = 1
	union all
	select
		mt.month, 
		end_inv as beg_inv, 
        mt.total_amount + end_inv as end_inv,
		mt.arrivals as arrivals,
		mt.departures as departures
	from mt
	join tabl on mt.month = tabl.month + 1
)
select * from tabl;




with TimedDrunk as (     -- переводим напитки в цифры и смотрим их в нужное время
	select
   		c.name,
   		sum(case when d.name = 'Wine' then 1 else 2 end) as drunk,
   		b.date
  	from customer as c
  	join bar as b on c.id = b.customer
  	join drinks as d on b.drinks = d.id
  	where b.date between '1921-05-08 21:00:00' and '1921-05-09 06:00:00'
  	group by c.name, b.date order by date
), sumDrunk as(
	select name, 
	drunk, 
	date, 
	sum(drunk) over(partition by name order by date),  -- здесь добавляем два столбца, один считает сумму по всем предыдущим напиткам, другой считает часы, начиная с 21:00 
	floor((EXTRACT(EPOCH FROM date) - EXTRACT(EPOCH FROM '1921-05-08 21:00:00'::timestamp)) / 3600) as hours_difference 
	from TimedDrunk 
), finres as(
	select name, drunk, date,  -- вычитаем одно из другого
	case
		when sum - hours_difference < 0 then 0
		else sum - hours_difference 
	end as diff
from sumDrunk
)
select name, max(diff) as alco from finres group by name order by alco desc;





with recursive Ancestors as (        -- ищем всех предков Вито Феллини id=39306
  	select id, parent, name, 1 as level
  	from Italians
  	where id = 39306
 	union all
  	select i.id, i.parent, i.name, a.level + 1
  	from Italians i
  	join Ancestors a on i.id = a.parent
), TwoSonAncestor as (               -- ищем предка с двуми сыновьями
 	select a.id, a.name
 	from Ancestors a
 	join Italians c on a.id = c.parent
 	where c.gender = 'm'
 	group by a.id, a.name
 	having count(distinct c.id) = 2
), Descendants AS (                      -- ищем всех мужских наследников этого предка
 	select Italians.id, Italians.parent, Italians.name, 1 as level
 	from Italians
 	where id in (select id from TwoSonAncestor)
 	union all
 	select i.id, i.parent, i.name, d.level + 1
 	from Italians i
 	join Descendants d on i.parent = d.id where i.gender = 'm'
), SameGeneration AS (                    -- ищем человека с такой же глубиной дерева
 	select tsd.name, tsd.level
 	from Descendants tsd
 	where tsd.level = (
  		select tsd.level
  		from Descendants tsd
  		where tsd.name = 'Vito Fellini'
 )
)
select sg.name                -- выводим этого человека, если он есть
from SameGeneration sg
where sg.name <> 'Vito Fellini'
union all
select 'Таких людей нет'
where not exists (
  	select 1
  	from SameGeneration sg
  	where sg.name <> 'Vito Fellini'
);