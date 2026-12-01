-- Idées illimitées : plus de limite de 5 par jour, juste une pause de 10 secondes entre deux envois (anti-spam)
create or replace function idea_add(p_did text,p_pseudo text,p_game text,p_body text) returns jsonb language plpgsql security definer set search_path=public as $$
declare b text:=btrim(coalesce(p_body,''));d text:=left(coalesce(p_did,''),40);begin
  if length(d)<8 then return jsonb_build_object('ok',false,'err','did');end if;
  if exists(select 1 from site_bans where did=d and (until is null or until>now())) then return jsonb_build_object('ok',false,'err','ban');end if;
  if char_length(b)<8 or char_length(b)>400 then return jsonb_build_object('ok',false,'err','len');end if;
  if exists(select 1 from site_ideas where did=d and created>now()-interval '10 seconds') then return jsonb_build_object('ok',false,'err','slow');end if;
  if exists(select 1 from site_ideas where did=d and lower(body)=lower(b) and created>now()-interval '1 day') then return jsonb_build_object('ok',false,'err','dup');end if;
  insert into site_ideas(did,pseudo,game,body) values(d,nullif(left(btrim(coalesce(p_pseudo,'')),20),''),left(coalesce(p_game,''),30),b);
  return jsonb_build_object('ok',true);end $$;
