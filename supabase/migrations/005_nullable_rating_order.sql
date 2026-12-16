-- Allow ratings without an order (e.g. from item detail page)
alter table ratings alter column order_id drop not null;

-- Relax unique constraint so a customer can rate the same shop
-- once per order (when order_id is set) or once per shop (when no order)
alter table ratings drop constraint ratings_order_id_rater_id_target_type_key;

alter table ratings
  add constraint ratings_order_rater_target_key
    unique nulls not distinct (order_id, rater_id, target_type, target_id);
