-- RAIZ Clinical: exclusive administrator deletion. Test with fictitious data only.
begin;
create or replace function public.raiz_delete_patient_v3(p_id uuid,p_confirmation text)
returns boolean language plpgsql security definer set search_path='' as $$
declare uid uuid;
begin
 if auth.uid() is null or not exists(select 1 from public.raiz_admins where user_id=auth.uid()) then raise exception 'Acesso negado'; end if;
 if p_confirmation is distinct from 'EXCLUIR' then raise exception 'Confirmacao obrigatoria'; end if;
 -- Freeze related writes during deletion, including patient submissions.
 lock table public.raiz_patients, public.raiz_assignments, public.raiz_responses, public.raiz_reports in share row exclusive mode;
 select auth_user_id into uid from public.raiz_patients where id=p_id for update;
 if not found then raise exception 'Paciente nao encontrado'; end if;
 if uid is not null and (uid=auth.uid() or exists(select 1 from public.raiz_admins where user_id=uid) or exists(select 1 from public.raiz_patients where auth_user_id=uid and id<>p_id)) then raise exception 'Conta protegida ou compartilhada'; end if;
 -- Lock assignments before deleting dependent rows.
 perform 1 from public.raiz_assignments where patient_id=p_id for update;
 delete from public.raiz_reports where assignment_id in (select id from public.raiz_assignments where patient_id=p_id);
 delete from public.raiz_responses where assignment_id in (select id from public.raiz_assignments where patient_id=p_id);
 delete from public.raiz_assignments where patient_id=p_id;
 delete from public.raiz_patients where id=p_id;
 if uid is not null then delete from auth.users where id=uid; end if;
 return true;
end $$;
revoke all on function public.raiz_delete_patient_v3(uuid,text) from public,anon,authenticated;
grant execute on function public.raiz_delete_patient_v3(uuid,text) to authenticated;
commit;
select 'Exclusao configurada' as status;
