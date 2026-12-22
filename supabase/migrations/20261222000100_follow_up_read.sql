alter table public.job_applications
  add column if not exists follow_up_read boolean not null default false;
