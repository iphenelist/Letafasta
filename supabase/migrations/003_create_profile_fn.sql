-- =============================================================
-- Letafasta – auto-create profile on user signup via trigger
-- Runs server-side when auth.users gets a new row, so it works
-- regardless of whether email confirmation is required.
-- =============================================================

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, role, phone)
  values (
    new.id,
    new.raw_user_meta_data->>'full_name',
    (new.raw_user_meta_data->>'role')::user_role,
    nullif(new.raw_user_meta_data->>'phone', '')
  );
  return new;
end;
$$;

-- Fire after every new user is inserted into auth.users
create or replace trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
