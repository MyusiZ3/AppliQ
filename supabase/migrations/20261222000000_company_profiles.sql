begin;

create or replace function public.company_name_key(value text)
returns text
language sql immutable strict
set search_path = ''
as $$ select lower(btrim(regexp_replace(value, '[[:space:]]+', ' ', 'g'))) $$;

create table public.company_profiles (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  name text not null,
  name_key text generated always as (public.company_name_key(name)) stored,
  about text check (char_length(about) <= 2000),
  unique (user_id, name_key),
  unique (user_id, id)
);

alter table public.company_profiles enable row level security;
revoke all on public.company_profiles from anon, authenticated;
grant select, insert, update on public.company_profiles to authenticated;
create policy company_profiles_owner on public.company_profiles
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

alter table public.job_applications add column company_id uuid;

insert into public.company_profiles (user_id, name)
select distinct on (user_id, public.company_name_key(company_name))
  user_id, company_name
from public.job_applications
order by user_id, public.company_name_key(company_name), created_at, id;

update public.job_applications as job
set company_id = company.id
from public.company_profiles as company
where company.user_id = job.user_id
  and company.name_key = public.company_name_key(job.company_name);

alter table public.job_applications
  alter column company_id set not null,
  add constraint job_applications_company_profile_fkey
    foreign key (user_id, company_id)
    references public.company_profiles (user_id, id)
    deferrable initially deferred;

create index job_applications_company_profile_idx
  on public.job_applications (user_id, company_id);

create function public.link_application_company()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  profile_id uuid;
begin
  insert into public.company_profiles (user_id, name)
  values (new.user_id, new.company_name)
  on conflict (user_id, name_key) do nothing;

  select id into strict profile_id
  from public.company_profiles
  where user_id = new.user_id
    and name_key = public.company_name_key(new.company_name);
  new.company_id := profile_id;
  return new;
end;
$$;

create trigger link_application_company
  before insert or update of user_id, company_id, company_name
  on public.job_applications
  for each row execute function public.link_application_company();

create function public.edit_company_profile(
  old_name text, new_name text, new_about text, update_about boolean
)
returns void
language plpgsql
set search_path = ''
as $$
declare
  owner_id uuid := auth.uid();
  profile_id uuid;
begin
  if owner_id is null or coalesce(public.company_name_key(new_name), '') = '' then
    raise exception 'A company name and signed-in user are required';
  end if;

  select id into strict profile_id
  from public.company_profiles
  where user_id = owner_id and name_key = public.company_name_key(old_name)
  for update;

  update public.company_profiles
  set name = case when old_name is distinct from new_name then new_name else name end,
      about = case when update_about then new_about else about end
  where user_id = owner_id and id = profile_id;

  if old_name is distinct from new_name then
    update public.job_applications
    set company_name = new_name, updated_at = now()
    where user_id = owner_id and company_id = profile_id;
  end if;
end;
$$;

revoke execute on function public.edit_company_profile(text, text, text, boolean)
  from public, anon;
grant execute on function public.edit_company_profile(text, text, text, boolean)
  to authenticated;

commit;
