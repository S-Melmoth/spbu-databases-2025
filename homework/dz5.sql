
select breed, avg(milk_per_second) from Cow where breed in 
(select breed from 
(select breed, count (*) from Cow group by breed) where count>=3)
group by breed;



select name-1 from Dog where name-1 not in (select distinct name from Dog) and name!=1; --сдвигаем на 1 и проверяем



select name, cast(((sex*(breed^3)*count)/age + ((1-sex)*(breed^2)*count)/age)/countOfCats as float) as CatGrade from
(select name, sex, count, age, countOfCats,
case 
	when breed = 'American' then 0.5
	when breed = 'British' then 1
	when breed = 'Munchkin'then 1.5
	when breed = 'Siberian' then 2
	when breed = 'Bengal' then 3
end as breed
from ((select name, age, Cat.breed, sex, count, countOfCats from Cat 
join
(select breed, count(*) as countOfCats from Cat group by breed) t on Cat.breed=t.breed )))
order by CatGrade desc;



select h1.name as name1, h2.name as name2 from Horse as h1 join Horse as h2
on h1.sex <> h2.sex and abs(h1.age - h2.age) <= 2 -- разный пол и разница в возрасте
join Horse_type as ht1 on SUBSTR(h1.code, 1, 3) = ht1.code
join Horse_type as ht2 on SUBSTR(h2.code, 1, 3) = ht2.code
where (ht1.name = ht2.name or (ht1.name = 'Heavyweight' and ht2.name = 'Riding' and h1.color = h2.color) -- одинаковая порода или тяжеловесов можно скрещивать с ездовыми, но только в случае, если они одного окраса
or (ht1.name = 'Riding' and ht2.name = 'Pony' and abs(h1.height - h2.height) <= 20)) -- Ездовых можно скрещивать с пони, но только если разница в их росте не больше 20см
order by name1, name2;


