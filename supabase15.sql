-- Notes des jeux (1 à 5 étoiles, une note par appareil et par jeu, modifiable)
create table if not exists site_ratings(game text not null,did text not null,stars int not null check(stars between 1 and 5),updated timestamptz default now(),primary key(game,did));
alter table site_ratings enable row level security;
create or replace function rate_game(p_did text,p_game text,p_stars int) returns jsonb language plpgsql security definer set search_path=public as $$
declare d text:=left(coalesce(p_did,''),40);g text:=left(coalesce(p_game,''),40);begin
  if length(d)<8 or length(g)<2 or p_stars<1 or p_stars>5 then return jsonb_build_object('ok',false);end if;
  if exists(select 1 from site_bans where did=d and (until is null or until>now())) then return jsonb_build_object('ok',false);end if;
  insert into site_ratings(game,did,stars) values(g,d,p_stars) on conflict(game,did) do update set stars=excluded.stars,updated=now();
  return jsonb_build_object('ok',true,'avg',(select round(avg(stars)::numeric,2) from site_ratings where game=g),'n',(select count(*) from site_ratings where game=g));end $$;
create or replace function rate_list(p_did text) returns jsonb language sql security definer set search_path=public as $$
  select coalesce(jsonb_object_agg(game,jsonb_build_object('avg',a,'n',n,'me',m)),'{}'::jsonb) from (select game,round(avg(stars)::numeric,2) a,count(*) n,max(case when did=p_did then stars end) m from site_ratings group by game) q $$;
grant execute on function rate_game(text,text,int) to anon,authenticated;grant execute on function rate_list(text) to anon,authenticated;
