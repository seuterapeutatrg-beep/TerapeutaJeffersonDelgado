begin;
alter table public.raiz_patients add column if not exists next_session_at timestamptz;
create or replace function public.raiz_patient_portal_v1()
returns jsonb language plpgsql security definer set search_path='' as $$
declare p record;
begin
 if auth.uid() is null then raise exception 'Acesso negado'; end if;
 select id,display_name,next_session_at into p from public.raiz_patients where auth_user_id=auth.uid() and active=true;
 if not found then raise exception 'Conta de paciente indisponivel'; end if;
 return jsonb_build_object('name',p.display_name,'next_session_at',case when p.next_session_at>now() then p.next_session_at else null end,
 'intake_done',exists(select 1 from public.raiz_assignments a join public.raiz_responses r on r.assignment_id=a.id where a.patient_id=p.id and a.activity_slug='anamnese'),
 'activities',(select coalesce(jsonb_agg(jsonb_build_object('id',a.id,'slug',a.activity_slug,'title',a.activity_title,'expires_at',a.expires_at,'submitted',exists(select 1 from public.raiz_responses r where r.assignment_id=a.id),'released',a.activity_slug<>'anamnese' and exists(select 1 from public.raiz_reports r where r.assignment_id=a.id and r.released_at is not null)) order by (a.activity_slug='anamnese') desc,a.created_at desc),'[]'::jsonb) from public.raiz_assignments a where a.patient_id=p.id and a.revoked_at is null and a.expires_at>now()));
end $$;
revoke all on function public.raiz_patient_portal_v1() from public,anon,authenticated;
grant execute on function public.raiz_patient_portal_v1() to authenticated;
commit;
select 'Portal e agenda configurados' as status;