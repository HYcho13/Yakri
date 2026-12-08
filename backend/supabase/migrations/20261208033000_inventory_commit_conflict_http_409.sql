-- Return PostgREST HTTP 409 (PT409) immediately instead of SQLSTATE 40001,
-- which PostgREST v14+ treats as a transient serialization failure and retries.
create or replace function public.inventory_commit(target_batch uuid) returns jsonb
language plpgsql security definer set search_path='' as $$
declare b yakri_private.inventory_batches;v jsonb;rev integer;existing uuid;
begin
 select * into b from yakri_private.inventory_batches where id=target_batch and created_by=auth.uid() for update;
 if b.id is null then raise exception 'inventory_batch_unavailable' using errcode='42501';end if;
 perform public.inventory_access(b.pharmacy_id);
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(b.pharmacy_id::text,17));
 if b.applied_at is not null then return jsonb_build_object('applied_count',jsonb_array_length(b.items),'already_applied',true);end if;
 if b.expires_at<=now() then raise exception 'inventory_preview_expired' using errcode='22023';end if;
 select id into existing from yakri_private.inventory_batches where pharmacy_id=b.pharmacy_id and fingerprint=b.fingerprint and applied_at is not null;
 if existing is not null then return jsonb_build_object('applied_count',0,'already_applied',true);end if;
 for v in select value from jsonb_array_elements(b.items) loop
  select version into rev from yakri_private.pharmacy_inventory where pharmacy_id=b.pharmacy_id and product_code=v->>'product_code';
  if coalesce(rev,0)<>(v->>'base_version')::integer then raise exception 'inventory_import_conflict' using errcode='PT409';end if;
  if not exists(select 1 from public.medicines where product_code=v->>'product_code' and display_name=v->>'display_name' and discontinued_at is null) then raise exception 'inventory_catalog_changed' using errcode='22023';end if;
 end loop;
 insert into yakri_private.pharmacy_inventory(pharmacy_id,product_code,display_name,quantity,unit,as_of,source_type,import_id)
 select b.pharmacy_id,x->>'product_code',x->>'display_name',(x->>'quantity')::bigint,x->>'unit',(x->>'as_of')::timestamptz,b.source_type,b.id from jsonb_array_elements(b.items)x
 on conflict(pharmacy_id,product_code) do update set display_name=excluded.display_name,quantity=excluded.quantity,unit=excluded.unit,as_of=excluded.as_of,
 imported_at=now(),source_type=excluded.source_type,import_id=excluded.import_id,version=yakri_private.pharmacy_inventory.version+1;
 update yakri_private.inventory_batches set applied_at=now() where id=b.id;
 return jsonb_build_object('applied_count',jsonb_array_length(b.items),'already_applied',false);
end;$$;

revoke all on function public.inventory_commit(uuid) from public,anon;
grant execute on function public.inventory_commit(uuid) to authenticated;
