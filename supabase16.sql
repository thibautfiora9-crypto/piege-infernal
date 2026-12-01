-- Admin : quels comptes ont déjà été utilisés sur chaque appareil (pour repérer un invité qui joue sur le même appareil qu'un joueur inscrit)
create or replace function adm_dev_names(p_pseudo text,p_pin text) returns jsonb language plpgsql security definer set search_path=public as $$
begin
  if not public.adm_ok(p_pseudo,p_pin) then return jsonb_build_object('ok',false);end if;
  return jsonb_build_object('ok',true,'dev',(select coalesce(jsonb_object_agg(did,names),'{}') from (
    select did,jsonb_agg(distinct pseudo) names from (
      select did,pseudo from site_visits where pseudo is not null and did<>'' and at>now()-interval '90 days'
      union select did,pseudo from site_sessions where pseudo is not null and did<>'') u group by did) q));
end $$;
grant execute on function adm_dev_names(text,text) to anon,authenticated;
