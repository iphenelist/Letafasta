-- Soft-delete support: anonymise PII on request but keep rows for audit

alter table profiles
  add column if not exists is_deleted  boolean      not null default false,
  add column if not exists deleted_at  timestamptz;

-- RPC callable by the authenticated user to delete their own account.
-- Anonymises all PII so the row (and linked orders/ratings) remain for audit,
-- then signs the user out server-side by invalidating their sessions.
create or replace function delete_my_account()
returns void
language plpgsql
security definer   -- runs as postgres, needed to touch auth schema
set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
begin
  -- Anonymise profile PII
  update profiles set
    full_name  = 'Deleted User',
    phone      = null,
    is_deleted = true,
    deleted_at = now()
  where id = v_uid;

  -- Remove all Supabase auth sessions for this user (forces logout everywhere)
  delete from auth.sessions where user_id = v_uid;
end;
$$;

-- Only the owning user may call this function
revoke all on function delete_my_account() from public;
grant execute on function delete_my_account() to authenticated;
