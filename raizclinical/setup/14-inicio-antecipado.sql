-- RAIZ Clinical | 14-day early start request, revision 1
-- Apply after 09-precadastro-contratos.sql. NULL means no separate decision recorded.
begin;
alter table public.raiz_contracts add column if not exists early_start_requested boolean;
create or replace function public.raiz_accept_contract_v2(p_id uuid,p_accept boolean,p_early boolean,p_version integer)
returns boolean language plpgsql security definer set search_path='' as $$
begin
 if auth.uid() is null or p_accept is distinct from true or p_early is null then
   raise exception 'Explicit decision required';
 end if;
 update public.raiz_contracts c
 set accepted_at=now(), accepted_by=auth.uid(), early_start_requested=p_early
 from public.raiz_patients p
 where c.id=p_id and c.version=p_version and c.patient_id=p.id
 and p.auth_user_id=auth.uid() and p.stage='active' and p.active
 and c.accepted_at is null and c.superseded_at is null
 and right(c.document,length('[RAIZ-14D-v1]'))='[RAIZ-14D-v1]';
 if not found then raise exception 'Agreement unavailable'; end if;
 return true;
end $$;
revoke all on function public.raiz_accept_contract_v2(uuid,boolean,boolean,integer) from public,anon;
grant execute on function public.raiz_accept_contract_v2(uuid,boolean,boolean,integer) to authenticated;
create or replace function public.raiz_contracts_patient_v1() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 return (select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'version',c.version,'early_start_requested',c.early_start_requested,'document',c.document,'created_at',c.created_at,'accepted_at',c.accepted_at,'superseded_at',c.superseded_at) order by c.version desc),'[]'::jsonb) from public.raiz_contracts c join public.raiz_patients p on p.id=c.patient_id where p.auth_user_id=auth.uid() and p.active and p.stage='active');
end $$;

revoke all on function public.raiz_contracts_patient_v1() from public,anon;
grant execute on function public.raiz_contracts_patient_v1() to authenticated;
notify pgrst, 'reload schema';
commit;
select 'RAIZ 14D v1' as migration, true as installed;