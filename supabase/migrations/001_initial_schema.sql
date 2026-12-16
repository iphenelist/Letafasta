-- =============================================================
-- Letafasta – initial schema
-- =============================================================

-- ── Extensions ───────────────────────────────────────────────
create extension if not exists postgis;

-- ── Enums ────────────────────────────────────────────────────
do $$ begin
  create type user_role as enum ('customer', 'shop', 'driver');
exception when duplicate_object then null; end $$;

do $$ begin
  create type order_status as enum (
    'placed', 'accepted', 'driver_assigned', 'picked_up',
    'on_the_way', 'delivered', 'cancelled', 'rejected'
  );
exception when duplicate_object then null; end $$;

do $$ begin
  create type rating_target as enum ('shop', 'driver');
exception when duplicate_object then null; end $$;

-- ── profiles ─────────────────────────────────────────────────
create table profiles (
  id           uuid primary key references auth.users on delete cascade,
  role         user_role not null,
  full_name    text not null,
  phone        text,
  avatar_url   text,
  created_at   timestamptz not null default now()
);

-- ── vehicle_types ────────────────────────────────────────────
create table vehicle_types (
  id            serial primary key,
  name          text not null unique,
  description   text,
  max_load_kg   numeric(8,2) not null default 0,
  base_rate     numeric(10,2) not null default 0,
  per_km_rate   numeric(10,2) not null default 0
);

-- ── shops ────────────────────────────────────────────────────
create table shops (
  id          uuid primary key default gen_random_uuid(),
  owner_id    uuid not null references profiles(id) on delete cascade,
  name        text not null,
  photo_url   text,
  phone       text,
  category    text,
  lat         double precision,
  lng         double precision,
  address     text,
  is_open     boolean not null default false,
  rating_avg  numeric(3,2) not null default 0,
  created_at  timestamptz not null default now()
);

-- ── items ────────────────────────────────────────────────────
create table items (
  id           uuid primary key default gen_random_uuid(),
  shop_id      uuid not null references shops(id) on delete cascade,
  name         text not null,
  description  text,
  price        numeric(12,2) not null,
  photo_url    text,
  category     text,
  stock        integer not null default 0,
  is_available boolean not null default true,
  created_at   timestamptz not null default now()
);

-- ── drivers ──────────────────────────────────────────────────
create table drivers (
  id                  uuid primary key default gen_random_uuid(),
  profile_id          uuid not null unique references profiles(id) on delete cascade,
  vehicle_type_id     integer not null references vehicle_types(id),
  plate               text not null,
  is_online           boolean not null default false,
  lat                 double precision,
  lng                 double precision,
  location_updated_at timestamptz,
  rating_avg          numeric(3,2) not null default 0,
  created_at          timestamptz not null default now()
);

