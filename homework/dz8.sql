drop table if exists EMPLOYEE_MONEY_TRAIL;
drop table if exists PEOPLE;
drop table if exists FIRM;

CREATE TABLE FIRM (
    id serial primary key
);

CREATE TABLE PEOPLE (
    id serial primary key,
    name text,
    isBoss boolean,
    firmID INT REFERENCES FIRM(id),
    balance float,
    rating float
);

CREATE TABLE EMPLOYEE_MONEY_TRAIL (
    id serial primary key,
    personID INT REFERENCES PEOPLE(id),
    money float,
    action text,
    status text,
    errorDescription text,
    ratingAfterOperation float,
    date timestamp,
    created_at timestamp DEFAULT NOW(),
    updated_at timestamp
);



CREATE OR REPLACE FUNCTION trg_people()
RETURNS TRIGGER AS $$
DECLARE
    v_firmID int;
    v_noFirm int;
BEGIN
    if NEW.isBoss = FALSE then    -- Проверяем, есть ли фирмы, если нет то создаем
        select count(*) into v_noFirm FROM FIRM;
        if v_noFirm = 0 then
            INSERT INTO FIRM DEFAULT VALUES RETURNING id INTO v_firmID;
            NEW.firmID := v_firmID;
        else    -- Ищем фирму с самым низким суммарным уровнем надёжности сотрудников
            select firmID into NEW.firmID from (
                select f.id as firmID, coalesce(sum(p.rating),0) as totalRating
                from FIRM f
                left join PEOPLE p on f.id = p.firmID and p.isBoss = FALSE
                group by f.id
                order by totalRating asc, f.id desc
                limit 1
            );
        end if;
        if NEW.rating > 20 then
            NEW.rating := 20;
        end if;
    else
        insert into FIRM DEFAULT VALUES RETURNING id into v_firmID;
        NEW.firmID := v_firmID;
        if NEW.rating < 250 then
            NEW.rating := 250;
        end if;
        if NEW.balance < 10000 THEN
            NEW.balance := 10000;
        end if;
    end if;
    return new;
END;
$$ LANGUAGE plpgsql;


DROP TRIGGER IF EXISTS trg_people ON PEOPLE;


CREATE TRIGGER trg_people
BEFORE INSERT ON PEOPLE
FOR EACH ROW
EXECUTE FUNCTION trg_people();



CREATE OR REPLACE FUNCTION trg2()
RETURNS TRIGGER AS $$
DECLARE
    v_personID int;
    v_money float;
    v_action text;
    v_firmID int;
    v_managerID int;
    v_managerBalance float;
	v_managerRating float;
    v_employeeBalance float;
    v_employeeRating float;
    v_unpaidExpenses float;
    v_ratingAfterOperation float;
    v_newFirmID int;
    v_partialPayment float;
BEGIN
    -- Избавимся от рекурсивных триггеров
    IF pg_trigger_depth() > 1 THEN
        RETURN NULL;
    END IF;

    v_personID := NEW.personID;
    v_money := NEW.money;
    v_action := NEW.action;

    select firmID, balance, rating into v_firmID, v_employeeBalance, v_employeeRating
    from PEOPLE where id = v_personID;

    select id, balance, rating into v_managerID, v_managerBalance, v_managerRating
    from PEOPLE where firmID = v_firmID and isBoss = TRUE;

    if v_action = 'salary payment' then
        if v_managerBalance - v_money < 0 then
            update EMPLOYEE_MONEY_TRAIL 
            set status = 'rejected', 
                errorDescription = 'Manager balance insufficient', 
                updated_at = NOW(),
				ratingAfterOperation = v_managerRating
            where id = NEW.id;
        else
            update PEOPLE set balance = balance + v_money where id = v_personID;
            update PEOPLE set balance = balance - v_money where id = v_managerID;
			
			update EMPLOYEE_MONEY_TRAIL set status = 'success', updated_at = NOW() where id = NEW.id;
			
			-- Увеличиваем рейтинг при каждой проведенной операции
            update PEOPLE set rating = rating + 10 where id = v_personID;
			
            select rating into v_ratingAfterOperation from PEOPLE where id = v_personID;
            update EMPLOYEE_MONEY_TRAIL set ratingAfterOperation = v_ratingAfterOperation where id = NEW.id;
            if v_ratingAfterOperation >= 100 then
                insert into FIRM DEFAULT VALUES RETURNING id into v_newFirmID;
                update PEOPLE set isBoss = TRUE, firmID = v_newFirmID where id = v_personID;
            end if;
        end if;
    elseif v_action = 'property damage deduction' then
        if v_employeeBalance >= v_money then -- баланса хватает
            
            update PEOPLE set balance = balance - v_money where id = v_personID;
            update PEOPLE set balance = balance + v_money where id = v_managerID;
			
			-- Увеличиваем рейтинг при каждой проведенной операции
            update PEOPLE set rating = rating + 10 where id = v_personID;

            update EMPLOYEE_MONEY_TRAIL 
            set status = 'success', 
                updated_at = NOW()
            where id = NEW.id;
        else     -- Баланса не хватает
            v_partialPayment := v_employeeBalance;
            v_unpaidExpenses := v_money - v_employeeBalance;

            update PEOPLE set balance = 0 where id = v_personID;
            update PEOPLE set balance = balance + v_partialPayment where id = v_managerID;

            -- Уменьшаем рейтинг
            update PEOPLE set rating = rating - (v_unpaidExpenses / 10) where id = v_personID;

            -- Увеличиваем рейтинг при каждой проведенной операции
            update PEOPLE set rating = rating + 10 where id = v_personID;
			
            update EMPLOYEE_MONEY_TRAIL 
            set status = 'rejected', 
                money = v_partialPayment,
                errorDescription = 'Insufficient balance, partial payment made', 
                updated_at = NOW()
            where id = NEW.id;

            -- Обновленный рейтинг
            select rating into v_ratingAfterOperation from PEOPLE where id = v_personID;
            update EMPLOYEE_MONEY_TRAIL 
            set ratingAfterOperation = v_ratingAfterOperation 
            where id = NEW.id;

            -- частчиная транзакция
            insert into EMPLOYEE_MONEY_TRAIL (
                personID, money, action, status, errorDescription, ratingAfterOperation, date, created_at, updated_at
            ) values (
                v_personID, v_unpaidExpenses, 'property damage deduction', 'success', 'Unpaid due to insufficient balance', 
                v_ratingAfterOperation, NEW.date, NOW(), NOW()
            );
        end if;
 
        select rating into v_ratingAfterOperation from PEOPLE where id = v_personID;
        if v_ratingAfterOperation >= 100 then
            insert into FIRM DEFAULT VALUES RETURNING id into v_newFirmID;
            update PEOPLE set isBoss = TRUE, firmID = v_newFirmID where id = v_personID;
        end if;
    end if;
    return null;
