begin;
alter table public.raiz_patients add column if not exists stage text not null default 'active' check(stage in ('prospect','waiting','active','declined'));
create table if not exists public.raiz_contracts (
 id uuid primary key default gen_random_uuid(), patient_id uuid not null references public.raiz_patients(id) on delete cascade,
 version integer not null, document text not null check(length(document) between 100 and 30000),
 created_at timestamptz not null default now(), accepted_at timestamptz, accepted_by uuid, superseded_at timestamptz,
 unique(patient_id,version)
);
alter table public.raiz_contracts enable row level security;
revoke all on public.raiz_contracts from public,anon,authenticated;
grant select on public.raiz_contracts to authenticated;
drop policy if exists raiz_contract_admin on public.raiz_contracts;
create policy raiz_contract_admin on public.raiz_contracts for select to authenticated using(exists(select 1 from public.raiz_admins where user_id=auth.uid()));
create or replace function public.raiz_issue_contract_v1(p_id uuid,p_document text) returns uuid language plpgsql security definer set search_path='' as $$
declare v integer; cid uuid;
begin
 if not exists(select 1 from public.raiz_admins where user_id=auth.uid()) then raise exception 'Acesso negado'; end if;
 perform 1 from public.raiz_patients where id=p_id and stage='active' and active for update;
 if not found then raise exception 'Paciente indisponivel'; end if;
 if length(coalesce(p_document,'')) not between 100 and 30000 then raise exception 'Documento invalido'; end if;
 select coalesce(max(version),0)+1 into v from public.raiz_contracts where patient_id=p_id;
 update public.raiz_contracts set superseded_at=now() where patient_id=p_id and superseded_at is null;
 insert into public.raiz_contracts(patient_id,version,document) values(p_id,v,p_document) returning id into cid;
 return cid;
end $$;
create or replace function public.raiz_accept_contract_v1(p_id uuid,p_accept boolean) returns boolean language plpgsql security definer set search_path='' as $$
begin
 if p_accept is distinct from true or auth.uid() is null then raise exception 'Aceitacao obrigatoria'; end if;
 update public.raiz_contracts c set accepted_at=now(),accepted_by=auth.uid() from public.raiz_patients p where c.id=p_id and c.patient_id=p.id and p.auth_user_id=auth.uid() and p.stage='active' and p.active and c.accepted_at is null and c.superseded_at is null;
 if not found then raise exception 'Contrato indisponivel ou ja aceito'; end if;
 return true;
end $$;
create or replace function public.raiz_contracts_patient_v1() returns jsonb language plpgsql security definer set search_path='' as $$
begin
 return (select coalesce(jsonb_agg(jsonb_build_object('id',c.id,'version',c.version,'document',c.document,'created_at',c.created_at,'accepted_at',c.accepted_at,'superseded_at',c.superseded_at) order by c.version desc),'[]'::jsonb) from public.raiz_contracts c join public.raiz_patients p on p.id=c.patient_id where p.auth_user_id=auth.uid() and p.active and p.stage='active');
end $$;
create or replace function public.raiz_patient_portal_v1() returns jsonb language plpgsql security definer set search_path='' as $$
declare p record;
begin
 select id,display_name,next_session_at,stage into p from public.raiz_patients where auth_user_id=auth.uid() and active and stage in ('active','prospect','waiting');
 if not found then raise exception 'Conta indisponivel'; end if;
 return jsonb_build_object('name',p.display_name,'stage',p.stage,'next_session_at',case when p.next_session_at>now() then p.next_session_at else null end,
 'intake_done',exists(select 1 from public.raiz_assignments a join public.raiz_responses r on r.assignment_id=a.id where a.patient_id=p.id and a.activity_slug='anamnese'),
 'activities',(select coalesce(jsonb_agg(jsonb_build_object('id',a.id,'slug',a.activity_slug,'title',a.activity_title,'expires_at',a.expires_at,'submitted',exists(select 1 from public.raiz_responses r where r.assignment_id=a.id),'released',a.activity_slug<>'anamnese' and exists(select 1 from public.raiz_reports r where r.assignment_id=a.id and r.released_at is not null)) order by (a.activity_slug='anamnese') desc,a.created_at desc),'[]'::jsonb) from public.raiz_assignments a where a.patient_id=p.id and a.revoked_at is null and a.expires_at>now() and (p.stage='active' or a.activity_slug='anamnese')));
end $$;
-- Protect assignment-specific access for preliminary accounts, including direct API calls.
create or replace function public.raiz_open_assignment_v2(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare x record;
begin
 select a.id,a.activity_slug,d.title,d.definition into x from public.raiz_assignments a join public.raiz_patients p on p.id=a.patient_id join public.raiz_activity_definitions d on d.slug=a.activity_slug where a.id=p_id and p.auth_user_id=auth.uid() and p.active and a.revoked_at is null and a.expires_at>now() and (p.stage='active' or (p.stage in ('prospect','waiting') and a.activity_slug='anamnese'));
 if not found then raise exception 'Atividade indisponivel'; end if;
 return jsonb_build_object('id',x.id,'slug',x.activity_slug,'title',x.title,'definition',x.definition,'submitted',exists(select 1 from public.raiz_responses where assignment_id=x.id),'report',case when x.activity_slug='anamnese' then null else (select report from public.raiz_reports where assignment_id=x.id and released_at is not null order by released_at desc limit 1) end);
end $$;
create or replace function public.raiz_guard_preliminary_response_v1() returns trigger language plpgsql security definer set search_path='' as $$
begin
 if not exists(select 1 from public.raiz_assignments a join public.raiz_patients p on p.id=a.patient_id where a.id=new.assignment_id and p.active and (p.stage='active' or (p.stage in ('prospect','waiting') and a.activity_slug='anamnese'))) then raise exception 'Atividade indisponivel'; end if;
 return new;
end $$;
revoke all on function public.raiz_guard_preliminary_response_v1() from public,anon,authenticated;
drop trigger if exists raiz_preliminary_response on public.raiz_responses;
create trigger raiz_preliminary_response before insert on public.raiz_responses for each row execute function public.raiz_guard_preliminary_response_v1();
revoke all on function public.raiz_issue_contract_v1(uuid,text),public.raiz_accept_contract_v1(uuid,boolean),public.raiz_contracts_patient_v1(),public.raiz_patient_portal_v1(),public.raiz_open_assignment_v2(uuid) from public,anon,authenticated;
grant execute on function public.raiz_issue_contract_v1(uuid,text),public.raiz_accept_contract_v1(uuid,boolean),public.raiz_contracts_patient_v1(),public.raiz_patient_portal_v1(),public.raiz_open_assignment_v2(uuid) to authenticated;
commit;
select 'Pre-cadastro e contratos configurados' as status;