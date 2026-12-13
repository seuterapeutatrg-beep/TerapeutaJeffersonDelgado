# RAIZ Clinical | Checklist de implantação

Somente dados fictícios até revisão de segurança e privacidade.

- [ ] Conferir aplicação dos SQL 03, 04 e 05.
- [ ] Executar 06-arquetipos.sql.
- [ ] Executar 07-anamnese.sql.
- [ ] Executar 08-portal-agenda.sql.
- [ ] Executar 09-precadastro-contratos.sql.
- [ ] Executar 10-exportacao-prontuario.sql.
- [ ] Atualizar Edge Function smooth-action com raiz-create-patient.ts; verificar convite, recuperação de senha, envio de e-mail e conversão.
- [ ] Testar horários Londres e Brasília, acesso de pré-cadastro e isolamento entre dois pacientes fictícios.
- [ ] Testar contratos, aceitação, histórico e impressão.
- [ ] Testar arquivamento, reativação, PDF completo dos módulos existentes, bloqueio de exclusão sem arquivamento e rejeição de snapshot desatualizado. Confirmar revogação do acesso à função antiga de exclusão.
- [ ] Implementar prontuário com sessões ilimitadas, fases RAIZ flexíveis, relatórios intermediários e finais sob demanda, liberação explícita ao paciente.
- [ ] Integrar registros de sessões e relatórios gerais à exportação e à proteção de exclusão antes de habilitar uso clínico.
- [ ] Revisar DPA/plano Supabase, MFA, RLS, backups, auditoria, retenção, ICO, DPIA, contratos, privacidade e uso de Meet/IA.
- [ ] Verificar impressão de todas as páginas, inclusive conteúdos extensos, e revisar procedimento de guarda física e exclusão.

Nenhuma migração está confirmada por este arquivo. Não inserir dados pessoais no repositório público.
