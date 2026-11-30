-- A mistyped email no longer locks the app: only a confirmed account holds the one place.
-- New sign-ups are refused once someone has confirmed; unconfirmed leftovers are cleared when the owner confirms.
create or replace function public.only_one_user() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if exists (select 1 from auth.users where email_confirmed_at is not null) then
    raise exception 'Sign-ups are closed for this app';
  end if;
  return new;
end $$;

create or replace function public.only_one_owner() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.email_confirmed_at is not null and old.email_confirmed_at is null then
    if exists (select 1 from auth.users where email_confirmed_at is not null and id <> new.id) then
      raise exception 'Sign-ups are closed for this app';
    end if;
    delete from auth.users where id <> new.id and email_confirmed_at is null;
  end if;
  return new;
end $$;
drop trigger if exists only_one_owner on auth.users;
create trigger only_one_owner before update of email_confirmed_at on auth.users for each row execute function public.only_one_owner();
revoke all on function public.only_one_owner() from public, anon, authenticated;
