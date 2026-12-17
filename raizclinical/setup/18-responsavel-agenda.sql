begin;
create table public.raiz_guardian_links(
 id uuid primary key default gen_random_uuid(),
 guardian_user_id uuid not null references auth.users(id) on delete cascade,
 patient_id uuid not null references public.raiz_patients(id) on delete cascade,
 guardian_name text not null check(length(guardian_name) between 1 and 150),
 verified_at timestamptz,
 schedule_allowed boolean not null default false,
 revoked_at timestamptz,
 created_at timestamptz not null default now(),
 unique(guardian_user_id,patient_id)
);
alter table public.raiz_guardian_links enable row level security;
revoke all on public.raiz_guardian_links from public,anon,authenticated;
grant select,insert,update on public.raiz_guardian_links to authenticated;
create policy guardian_admin_read on public.raiz_guardian_links for select to authenticated using(exists(select 1 from public.raiz_admins where user_id=(select auth.uid())));
create policy guardian_admin_insert on public.raiz_guardian_links for insert to authenticated with check(exists(select 1 from public.raiz_admins where user_id=(select auth.uid())));
create policy guardian_admin_update on public.raiz_guardian_links for update to authenticated using(exists(select 1 from public.raiz_admins where user_id=(select auth.uid()))) with check(exists(select 1 from public.raiz_admins where user_id=(select auth.uid())));
create index raiz_guardian_links_patient on public.raiz_guardian_links(patient_id);
create function public.raiz_guardian_schedule_v1() returns jsonb language plpgsql security definer set search_path='' as $f$
declare result jsonb;
begin
 if auth.uid() is null then raise exception 'Acesso indisponivel'; end if;
 if exists(select 1 from public.raiz_admins where user_id=auth.uid()) or exists(select 1 from public.raiz_patients where auth_user_id=auth.uid()) then raise exception 'Conta de responsavel independente necessaria'; end if;
 select jsonb_agg(jsonb_build_object('guardian_name',g.guardian_name,'next_session_at',case when p.next_session_at>now() then p.next_session_at else null end) order by g.id) into result
 from public.raiz_guardian_links g join public.raiz_patients p on p.id=g.patient_id
 where g.guardian_user_id=auth.uid() and g.verified_at is not null and g.schedule_allowed and g.revoked_at is null and p.active and p.stage='active';
 if result is null then raise exception 'Nenhum agendamento autorizado'; end if;
 return result;
end $f$;
revoke all on function public.raiz_guardian_schedule_v1() from public,anon,authenticated;
grant execute on function public.raiz_guardian_schedule_v1() to authenticated;
commit;