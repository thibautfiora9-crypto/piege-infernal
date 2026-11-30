create table if not exists vf_turfs(id int primary key,crew text,since timestamptz default now());
alter table vf_turfs enable row level security;
create or replace function vf_turf_get() returns json language sql security definer set search_path=public as $$
  select coalesce(json_agg(json_build_object('id',id,'cr',crew,'s',since) order by id),'[]'::json) from vf_turfs $$;
create or replace function vf_turf_claim(p_id int,p_crew text) returns json language plpgsql security definer set search_path=public as $$
declare r vf_turfs;c text;begin
  if p_id<0 or p_id>20 then return json_build_object('ok',false,'err','id');end if;
  c:=upper(regexp_replace(coalesce(p_crew,''),'[^A-Za-z0-9]','','g'));
  if length(c)<2 or length(c)>5 then return json_build_object('ok',false,'err','crew');end if;
  select * into r from vf_turfs where id=p_id;
  if found and r.since>now()-interval '45 seconds' and r.crew is distinct from c then return json_build_object('ok',false,'err','trop tôt','cr',r.crew);end if;
  insert into vf_turfs(id,crew,since) values(p_id,c,now()) on conflict(id) do update set crew=c,since=now();
  return json_build_object('ok',true,'cr',c);end $$;
grant execute on function vf_turf_get() to anon,authenticated;
grant execute on function vf_turf_claim(int,text) to anon,authenticated;
