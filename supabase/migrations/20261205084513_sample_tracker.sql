begin;

alter table public.devices
  add column is_sample boolean not null default false;

create unique index one_active_sample_device
  on public.devices (family_id)
  where is_sample and revoked_at is null;

create function safetrack_private.add_sample_device(target uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare sample_id uuid;
begin
  if not safetrack_private.member(target, true) then
    raise exception 'Family owner required' using errcode = '42501';
  end if;

  insert into public.devices (family_id, label, is_sample)
    values (target, 'Sample tracker', true)
    on conflict (family_id) where is_sample and revoked_at is null
    do nothing returning id into sample_id;

  if sample_id is not null then
    insert into public.device_status (
      device_id, battery_percent, connectivity, observed_at
    ) values (sample_id, 82, 'online', now());
  end if;
end;
$$;
revoke all on function safetrack_private.add_sample_device(uuid)
  from public, anon, authenticated;
grant execute on function safetrack_private.add_sample_device(uuid)
  to authenticated;

create function public.st_add_sample_device(target uuid) returns void
language sql security invoker set search_path = '' as $$
  select safetrack_private.add_sample_device(target)
$$;
revoke all on function public.st_add_sample_device(uuid)
  from public, anon, authenticated;
grant execute on function public.st_add_sample_device(uuid) to authenticated;

commit;
