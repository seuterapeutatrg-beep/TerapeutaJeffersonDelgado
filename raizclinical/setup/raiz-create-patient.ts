// Supabase Edge Function: raiz-create-patient. Keep platform JWT verification enabled.
// Also verifies every bearer and administrator membership within the handler.
import { createClient } from "npm:@supabase/supabase-js@2";
const allowedOrigin = "https://raizdosentir.com";
Deno.serve(async (req) => {
 const origin=req.headers.get("origin");
 const cors={"Access-Control-Allow-Origin":allowedOrigin,"Access-Control-Allow-Headers":"authorization, apikey, content-type, x-client-info","Access-Control-Allow-Methods":"POST, OPTIONS","Vary":"Origin","Cache-Control":"no-store"};
 const reply=(status:number,body:object)=>new Response(JSON.stringify(body),{status,headers:{...cors,"Content-Type":"application/json"}});
 if(origin!==allowedOrigin)return reply(403,{message:"Origem não autorizada."});
 if(req.method==="OPTIONS")return new Response(null,{status:204,headers:cors});
 if(req.method!=="POST")return reply(405,{message:"Método inválido."});
 try {
  const bearer=req.headers.get("Authorization")||"";
  if(!bearer.startsWith("Bearer "))return reply(401,{message:"Entre novamente."});
  const url=Deno.env.get("SUPABASE_URL")!, secret=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  if(!url||!secret)return reply(503,{message:"Configuração indisponível."});
  const admin=createClient(url,secret,{auth:{persistSession:false,autoRefreshToken:false}});
  const {data:auth,error:authErr}=await admin.auth.getUser(bearer.slice(7));
  if(authErr||!auth.user)return reply(401,{message:"Sessão inválida."});
  const {data:authorized,error:permErr}=await admin.from("raiz_admins").select("user_id").eq("user_id",auth.user.id).maybeSingle();
  if(permErr||!authorized)return reply(403,{message:"Acesso exclusivo do terapeuta."});
  const body=await req.json();
  const {data:definition,error:definitionErr}=await admin.from("raiz_activity_definitions").select("slug,title").eq("slug","anamnese").single();
  if(definitionErr||!definition)return reply(503,{message:"Ative a anamnese primeiro."});
  const name=typeof body.name==="string"?body.name.trim():"";
  const email=typeof body.email==="string"?body.email.trim().toLowerCase():"";
  if(!name||name.length>100||email.length>254||! /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email))return reply(400,{message:"Nome ou e-mail inválido."});
  const {data:existing,error:existingErr}=await admin.from("raiz_patients").select("id,auth_user_id,active").eq("email",email).maybeSingle();
  if(existingErr)return reply(500,{message:"Não foi possível consultar o cadastro."});
  if(existing)return reply(409,{message:"Já existe um cadastro com este e-mail. Não foi alterado."});
  const {data:created,error:createErr}=await admin.auth.admin.inviteUserByEmail(email,{redirectTo:"https://raizdosentir.com/raizclinical/biblioteca/"});
  if(createErr||!created.user)return reply(409,{message:"Não foi possível criar uma conta nova. Se o e-mail já estiver em uso, revise o cadastro existente."});
  const uid=created.user.id; const pid=crypto.randomUUID();
  const {error:insertErr}=await admin.from("raiz_patients").insert({id:pid,auth_user_id:uid,display_name:name,email,stage:"prospect",active:true,created_at:new Date().toISOString()});
  if(insertErr){await admin.auth.admin.deleteUser(uid);return reply(500,{message:"Não foi possível vincular a conta. Verifique antes de tentar novamente."});}
  const {error:assignErr}=await admin.from("raiz_assignments").insert({id:crypto.randomUUID(),patient_id:pid,activity_slug:"anamnese",activity_title:definition.title,created_at:new Date().toISOString(),expires_at:new Date(Date.now()+7*86400000).toISOString()});
  if(assignErr){await admin.from("raiz_patients").delete().eq("id",pid);await admin.auth.admin.deleteUser(uid);return reply(500,{message:"Falha ao atribuir anamnese. Revise o cadastro antes de tentar novamente."});}
  return reply(201,{created:true,message:"Pré-cadastro criado e convite solicitado. A pessoa acessará a anamnese pelo e-mail, sem definir senha."});
 }catch{return reply(500,{message:"Não foi possível concluir o cadastro."});}
});