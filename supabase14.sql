-- Idées : l'admin voit l'auteur (pseudo + appareil) et reçoit une notification à chaque nouvelle idée
create or replace function adm_idea_list(p_pseudo text,p_pin text) returns jsonb language plpgsql security definer set search_path=public as $$
begin if not public.adm_ok(p_pseudo,p_pin) then return jsonb_build_object('ok',false);end if;
  return jsonb_build_object('ok',true,'ideas',coalesce((select jsonb_agg(x) from (select jsonb_build_object('id',id,'did',did,'p',pseudo,'g',game,'b',body,'v',votes,'s',status,'n',note,'t',created) x from site_ideas order by created desc limit 400) q),'[]'::jsonb));end $$;
grant execute on function adm_idea_list(text,text) to anon,authenticated;
create or replace function trg_idea_notify() returns trigger language plpgsql security definer set search_path=public,extensions as $$
begin perform public.gp_notify('bigboss','💡 Idée de '||coalesce(new.pseudo,'anonyme #'||left(new.did,6)),new.body);return new;exception when others then return new;end $$;
drop trigger if exists idea_notify on site_ideas;
create trigger idea_notify after insert on site_ideas for each row execute function trg_idea_notify();