-- ── orders ───────────────────────────────────────────────────
create table orders (
  id               uuid primary key default gen_random_uuid(),
  customer_id      uuid not null references profiles(id),
  shop_id          uuid not null references shops(id),
  driver_id        uuid references drivers(id),
  vehicle_type_id  integer not null references vehicle_types(id),
  status           order_status not null default 'placed',
  subtotal         numeric(12,2) not null,
  delivery_fee     numeric(12,2) not null,
  total            numeric(12,2) not null,
  pickup_lat       double precision not null,
  pickup_lng       double precision not null,
  pickup_address   text not null,
  dropoff_lat      double precision not null,
  dropoff_lng      double precision not null,
  dropoff_address  text not null,
  notes            text,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

-- ── order_items ──────────────────────────────────────────────
create table order_items (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references orders(id) on delete cascade,
  item_id     uuid not null references items(id),
  name        text not null,
  price       numeric(12,2) not null,
  quantity    integer not null,
  subtotal    numeric(12,2) not null
);

-- ── ratings ──────────────────────────────────────────────────
create table ratings (
  id          uuid primary key default gen_random_uuid(),
  order_id    uuid not null references orders(id) on delete cascade,
  rater_id    uuid not null references profiles(id),
  target_type rating_target not null,
  target_id   uuid not null,
  stars       smallint not null check (stars between 1 and 5),
  comment     text,
  created_at  timestamptz not null default now(),
  unique (order_id, rater_id, target_type)
);

-- ── notifications ────────────────────────────────────────────
create table notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references profiles(id) on delete cascade,
  title      text not null,
  body       text not null,
  order_id   uuid references orders(id),
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

-- ── order status transition guard ───────────────────────────
create or replace function validate_order_transition()
returns trigger language plpgsql as $$
declare
  valid_next order_status[];
begin
  valid_next := case new.status
    when 'placed'          then array['accepted','cancelled','rejected']::order_status[]
    when 'accepted'        then array['driver_assigned','rejected','cancelled']::order_status[]
    when 'driver_assigned' then array['picked_up','cancelled']::order_status[]
    when 'picked_up'       then array['on_the_way']::order_status[]
    when 'on_the_way'      then array['delivered']::order_status[]
    else array[]::order_status[]
  end;
  if old.status = new.status then return new; end if;
  if not (new.status = any(valid_next)) then
    raise exception 'Invalid order transition: % → %', old.status, new.status;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

create trigger order_transition_check
  before update of status on orders
  for each row execute function validate_order_transition();

-- ── auto-notify on order status change ──────────────────────
create or replace function notify_on_order_status()
returns trigger language plpgsql security definer as $$
declare
  shop_owner_id uuid;
  driver_profile_id uuid;
  msg_customer text;
  msg_shop     text;
  msg_driver   text;
begin
  if old.status = new.status then return new; end if;

  select owner_id into shop_owner_id from shops where id = new.shop_id;
  if new.driver_id is not null then
    select profile_id into driver_profile_id from drivers where id = new.driver_id;
  end if;

  msg_customer := case new.status
    when 'accepted'        then 'Your order has been accepted by the shop.'
    when 'driver_assigned' then 'A driver has been assigned to your order.'
    when 'picked_up'       then 'Your order has been picked up.'
    when 'on_the_way'      then 'Your order is on the way!'
    when 'delivered'       then 'Your order has been delivered. Enjoy!'
    when 'cancelled'       then 'Your order was cancelled.'
    when 'rejected'        then 'Your order was rejected by the shop.'
    else null
  end;
  if msg_customer is not null then
    insert into notifications(user_id, title, body, order_id)
    values (new.customer_id, 'Order Update', msg_customer, new.id);
  end if;

  msg_shop := case new.status
    when 'placed'          then 'New order received!'
    when 'cancelled'       then 'An order was cancelled by the customer.'
    else null
  end;
  if msg_shop is not null then
    insert into notifications(user_id, title, body, order_id)
    values (shop_owner_id, 'Order Update', msg_shop, new.id);
  end if;

  if driver_profile_id is not null then
    msg_driver := case new.status
      when 'driver_assigned' then 'You have a new delivery job!'
      when 'cancelled'       then 'The order you were assigned has been cancelled.'
      else null
    end;
    if msg_driver is not null then
      insert into notifications(user_id, title, body, order_id)
      values (driver_profile_id, 'Job Update', msg_driver, new.id);
    end if;
  end if;

  return new;
end;
$$;

create trigger order_status_notify
  after update of status on orders
  for each row execute function notify_on_order_status();

-- ── update shop/driver rating averages after a rating ───────
create or replace function refresh_rating_avg()
returns trigger language plpgsql security definer as $$
begin
  if new.target_type = 'shop' then
    update shops set rating_avg = (
      select coalesce(avg(stars), 0) from ratings where target_type = 'shop' and target_id = new.target_id
    ) where id = new.target_id;
  elsif new.target_type = 'driver' then
    update drivers set rating_avg = (
      select coalesce(avg(stars), 0) from ratings where target_type = 'driver' and target_id = new.target_id
    ) where id = new.target_id;
  end if;
  return new;
end;
$$;

create trigger rating_avg_refresh
  after insert or update on ratings
  for each row execute function refresh_rating_avg();

-- ── Realtime ─────────────────────────────────────────────────
alter publication supabase_realtime add table orders;
alter publication supabase_realtime add table drivers;
alter publication supabase_realtime add table notifications;

-- ── Seed vehicle_types ───────────────────────────────────────
insert into vehicle_types (name, description, max_load_kg, base_rate, per_km_rate) values
  ('Boda',   'Motorcycle – small parcels up to 20 kg',      20,    2000,  500),
  ('Toyo',   'Pickup / light van – up to 500 kg',          500,    5000,  800),
  ('Kirikuu','Medium truck – up to 2,000 kg',             2000,   10000, 1200),
  ('Fuso',   'Heavy truck – bulk/large cargo up to 8,000 kg', 8000, 20000, 1800);
