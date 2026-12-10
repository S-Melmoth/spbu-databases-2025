drop view if exists booking_summmary cascade;
drop table if exists bookings cascade;
drop table if exists rooms cascade;
drop table if exists guests cascade;
drop table if exists hotels cascade;
drop FUNCTION if exists available_rooms;

-- 1) Заполнить таблицу
create table hotels (
  id serial primary key,
  city text not null,
  hotel_name text not null,
  stars integer not null check(stars between 1 and 5)
);

create table guests (
  email text primary key,
  name text not null,
  surname text not null
);

create table rooms (
  id serial primary key,
  room_number integer,
  hotel_id integer not null references hotels(id),
  places integer not null check (places > 0)
);

create table bookings (
  id serial primary key,
  start_of_booking timestamp not null,
  end_of_booking timestamp not null,
  email text not null references guests(email),
  room_id integer not null references rooms(id),
  check (end_of_booking > start_of_booking)
);

CREATE INDEX idx_guests_email ON guests(email);
CREATE INDEX idx_hotels_name ON hotels(hotel_name);


INSERT INTO hotels (city, hotel_name, stars) VALUES
('New York', 'Grand Hotel', 1),
('New York', 'Hotel Grandism', 1),
('New York',  'Hotel Windy', 1),
('New York', 'Hotel Sunny', 1),
('New York', 'Grand', 2),
('Chicago', 'Wind', 2),
('Los Angeles', 'Hotel Sun', 2),
('San Francisco', 'Hotel Harbor', 2),
('New York', 'Grandy', 3),
('Chicago', 'Lazio', 3),
('Los Angeles', 'Hotel Russia', 3),
('San Francisco', 'Hotel Piece', 3),
('Chicago', 'Hotel Prism', 4),
('Chicago', 'Hotel Magic', 4),
('Chicago', 'Hotel Rainy', 4),
('San Francisco', 'Hotel Rocky', 4),
('San Francisco', 'Hotel Golden', 5),
('San Francisco', 'Hotel Desert', 5),
('Los Angeles', 'Hotel Peach', 5),
('Los Angeles', 'Hotel Capital', 5);


-- В каждом отеле будет по 2 1-комнатных и 2-комнатных комнат
insert into rooms (hotel_id, places, room_number)
select id, 1, 1 from hotels;
insert into rooms (hotel_id, places, room_number)
select id, 2, 2 from hotels;

insert into rooms (hotel_id, places, room_number)
select id, 1, 3 from hotels;
insert into rooms (hotel_id, places, room_number)
select id, 2, 4 from hotels;


INSERT INTO guests (email, name, surname) VALUES
('john.doe@gmail.com', 'John', 'Doe'),
('jane.smith@gmail.com', 'Jane', 'Smith'),
('alice.jones@gmail.com', 'Alice', 'Jones'),
('bob.brown@gmail.com', 'Bob', 'Brown'),
('charlie.white@gmail.com', 'Charlie', 'White'),
('diana.green@gmail.com', 'Diana', 'Green'),
('eric.miller@gmail.com', 'Eric', 'Miller'),
('fiona.black@gmail.com', 'Fiona', 'Black'),
('george.gray@gmail.com', 'George', 'Gray'),
('helen.blue@gmail.com', 'Helen', 'Blue'),
('ian.red@gmail.com', 'Ian', 'Red'),
('julia.yellow@gmail.com', 'Julia', 'Yellow'),
('karen.orange@gmail.com', 'Karen', 'Orange'),
('louis.purple@gmail.com', 'Louis', 'Purple'),
('maria.silver@gmail.com', 'Maria', 'Silver'),
('nathan.gold@gmail.com', 'Nathan', 'Gold'),
('olivia.pink@gmail.com', 'Olivia', 'Pink'),
('paul.cyan@gmail.com', 'Paul', 'Cyan'),
('quincy.teal@gmail.com', 'Quincy', 'Teal'),
('rose.brown@gmail.com', 'Rose', 'Brown');

INSERT INTO bookings (start_of_booking, end_of_booking, email, room_id) VALUES 
('2024-12-20 14:00:00', '2024-12-25 12:00:00', 'john.doe@gmail.com', 1),
('2024-12-22 15:00:00', '2024-12-26 12:00:00', 'jane.smith@gmail.com', 2),
('2024-12-23 12:00:00', '2024-12-24 12:00:00', 'alice.jones@gmail.com', 3),
('2024-12-25 16:00:00', '2024-12-30 12:00:00', 'bob.brown@gmail.com', 4),
('2024-12-27 14:00:00', '2025-01-02 12:00:00', 'charlie.white@gmail.com', 5),

('2024-12-20 14:00:00', '2024-12-25 12:00:00', 'diana.green@gmail.com', 6),
('2024-12-22 15:00:00', '2024-12-26 12:00:00', 'eric.miller@gmail.com', 7),
('2024-12-23 12:00:00', '2024-12-24 12:00:00', 'fiona.black@gmail.com', 8),
('2024-12-25 16:00:00', '2024-12-30 12:00:00', 'george.gray@gmail.com', 9),
('2024-12-27 14:00:00', '2025-01-02 12:00:00', 'helen.blue@gmail.com', 31),

('2024-12-26 14:00:00', '2024-12-30 12:00:00', 'ian.red@gmail.com', 1),
('2024-12-27 15:00:00', '2024-12-31 12:00:00', 'julia.yellow@gmail.com', 2),
('2024-12-25 12:00:00', '2024-12-30 12:00:00', 'karen.orange@gmail.com', 3),
('2024-12-30 16:00:00', '2024-12-31 12:00:00', 'louis.purple@gmail.com', 4),
('2024-01-03 02:00:00', '2025-01-10 12:00:00', 'maria.silver@gmail.com', 5),

('2024-12-20 14:00:00', '2024-12-25 12:00:00', 'nathan.gold@gmail.com', 46),
('2024-12-22 15:00:00', '2024-12-26 12:00:00', 'olivia.pink@gmail.com', 67),
('2024-12-23 12:00:00', '2024-12-24 12:00:00', 'paul.cyan@gmail.com', 68),
('2024-12-25 16:00:00', '2024-12-30 12:00:00', 'quincy.teal@gmail.com', 69),
('2024-12-27 14:00:00', '2025-01-02 12:00:00', 'rose.brown@gmail.com', 70);


-- 2) Создать VIEW
create or replace view booking_summary as
select
    name || ' ' || surname as full_name,
    start_of_booking as booking_date,
	end_of_booking as departure_date,
    hotel_name,
    room_number,
    places as beds_in_room,
    city,
    stars
from bookings b
join guests g on b.email = g.email
join rooms r on b.room_id = r.id
join hotels h on r.hotel_id = h.id;


-- 3) Фунция вывода свободных номеров
CREATE OR REPLACE FUNCTION available_rooms(
    h_name text,
    dt_from timestamp,
    dt_to timestamp
) RETURNS TABLE(room_id integer, room_number integer, places integer) AS $$
BEGIN
    return query
    select r.id, r.room_number, r.places
    from rooms r
    join hotels h on r.hotel_id = h.id
    where h.hotel_name = h_name
      and r.id not in (
          select b.room_id from bookings b
          where (start_of_booking < dt_to)
            and (end_of_booking > dt_from)
      )
    order by r.id;
END;
$$ LANGUAGE plpgsql;

--SELECT * FROM available_rooms('Grand Hotel', '2024-12-21 00:00:00', '2024-12-23 00:00:00');