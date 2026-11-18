-- Private token registration foundation. No delivery worker or provider configuration.
create table yakri_private.staff_push_devices (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 session_id uuid not null references auth.sessions(id) on delete cascade,
 pharmacy_id uuid not null references public.pharmacies(id) on delete cascade,
 installation_id uuid not null unique,
 provider text not null check(provider='fcm'),
 token_cipher bytea not null,
 token_mac bytea not null unique,
 enabled_at timestamptz not null default now(),
 updated_at timestamptz not null default now()
);
alter table yakri_private.staff_push_devices enable row level security;
revoke all on yakri_private.staff_push_devices from public, anon, authenticated;

create function public.register_staff_push_device(
 selected_pharmacy_id uuid, installation_id uuid, provider text, push_token text, consent boolean, expected_owner_id uuid
) returns uuid language plpgsql security definer set search_path='' as $$
declare caller uuid:=auth.uid(); session_value uuid; vault_key text; key_count bigint; mac bytea; result uuid;
begin
 if caller is null or expected_owner_id is distinct from caller or selected_pharmacy_id is null or installation_id is null or consent is distinct from true then
   raise exception 'notification_consent_required' using errcode='42501'; end if;
 if provider is distinct from 'fcm' or push_token is null or length(push_token) not between 10 and 4096
    or push_token ~ '[[:space:][:cntrl:]]' then
   raise exception 'invalid_notification_token' using errcode='22023'; end if;
 if not yakri_private.inventory_allowed(selected_pharmacy_id) then
   raise exception 'notification_scope_required' using errcode='42501'; end if;
 perform public.require_demo_operator();
 begin session_value := (auth.jwt()->>'session_id')::uuid;
 exception when invalid_text_representation then raise exception 'active_session_required' using errcode='42501'; end;
 select count(*),min(decrypted_secret) into key_count,vault_key from vault.decrypted_secrets where name='yakri_staff_push_token_key';
 if key_count<>1 or vault_key is null or length(vault_key)<32 then
   raise exception 'notification_provider_not_configured' using errcode='55000'; end if;
 -- Stable lock order: owner first, then pharmacy, before counting either limit.
 perform pg_advisory_xact_lock(hashtextextended('staff-push-owner:'||caller::text,0));
 if (select count(*) from yakri_private.staff_push_devices d where d.owner_id=caller and d.installation_id<>register_staff_push_device.installation_id)>=10 then
   raise exception 'notification_device_limit' using errcode='54000'; end if;
 -- Serialize pharmacy cap so simultaneous registrations cannot exceed the worker's bound.
 perform pg_advisory_xact_lock(hashtextextended('staff-push-pharmacy:'||selected_pharmacy_id::text,0));
 if (select count(*) from yakri_private.staff_push_devices d join auth.sessions sess on sess.id=d.session_id
     where d.pharmacy_id=selected_pharmacy_id and d.installation_id<>register_staff_push_device.installation_id
       and (sess.not_after is null or sess.not_after>now())) >=100 then
   raise exception 'notification_pharmacy_device_limit' using errcode='54000'; end if;
 mac:=extensions.hmac(convert_to(push_token,'UTF8'),convert_to(vault_key,'UTF8'),'sha256');
 delete from yakri_private.staff_push_devices d where d.token_mac=mac
  and d.installation_id<>register_staff_push_device.installation_id and d.owner_id=caller;
 insert into yakri_private.staff_push_devices(owner_id,session_id,pharmacy_id,installation_id,provider,token_cipher,token_mac)
 values(caller,session_value,selected_pharmacy_id,installation_id,'fcm',
        extensions.pgp_sym_encrypt(push_token,vault_key,'cipher-algo=aes256'),mac)
 on conflict on constraint staff_push_devices_installation_id_key do update set
  owner_id=excluded.owner_id,session_id=excluded.session_id,pharmacy_id=excluded.pharmacy_id,
  provider=excluded.provider,token_cipher=excluded.token_cipher,token_mac=excluded.token_mac,updated_at=now()
 where yakri_private.staff_push_devices.owner_id=caller
 returning id into result;
 if result is null then raise exception 'notification_installation_owned' using errcode='42501'; end if;
 return result;
end; $$;

create function public.unregister_staff_push_device(installation_id uuid, expected_owner_id uuid)
returns void language plpgsql security definer set search_path='' as $$
declare caller uuid:=auth.uid();
begin
 if caller is null or expected_owner_id is distinct from caller or not exists(select 1 from auth.sessions s join auth.users u on u.id=s.user_id
     where u.id=caller and s.id::text=auth.jwt()->>'session_id'
       and u.email_confirmed_at is not null and (s.not_after is null or s.not_after>now())) then
  raise exception 'active_session_required' using errcode='42501'; end if;
 delete from yakri_private.staff_push_devices d
  where d.owner_id=caller and d.installation_id=unregister_staff_push_device.installation_id;
end; $$;
revoke all on function public.register_staff_push_device(uuid,uuid,text,text,boolean,uuid),
 public.unregister_staff_push_device(uuid,uuid) from public,anon,authenticated;
grant execute on function public.register_staff_push_device(uuid,uuid,text,text,boolean,uuid),
 public.unregister_staff_push_device(uuid,uuid) to authenticated;