END;
$$ LANGUAGE plpgsql;



		
DROP TRIGGER IF EXISTS trg2 ON EMPLOYEE_MONEY_TRAIL;

CREATE TRIGGER trg2
AFTER INSERT ON EMPLOYEE_MONEY_TRAIL
FOR EACH ROW
EXECUTE FUNCTION trg2();



CREATE OR REPLACE FUNCTION update_trigger()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;


DROP TRIGGER IF EXISTS update_trigger ON EMPLOYEE_MONEY_TRAIL;

CREATE TRIGGER update_trigger
BEFORE UPDATE ON EMPLOYEE_MONEY_TRAIL
FOR EACH ROW
EXECUTE FUNCTION update_trigger();


-- Добавили боссов
INSERT INTO PEOPLE (name, isBoss, balance, rating)
VALUES ('Alice', TRUE, 5000, 100);

INSERT INTO PEOPLE (name, isBoss, balance, rating)
VALUES ('Bob', TRUE, 15000, 250);

-- Добавился в самую новую фирму, обе фирмы имеют надежность 0
INSERT INTO PEOPLE (name, isBoss, balance, rating)
VALUES ('Charlie', FALSE, 1000, 5);

-- Добавили в самую старую фирму, потому что у второй рейтинг больше нуля
INSERT INTO PEOPLE (name, isBoss, balance, rating)
VALUES ('David', FALSE, 1000, 10);

-- Добавился не туда, куда пытался, потому что у 2 меньше рейтинг
INSERT INTO PEOPLE (name, isBoss, firmID, balance, rating)
VALUES ('Eve', FALSE, 1, 1000, 5);

-- Добавился в одну из фирм с одинаковым суммарным рейтингом, выбралась вторая, потому что более новая
INSERT INTO PEOPLE (name, isBoss, balance, rating)
VALUES ('Frank', FALSE, 1000, 10);

-- Добавился бы с меньшим уровнем надёжности, чем заявлял при добавлении, так как больше 25
INSERT INTO PEOPLE (name, isBoss, balance, rating)
VALUES ('Henry', FALSE, 1000, 25);


-- Успешно обработалась
INSERT INTO EMPLOYEE_MONEY_TRAIL (personID, money, action, date)
VALUES (3, 5000, 'salary payment', NOW());


-- Была бы частично отменена из-за недостаточного баланса (в таком случае в таблице должна быть ещё одна запись - уже об успешной, частичной транзакции)
INSERT INTO EMPLOYEE_MONEY_TRAIL (personID, money, action, date)
VALUES (6, 1500, 'property damage deduction', NOW());


-- Была бы полностью отменена из-за недостаточного баланса руководителя
INSERT INTO EMPLOYEE_MONEY_TRAIL (personID, money, action, date)
VALUES (7, 15000, 'salary payment', NOW());



-- Сделала бы сотрудника руководителем (что должно вызвать изменение его фирмы и должности)
-- Циклом добавим много зарплат
DO $$
DECLARE
    i INTEGER;
BEGIN
    FOR i IN 1..9 LOOP
        INSERT INTO EMPLOYEE_MONEY_TRAIL (personID, money, action, date)
        VALUES (3, 1000, 'salary payment', NOW());
    END LOOP;
END $$;

-- Обновляем вручную
UPDATE EMPLOYEE_MONEY_TRAIL
SET money = 600
WHERE id = 13;



select * from PEOPLE;
select * from FIRM;
select * from EMPLOYEE_MONEY_TRAIL;


