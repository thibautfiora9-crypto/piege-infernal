-- Boîte à idées + journal des mises à jour hebdomadaires
create table if not exists site_ideas(id bigserial primary key,did text,pseudo text,game text,body text not null,votes int not null default 0,status text not null default 'new',note text,created timestamptz default now(),updated timestamptz default now());
create table if not exists site_idea_votes(idea_id bigint references site_ideas(id) on delete cascade,did text,primary key(idea_id,did));
create table if not exists site_updates(id bigserial primary key,created timestamptz default now(),title text,items jsonb);
alter table site_ideas enable row level security;alter table site_idea_votes enable row level security;alter table site_updates enable row level security;
create or replace function idea_add(p_did text,p_pseudo text,p_game text,p_body text) returns jsonb language plpgsql security definer set search_path=public as $$
declare b text:=btrim(coalesce(p_body,''));d text:=left(coalesce(p_did,''),40);begin
  if length(d)<8 then return jsonb_build_object('ok',false,'err','did');end if;
  if exists(select 1 from site_bans where did=d and (until is null or until>now())) then return jsonb_build_object('ok',false,'err','ban');end if;
  if char_length(b)<8 or char_length(b)>400 then return jsonb_build_object('ok',false,'err','len');end if;
  if (select count(*) from site_ideas where did=d and created>now()-interval '1 day')>=5 then return jsonb_build_object('ok',false,'err','slow');end if;
  insert into site_ideas(did,pseudo,game,body) values(d,nullif(left(btrim(coalesce(p_pseudo,'')),20),''),left(coalesce(p_game,''),30),b);
  return jsonb_build_object('ok',true);end $$;
create or replace function idea_list(p_did text) returns jsonb language sql security definer set search_path=public as $$
  select jsonb_build_object('ok',true,'ideas',coalesce((select jsonb_agg(x) from (select jsonb_build_object('id',i.id,'p',i.pseudo,'g',i.game,'b',i.body,'v',i.votes,'s',i.status,'n',i.note,'t',i.created,'me',exists(select 1 from site_idea_votes v where v.idea_id=i.id and v.did=p_did)) x from site_ideas i where i.status<>'hidden' order by (i.status in ('fait','refuse')),i.votes desc,i.created desc limit 300) q),'[]'::jsonb),
   'updates',coalesce((select jsonb_agg(x) from (select jsonb_build_object('t',created,'title',title,'items',items) x from site_updates order by created desc limit 10) q),'[]'::jsonb)) $$;
create or replace function idea_vote(p_did text,p_id bigint) returns jsonb language plpgsql security definer set search_path=public as $$
declare d text:=left(coalesce(p_did,''),40);begin if length(d)<8 then return jsonb_build_object('ok',false);end if;
  if exists(select 1 from site_idea_votes where idea_id=p_id and did=d) then delete from site_idea_votes where idea_id=p_id and did=d;update site_ideas set votes=greatest(0,votes-1) where id=p_id;return jsonb_build_object('ok',true,'on',false);end if;
  insert into site_idea_votes(idea_id,did) values(p_id,d);update site_ideas set votes=votes+1 where id=p_id;return jsonb_build_object('ok',true,'on',true);end $$;
create or replace function adm_idea(p_pseudo text,p_pin text,p_id bigint,p_status text,p_note text) returns jsonb language plpgsql security definer set search_path=public as $$
begin if not public.adm_ok(p_pseudo,p_pin) then return jsonb_build_object('ok',false);end if;
  if p_status not in ('new','prevu','fait','refuse','hidden') then return jsonb_build_object('ok',false,'err','status');end if;
  update site_ideas set status=p_status,note=coalesce(nullif(left(p_note,300),''),note),updated=now() where id=p_id;return jsonb_build_object('ok',true);end $$;
grant execute on function idea_add(text,text,text,text) to anon,authenticated;grant execute on function idea_list(text) to anon,authenticated;
grant execute on function idea_vote(text,bigint) to anon,authenticated;grant execute on function adm_idea(text,text,bigint,text,text) to anon,authenticated;
