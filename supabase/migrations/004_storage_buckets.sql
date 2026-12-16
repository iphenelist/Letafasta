-- Create storage buckets for shop and item photos
insert into storage.buckets (id, name, public)
values ('shop-photos', 'shop-photos', true)
on conflict (id) do nothing;

insert into storage.buckets (id, name, public)
values ('item-photos', 'item-photos', true)
on conflict (id) do nothing;

-- RLS: authenticated users can upload to their own folder
create policy "shop owners upload shop photos"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'shop-photos' and (storage.foldername(name))[1] = 'shops' and (storage.foldername(name))[2] = auth.uid()::text);

create policy "public read shop photos"
  on storage.objects for select
  to public
  using (bucket_id = 'shop-photos');

create policy "shop owners upload item photos"
  on storage.objects for insert
  to authenticated
  with check (bucket_id = 'item-photos');

create policy "public read item photos"
  on storage.objects for select
  to public
  using (bucket_id = 'item-photos');
