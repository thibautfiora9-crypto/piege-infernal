-- Présence en ligne (qui est connecté, où, depuis quand) + statut en ligne des potes
create table if not exists site_sessions(sid text primary key,did text,pseudo text,page text,ua text,started timestamptz default now(),last timestamptz default now());
create index if not exists site_sessions_last on site_sessions(last);
alter table site_sessions enable row level security;
create or replace function site_ping(p_sid text,p_did text,p_pseudo text,p_page text,p_ua text) returns jsonb language plpgsql security definer set search_path=public as $$
declare s text:=left(coalesce(p_sid,''),24);ps text:=nullif(left(btrim(coalesce(p_pseudo,'')),20),'');begin
  if length(s)<8 then return jsonb_build_object('ok',false);end if;
  insert into site_sessions(sid,did,pseudo,page,ua) values(s,left(coalesce(p_did,''),40),ps,left(coalesce(p_page,''),60),left(coalesce(p_ua,''),20))
    on conflict(sid) do update set last=now(),page=excluded.page,pseudo=coalesce(excluded.pseudo,site_sessions.pseudo);
  if ps is not null then update players set last_seen=now() where pseudo_lc=lower(ps) and (last_seen is null or last_seen<now()-interval '20 seconds');end if;
  if random()<0.005 then delete from site_sessions where last<now()-interval '30 days';end if;
  return jsonb_build_object('ok',true);end $$;
create or replace function adm_online(p_pseudo text,p_pin text) returns jsonb language plpgsql security definer set search_path=public as $$
begin
  if not public.adm_ok(p_pseudo,p_pin) then return jsonb_build_object('ok',false);end if;
  return jsonb_build_object('ok',true,
   'now',(select coalesce(jsonb_agg(x order by x->>'s'),'[]') from (select jsonb_build_object('p',pseudo,'did',did,'pg',page,'ua',ua,'s',started,'l',last) x from site_sessions where last>now()-interval '75 seconds') q),
   'recent',(select coalesce(jsonb_agg(x),'[]') from (select jsonb_build_object('p',pseudo,'did',did,'pg',page,'ua',ua,'s',started,'l',last) x from site_sessions where last>now()-interval '24 hours' order by started desc limit 200) q));
end $$;
grant execute on function site_ping(text,text,text,text,text) to anon,authenticated;
grant execute on function adm_online(text,text) to anon,authenticated;
