with ordered as (    -- упорядочим все события для каждой машины и найдем предыдущее
    select
        slot_machine_id,
        event_type,
        event_date,
        ROW_NUMBER() OVER (PARTITION BY slot_machine_id ORDER BY event_date) as rn, -- порядковый номер для каждого события
        lag(event_type) over (partition by slot_machine_id order by event_date) as prev_event_type -- смотрим предыдущее событие
    from SlotMachinesOrders 
),
expected as (   -- определяем будущее событие, которое должно быть
    select
        slot_machine_id,
        event_type,
        rn,
        prev_event_type,
        case
            when rn = 1 then 'installation' 
            when prev_event_type = 'installation' then 'launch'
            when prev_event_type = 'launch' then 'dismantling'
            when prev_event_type = 'dismantling' then 'loading'
            when prev_event_type = 'loading' then 'on the way'
            when prev_event_type = 'on the way' then 'acceptance'
            when prev_event_type = 'acceptance' then 'installation'
        end as expected_event_type
    from ordered
),
validTr as (    -- смотрим правильные переходы
    select * from expected et 
	where 
        (rn = 1 and event_type = 'installation')
        or (rn > 1 and event_type = expected_event_type)
),
validMachines as (      -- машины с правильными последовательностями
    select vt.slot_machine_id from validTr vt group by vt.slot_machine_id
    having count(*) = ( -- проверяем, что количество правильных переходов соответствует общему количеству переходов
        select count(*)
        from SlotMachinesOrders smo
        where smo.slot_machine_id = vt.slot_machine_id
    )
),
activePeriods as (       
    select
        slot_machine_id,
        event_date as launch_time,
        lead(event_date) over (
            partition by slot_machine_id 
            order by event_date
        ) as next_event_time        -- смотрим дату следующего после launch события
    from SlotMachinesOrders
    where event_type = 'launch'
),
calcActivePeriods as (     -- считаем время работы машин
    select
        slot_machine_id,
        launch_time,    -- если следующего события нету, фикируем дату
        COALESCE(next_event_time, TIMESTAMP '2022-11-03') as end_time
    from activePeriods
    where slot_machine_id in (
        select slot_machine_id from validMachines
    )
),
totalActiveTime as (
    select
        slot_machine_id,
        SUM(EXTRACT(EPOCH FROM (end_time - launch_time)) / 3600) as active_hours  -- считаем количество часов
    from calcActivePeriods 
    group by slot_machine_id
),
totalChips as (   
    select ta.slot_machine_id, ta.active_hours * sm.earning_rate as total_chips 
   	from totalActiveTime ta
    join SlotMachines sm on ta.slot_machine_id = sm.id
), 
maxChips as (
    select
        slot_machine_id,
        total_chips
    from totalChips
    order by total_chips desc
    limit 1
)
select * from maxChips;





with winEvents as (
    select id as win_id, executor as win_executor, 
        ROW_NUMBER() OVER (ORDER BY id) as group_num   -- порядковый номер каждой игры
    from PokerEvent
    where event_type = 'win'
),
betEvents as (
    select pe.id, executor, value as bet_value,
        (select group_num    -- заносим каждый бет в соответствующую игру
        	from winEvents w
            where w.win_id > pe.id
            order by w.win_id
            limit 1) as group_num
    from PokerEvent pe
    join Bets b on pe.id = b.poker_event_id 
    where event_type = 'bet'
),
betSums as (
    select w.group_num,  w.win_executor, 
        sum(be.bet_value) as total_bet -- сумма по всем бетам в группе
    from winEvents w
    left join betEvents be on w.group_num = be.group_num 
    group by w.group_num, w.win_executor 
	order by group_num
),
playerBets as (    -- считаем все беты для каждого игрока
    select pe.executor as player, sum(b.value) as total_bet from PokerEvent pe
    join Bets b on pe.id = b.poker_event_id 
    where pe.event_type = 'bet'
    group by pe.executor 
), 
playerWins as (    -- считаем все выигрыши 
    select win_executor as player, sum(total_bet) as total_won 
    from betSums 
    group by win_executor
),
playerBalances as (
    select p.player, 1000 - COALESCE(total_bet, 0) + COALESCE(total_won, 0) as final_balance 
    from (select distinct executor as player from PokerEvent) p
    left join playerBets pb on p.player = pb.player 
    left join playerWins pw on p.player = pw.player
)
select * from playerBalances order by final_balance desc limit 1;





with cardChanges as (
    select table_n, id, card, substring(card from 2 for 1) as card_value
    from TwentyOneTables
), cardChanges2 as (
	select table_n, id, card, card_value,
		case 
            when card_value in ('J', 'Q', 'K', 'A', '0') then -1
            when card_value in ('3', '4', '6') then 1
            when card_value = '5' then 1.5 
            when card_value = '9' then -0.5   
            when card_value in ('2', '7') then 0.5 
            when card_value = '8' then 0
            else 0
		end as counter_change
	from cardChanges
), sumCounts as (         
    select table_n, id, card, card_value, counter_change,
        sum(counter_change) over (     -- считаем сумму пошагово
            partition by table_n 
            order by id 
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        )
    from cardChanges2
)
select max(sum) from sumCounts;




with tableDecks as (
    select table_n, card from TwentyOneTables group by table_n, card
), tableCardCount as (
    select table_n, count(*) from tableDecks group by table_n
)
select table_n from tableCardCount where count <> 52
