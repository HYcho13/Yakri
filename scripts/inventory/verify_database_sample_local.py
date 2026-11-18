"""Verify converted public sample through local inventory RPCs, then rollback.

No hosted DB, external requests, credentials or permanent fixture writes.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess

ROOT = Path(__file__).resolve().parents[2]


def verify(conversion_path: Path) -> None:
    result = json.loads(conversion_path.read_text())
    if result.get('mode') != 'synthetic_fixture_only':
        raise ValueError('Only explicitly synthetic fixtures are accepted')
    for key in ('output_rows', 'output_quantity'):
        if type(result.get(key)) is not int or result[key] < 0:
            raise ValueError('Invalid numeric audit totals')
    branches = result['branches']
    catalog = {}
    for rows in branches.values():
        for row in rows:
            if type(row.get('quantity')) is not int or not 0 <= row['quantity'] <= 1_000_000_000:
                raise ValueError('Invalid demo quantity')
            if not re.fullmatch(r'qa-sample-v2-\d+', row['product_code']) or not row['display_name'].startswith('[모의] '):
                raise ValueError('Synthetic code/name required')
            pair = {'product_code': row['product_code'], 'display_name': row['display_name']}
            if row['product_code'] in catalog and pair != catalog[row['product_code']]:
                raise ValueError('Inconsistent product name')
            catalog[row['product_code']] = pair

    def literal(value):
        return "'"+json.dumps(value, ensure_ascii=False).replace("'", "''")+"'::jsonb"

    baseline = (ROOT/'backend/supabase/tests/pharmacy_inventory_step1.sql').read_text()
    # Reuse existing synthetic identity/session/assignment fixture, never an account from production.
    if " code:='inv-'" not in baseline:
        raise ValueError("Local SQL fixture contract changed")
    command = baseline.split(" code:='inv-'")[0].replace("declare actor", "declare actors uuid[]:=\'{}\';actor", 1)
    command += f"""
 insert into public.medicines(product_code,display_name,data_source,data_source_version)
 select x->>'product_code',x->>'display_name','qa_dataset_sample','1'
 from jsonb_array_elements({literal(list(catalog.values()))})x;
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'session_id',sid)::text,true);
"""
    for index, (branch, rows) in enumerate(branches.items()):
        if index:
            command += """
 actor:=gen_random_uuid();sid:=gen_random_uuid();ph:=gen_random_uuid();req:=gen_random_uuid();
 insert into auth.users(id,email,email_confirmed_at) values(actor,'sample-'||actor||'@yakri.invalid',now());
 insert into public.profiles(id) values(actor) on conflict do nothing;
 insert into auth.sessions(id,user_id) values(sid,actor);
 insert into public.pharmacies(id,source_pharmacy_id,display_name,address,location,data_source,data_source_version)
 values(ph,'sample-'||ph,'Public synthetic sample branch','Synthetic address',extensions.st_setsrid(extensions.st_makepoint(0,0),4326)::extensions.geography,'qa','1');
 insert into public.staff_registration_requests(id,user_id,pharmacy_name,address,credential_kind,credential_last4,status)
 values(req,actor,'Public synthetic sample branch','Synthetic address','pharmacist_license','0000','approved');
 insert into yakri_private.pharmacist_access(user_id,pharmacy_id,request_id) values(actor,ph,req);
"""
        payload = [{field: row[field] for field in ('product_code','display_name','quantity','unit','as_of')} for row in rows]
        quantity = sum(row['quantity'] for row in rows)
        command += f"""
 actors:=array_append(actors,actor);
 perform set_config('request.jwt.claim.sub',actor::text,true);
 perform set_config('request.jwt.claims',jsonb_build_object('sub',actor,'session_id',sid)::text,true);
 if jsonb_array_length(public.inventory_pharmacies())<>1 then raise exception 'sample_scope_count';end if;
 items:={literal(payload)};
 p:=public.inventory_prepare(ph,items,'csv');batch:=(p->>'batch_id')::uuid;
 if batch is null or (public.inventory_list(ph)->>'total')::int<>0 then raise exception 'sample_preview_failed: %',p;end if;
 perform public.inventory_commit(batch);
 a:=public.inventory_commit(batch);
 if a->>'already_applied'<>'true' then raise exception 'sample_duplicate_write';end if;
 if (public.inventory_list(ph)->>'total')::int<>{len(rows)} then raise exception 'sample_branch_count';end if;
 if (select sum(quantity) from yakri_private.pharmacy_inventory where pharmacy_id=ph)<>{quantity} then raise exception 'sample_quantity';end if;
 if exists(select 1 from yakri_private.pharmacy_inventory where pharmacy_id=ph and version<>1) then raise exception 'sample_version_changed';end if;
"""
    command += f"""
 if (select count(*) from yakri_private.pharmacy_inventory i join yakri_private.pharmacist_access a using(pharmacy_id) where a.user_id=any(actors))<>{result['output_rows']} then raise exception 'sample_total_rows';end if;
 if (select sum(i.quantity) from yakri_private.pharmacy_inventory i join yakri_private.pharmacist_access a using(pharmacy_id) where a.user_id=any(actors))<>{result['output_quantity']} then raise exception 'sample_total_quantity';end if;
 failed:=false;begin perform public.inventory_list(otherph);exception when insufficient_privilege then failed:=true;end;
 if not failed then raise exception 'sample_cross_scope';end if;
end;$$;
rollback;
"""
    completed = subprocess.run(['docker','exec','-i','supabase_db_backend','psql','-U','postgres','-d','postgres','-v','ON_ERROR_STOP=1'],
                               input=command, capture_output=True, text=True)
    if completed.returncode:
        raise RuntimeError(completed.stderr)
    print(f"Local RPC verification passed: {len(branches)} scoped pharmacies, {result['output_rows']} stock rows, {result['output_quantity']} declared demo units; preview, commit, idempotency, isolation checked; rolled back")


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('conversion', type=Path)
    verify(parser.parse_args().conversion)
