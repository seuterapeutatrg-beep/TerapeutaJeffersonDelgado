begin;
create table public.raiz_session_records (
 id uuid primary key default gen_random_uuid(),
 patient_id uuid not null references public.raiz_patients(id) on delete cascade,
 session_no integer not null check(session_no>0),
 session_date date not null,
 content jsonb not null check(jsonb_typeof(content)='object' and octet_length(content::text)<=120000),
 created_at timestamptz not null default now(),
 created_by uuid not null default auth.uid(),
 unique(patient_id,session_no)
);
create table public.raiz_discharge_records (
 id uuid primary key default gen_random_uuid(),
 patient_id uuid not null references public.raiz_patients(id) on delete cascade,
 discharge_date date not null,
 content jsonb not null check(jsonb_typeof(content)='object' and octet_length(content::text)<=120000),
 created_at timestamptz not null default now(),
 created_by uuid not null default auth.uid()
);
create index raiz_discharge_patient_idx on public.raiz_discharge_records(patient_id,created_at);
alter table public.raiz_session_records enable row level security;
alter table public.raiz_discharge_records enable row level security;
revoke all on public.raiz_session_records,public.raiz_discharge_records from public,anon,authenticated;
grant select,insert on public.raiz_session_records,public.raiz_discharge_records to authenticated;
create policy sessions_read on public.raiz_session_records for select to authenticated using(exists(select 1 from public.raiz_admins where user_id=(select auth.uid())));
create policy sessions_write on public.raiz_session_records for insert to authenticated with check(created_by=(select auth.uid()) and exists(select 1 from public.raiz_admins where user_id=(select auth.uid())) and exists(select 1 from public.raiz_patients where id=patient_id and active and stage='active'));
create policy discharge_read on public.raiz_discharge_records for select to authenticated using(exists(select 1 from public.raiz_admins where user_id=(select auth.uid())));
create policy discharge_write on public.raiz_discharge_records for insert to authenticated with check(created_by=(select auth.uid()) and exists(select 1 from public.raiz_admins where user_id=(select auth.uid())) and exists(select 1 from public.raiz_patients where id=patient_id and active and stage='active'));
do $patch$
declare s text;
begin
 s:=pg_get_functiondef('public.raiz_export_record_v1(uuid)'::regprocedure);
 if strpos(s,'''crisis_notes'',')=0 then raise exception 'Export anchor missing'; end if;
 s:=replace(s,'''crisis_notes'',','''sessions'',(select coalesce(jsonb_agg(to_jsonb(n) order by n.session_no,n.id),''[]''::jsonb) from public.raiz_session_records n where n.patient_id=p.id),''discharge_records'',(select coalesce(jsonb_agg(to_jsonb(n) order by n.created_at,n.id),''[]''::jsonb) from public.raiz_discharge_records n where n.patient_id=p.id),''guardian_links'',(select coalesce(jsonb_agg(to_jsonb(n) order by n.id),''[]''::jsonb) from public.raiz_guardian_links n where n.patient_id=p.id),''crisis_notes'',');
 execute s;
 s:=pg_get_functiondef('public.raiz_delete_after_export_v1(uuid,text,text)'::regprocedure);
 if strpos(s,'public.raiz_crisis_notes in share row exclusive mode')=0 then raise exception 'Deletion anchor missing'; end if;
 execute replace(s,'public.raiz_crisis_notes in share row exclusive mode','public.raiz_crisis_notes,public.raiz_session_records,public.raiz_discharge_records,public.raiz_guardian_links in share row exclusive mode');
end $patch$;
commit;