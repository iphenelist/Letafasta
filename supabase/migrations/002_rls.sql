-- =============================================================
-- Letafasta – Row Level Security policies
-- =============================================================

-- helper: current user's role
create or replace function my_role()
returns user_role language sql stable security definer as $$
  select role from profiles where id = auth.uid()
$$;

-- helper: current user's driver row id
create or replace function my_driver_id()
returns uuid language sql stable security definer as $$
  select id from drivers where profile_id = auth.uid()
$$;

-- helper: current user's shop id
create or replace function my_shop_id()
returns uuid language sql stable security definer as $$
  select id from shops where owner_id = auth.uid()
$$;

-- ── profiles ─────────────────────────────────────────────────
alter table profiles enable row level security;

create policy "users read own profile"
  on profiles for select using (id = auth.uid());

create policy "users update own profile"
  on profiles for update using (id = auth.uid());

create policy "users insert own profile on signup"
  on profiles for insert with check (id = auth.uid());

-- ── vehicle_types ────────────────────────────────────────────
alter table vehicle_types enable row level security;

create policy "anyone can read vehicle_types"
  on vehicle_types for select using (true);

-- ── shops ────────────────────────────────────────────────────
alter table shops enable row level security;

create policy "anyone can browse shops"
  on shops for select using (true);

create policy "shop owners manage their shop"
  on shops for all using (owner_id = auth.uid());

-- ── items ────────────────────────────────────────────────────
alter table items enable row level security;

create policy "anyone can browse items"
  on items for select using (true);

create policy "shop owners manage their items"
  on items for all using (
    shop_id in (select id from shops where owner_id = auth.uid())
  );

-- ── drivers ──────────────────────────────────────────────────
alter table drivers enable row level security;

create policy "drivers read own row"
  on drivers for select using (profile_id = auth.uid());

create policy "shops read available drivers"
  on drivers for select using (my_role() = 'shop');

create policy "drivers update own row"
  on drivers for update using (profile_id = auth.uid());

create policy "drivers insert own row"
  on drivers for insert with check (profile_id = auth.uid());

-- ── orders ───────────────────────────────────────────────────
alter table orders enable row level security;

-- customers: see only their own orders
create policy "customers read own orders"
  on orders for select using (customer_id = auth.uid());

-- customers: place orders
create policy "customers insert orders"
  on orders for insert with check (
    customer_id = auth.uid() and my_role() = 'customer'
  );

-- customers: cancel only before pickup
create policy "customers cancel before pickup"
  on orders for update using (
    customer_id = auth.uid()
    and status in ('placed', 'accepted', 'driver_assigned')
  ) with check (status = 'cancelled');

-- shops: read + update orders for their shop
create policy "shops read their orders"
  on orders for select using (
    shop_id in (select id from shops where owner_id = auth.uid())
  );

create policy "shops update their orders"
  on orders for update using (
    shop_id in (select id from shops where owner_id = auth.uid())
  );

-- drivers: read open (placed→accepted) jobs matching their vehicle
create policy "drivers read open jobs"
  on orders for select using (
    my_role() = 'driver'
    and status in ('accepted')
    and vehicle_type_id in (
      select vehicle_type_id from drivers where profile_id = auth.uid()
    )
  );

-- drivers: read and update orders assigned to them
create policy "drivers read assigned orders"
  on orders for select using (
    driver_id = my_driver_id()
  );

create policy "drivers update assigned orders"
  on orders for update using (
    driver_id = my_driver_id()
  );

-- ── order_items ──────────────────────────────────────────────
alter table order_items enable row level security;

create policy "order participants read order_items"
  on order_items for select using (
    order_id in (
      select id from orders where
        customer_id = auth.uid()
        or shop_id = my_shop_id()
        or driver_id = my_driver_id()
    )
  );

create policy "customers insert order_items"
  on order_items for insert with check (
    order_id in (select id from orders where customer_id = auth.uid())
  );

-- ── ratings ──────────────────────────────────────────────────
alter table ratings enable row level security;

create policy "customers rate after delivery"
  on ratings for insert with check (
    rater_id = auth.uid()
    and order_id in (
      select id from orders where customer_id = auth.uid() and status = 'delivered'
    )
  );

create policy "anyone reads ratings"
  on ratings for select using (true);

-- ── notifications ────────────────────────────────────────────
alter table notifications enable row level security;

create policy "users read own notifications"
  on notifications for select using (user_id = auth.uid());

create policy "users mark own notifications read"
  on notifications for update using (user_id = auth.uid());
