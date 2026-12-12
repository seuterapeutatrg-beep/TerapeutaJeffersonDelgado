begin;
-- Export snapshot and deletion safeguard. Apply after 05 through 09.
create or replace function public.raiz_export_record_v1(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare result jsonb;
begin
 if not exists(select 1 from public.raiz_admins where user_id=auth.uid()) then raise exception 'Acesso negado'; end if;
 select jsonb_build_object('patient',to_jsonb(p),'contracts',(select coalesce(jsonb_agg(to_jsonb(c) order by c.version),'[]'::jsonb) from public.raiz_contracts c where c.patient_id=p.id),'activities',(select coalesce(jsonb_agg(jsonb_build_object('assignment',to_jsonb(a),'definition',d.definition,'responses',(select coalesce(jsonb_agg(to_jsonb(r) order by r.submitted_at),'[]'::jsonb) from public.raiz_responses r where r.assignment_id=a.id),'reports',(select coalesce(jsonb_agg(to_jsonb(r) order by r.created_at),'[]'::jsonb) from public.raiz_reports r where r.assignment_id=a.id)) order by a.created_at,a.id),'[]'::jsonb) from public.raiz_assignments a left join public.raiz_activity_definitions d on d.slug=a.activity_slug where a.patient_id=p.id)) into result from public.raiz_patients p where p.id=p_id;
 if result is null then raise exception 'Paciente nao encontrado'; end if;
 return result;
end $$;
create or replace function public.raiz_delete_after_export_v1(p_id uuid,p_confirmation text,p_snapshot text) returns boolean language plpgsql security definer set search_path='' as $$
declare current_snapshot jsonb;
begin
 if not exists(select 1 from public.raiz_admins where user_id=auth.uid()) then raise exception 'Acesso negado'; end if;
 if p_confirmation is distinct from 'CONFERI O PDF E AUTORIZO A EXCLUSAO' then raise exception 'Confirmacao obrigatoria'; end if;
 lock table public.raiz_patients,public.raiz_assignments,public.raiz_responses,public.raiz_reports,public.raiz_contracts in share row exclusive mode;
 if not exists(select 1 from public.raiz_patients where id=p_id and active=false) then raise exception 'Arquive o paciente antes de excluir'; end if;
 current_snapshot:=public.raiz_export_record_v1(p_id);
 if pg_catalog.md5(current_snapshot::text) is distinct from p_snapshot then raise exception 'Prontuario alterado. Exporte novamente'; end if;
 return public.raiz_delete_patient_v3(p_id,'EXCLUIR');
end $$;
create or replace function public.raiz_export_package_v1(p_id uuid) returns jsonb language plpgsql security definer set search_path='' as $$
declare s jsonb;
begin
 s:=public.raiz_export_record_v1(p_id);
 return jsonb_build_object('record',s,'snapshot',pg_catalog.md5(s::text),'exported_at',now());
end $$;
revoke all on function public.raiz_export_record_v1(uuid),public.raiz_export_package_v1(uuid),public.raiz_delete_after_export_v1(uuid,text,text),public.raiz_delete_patient_v3(uuid,text) from public,anon,authenticated;
grant execute on function public.raiz_export_package_v1(uuid),public.raiz_delete_after_export_v1(uuid,text,text) to authenticated;
commit;
select 'Exportacao e exclusao protegida configuradas' as status;