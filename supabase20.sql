-- v1.1.14 : temps de jeu total par joueur (compté pendant qu'un jeu est ouvert et visible)
alter table public.players add column if not exists play_secs bigint not null default 0;

-- rattrapage avec l'historique des sessions encore gardé (30 derniers jours environ)
update public.players p set play_secs = s.t from (
  select lower(pseudo) lc, sum(least(extract(epoch from last - started), 6*3600))::bigint t
  from public.site_sessions where pseudo is not null and page not in ('index','admin','idees','potes') group by 1
) s where p.pseudo_lc = s.lc and p.play_secs = 0;

create or replace function public.site_ping(p_sid text, p_did text, p_pseudo text, p_page text, p_ua text)
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare s text:=left(coalesce(p_sid,''),24);ps text:=nullif(left(btrim(coalesce(p_pseudo,'')),20),'');pg text:=left(coalesce(p_page,''),60);prev timestamptz;dt double precision;
begin
  if length(s)<8 then return jsonb_build_object('ok',false);end if;
  select last into prev from site_sessions where sid=s;
  insert into site_sessions(sid,did,pseudo,page,ua) values(s,left(coalesce(p_did,''),40),ps,pg,left(coalesce(p_ua,''),20))
    on conflict(sid) do update set last=now(),page=excluded.page,pseudo=coalesce(excluded.pseudo,site_sessions.pseudo);
  if ps is not null then
    dt:=extract(epoch from now()-prev);
    -- ping toutes les 30 s : un trou de plus de 75 s = onglet caché ou fermé, pas compté
    if prev is not null and dt>0 and dt<=75 and pg not in ('index','admin','idees','potes') then
      update players set play_secs=play_secs+dt::bigint,last_seen=now() where pseudo_lc=lower(ps);
    else
      update players set last_seen=now() where pseudo_lc=lower(ps) and (last_seen is null or last_seen<now()-interval '20 seconds');
    end if;
  end if;
  if random()<0.005 then delete from site_sessions where last<now()-interval '30 days';end if;
  return jsonb_build_object('ok',true);end $function$;

create or replace function public.adm_play(p_pseudo text, p_pin text)
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
begin
  if not public.adm_ok(p_pseudo, p_pin) then return jsonb_build_object('ok', false, 'err', 'admin'); end if;
  return jsonb_build_object('ok', true,
    'total', (select coalesce(sum(play_secs),0) from players),
    'list', coalesce((select jsonb_agg(jsonb_build_object('p', pseudo, 's', play_secs) order by play_secs desc) from players where play_secs > 0), '[]'::jsonb));
end $function$;
revoke all on function public.adm_play(text,text) from public;
grant execute on function public.adm_play(text,text) to anon, authenticated;
notify pgrst, 'reload schema';
