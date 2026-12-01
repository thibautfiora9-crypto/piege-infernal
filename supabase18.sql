-- Boîte « défauts du jeu » réservée au compte samsam (vérifié par pseudo + PIN)
create table if not exists site_defects(id bigserial primary key,created timestamptz default now(),body text not null);
alter table site_defects enable row level security;
create or replace function defect_add(p_pseudo text,p_pin text,p_body text) returns jsonb language plpgsql security definer set search_path=public as $$
declare v bigint;b text:=btrim(coalesce(p_body,''));begin
  v:=public.gp_check(p_pseudo,p_pin);
  if v is null or v<0 or not exists(select 1 from players where id=v and pseudo_lc='samsam') then return jsonb_build_object('ok',false,'err','auth');end if;
  if char_length(b)<3 or char_length(b)>1000 then return jsonb_build_object('ok',false,'err','len');end if;
  if exists(select 1 from site_defects where created>now()-interval '5 seconds') then return jsonb_build_object('ok',false,'err','slow');end if;
  insert into site_defects(body) values(b);return jsonb_build_object('ok',true);end $$;
-- lecture : les défauts signalés (lus par les mises à jour automatiques et l'admin)
create or replace function defect_list() returns jsonb language sql security definer set search_path=public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id',id,'t',created,'b',body) order by id desc),'[]') from (select * from site_defects order by id desc limit 100) q $$;
grant execute on function defect_add(text,text,text) to anon,authenticated;
grant execute on function defect_list() to anon,authenticated;
notify pgrst,'reload schema';
