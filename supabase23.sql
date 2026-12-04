-- ========== APPAREILS DE BIGBOSS : jamais associés, jamais bannis ==========
-- A coller dans Supabase > SQL Editor > New query > Run. Peut etre relance sans danger.
-- Sur un appareil de BIGBOSS, les autres comptes qui s'y connectent ne sont plus "associés" (même appareil)
-- et bannir un de ces comptes ne bannit plus l'appareil de BIGBOSS.
-- Un appareil est ajouté seulement quand BIGBOSS est connecté avec son PIN (adm_device).

create table if not exists public.admin_devices (did text primary key, at timestamptz not null default now());
alter table public.admin_devices enable row level security;
revoke all on public.admin_devices from anon, authenticated;

-- appareils où BIGBOSS joue déjà
insert into public.admin_devices(did)
  select distinct did from public.site_visits where lower(pseudo) = 'bigboss' and did <> '' and did in (select did from public.site_visits group by did having count(*) >= 50)
  on conflict do nothing;
delete from public.site_bans where did in (select did from public.admin_devices);

create or replace function public.adm_device(p_pseudo text, p_pin text, p_did text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare d text := left(coalesce(p_did, ''), 40);
begin
  if not public.adm_ok(p_pseudo, p_pin) then return jsonb_build_object('ok', false, 'err', 'admin'); end if;
  if length(d) < 8 then return jsonb_build_object('ok', false, 'err', 'did'); end if;
  insert into public.admin_devices(did) values (d) on conflict do nothing;
  delete from public.site_bans where did = d;
  return jsonb_build_object('ok', true);
end $function$;

create or replace function public.adm_dev_names(p_pseudo text, p_pin text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
begin
  if not public.adm_ok(p_pseudo,p_pin) then return jsonb_build_object('ok',false);end if;
  return jsonb_build_object('ok',true,'dev',(select coalesce(jsonb_object_agg(did,names),'{}') from (
    select did,jsonb_agg(distinct pseudo) names from (
      select did,pseudo from site_visits where pseudo is not null and did<>'' and at>now()-interval '90 days'
      union select did,pseudo from site_sessions where pseudo is not null and did<>'') u
    where did not in (select did from admin_devices) group by did) q));
end $function$;

create or replace function public.adm_ban(p_pseudo text, p_pin text, p_kind text, p_target text, p_reason text, p_hours integer, p_unban boolean)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare u timestamptz := case when p_hours is null or p_hours <= 0 then 'infinity'::timestamptz else now() + make_interval(hours => p_hours) end;
begin
  if not public.adm_ok(p_pseudo, p_pin) then return jsonb_build_object('ok', false, 'err', 'admin'); end if;
  if p_kind = 'player' then
    if lower(btrim(p_target)) = 'bigboss' then return jsonb_build_object('ok', false, 'err', 'self'); end if;
    update players set banned_until = case when p_unban then null else u end, ban_reason = case when p_unban then null else left(p_reason,140) end where pseudo_lc = lower(btrim(p_target));
    if not found then return jsonb_build_object('ok', false, 'err', 'notfound'); end if;
    -- on bannit aussi les appareils utilisés par ce compte (sauf ceux de BIGBOSS)
    if not p_unban then insert into site_bans(did, reason, until, by_admin) select distinct did, left(p_reason,140), case when u = 'infinity' then null else u end, 'BIGBOSS' from site_visits where lower(pseudo) = lower(btrim(p_target)) and did not in (select did from admin_devices) on conflict (did) do update set reason = excluded.reason, until = excluded.until, at = now();
    else delete from site_bans where did in (select distinct did from site_visits where lower(pseudo) = lower(btrim(p_target))); end if;
  elsif p_kind = 'device' then
    if p_unban then delete from site_bans where did = p_target;
    elsif exists(select 1 from admin_devices where did = p_target) then return jsonb_build_object('ok', false, 'err', 'self');
    else insert into site_bans(did, reason, until, by_admin) values (left(p_target,40), left(p_reason,140), case when u = 'infinity' then null else u end, 'BIGBOSS') on conflict (did) do update set reason = excluded.reason, until = excluded.until, at = now(); end if;
  else return jsonb_build_object('ok', false, 'err', 'kind'); end if;
  return jsonb_build_object('ok', true);
end $function$;

create or replace function public.site_hello(p_did text, p_pseudo text, p_page text, p_ua text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare b public.site_bans%rowtype; pr public.players%rowtype; d text := left(coalesce(p_did,''),40); pg text := left(coalesce(p_page,''),60);
  adm boolean;
begin
  if length(d) < 8 then return jsonb_build_object('ok', false); end if;
  adm := exists(select 1 from public.admin_devices where did = d);
  if not adm then
    select * into b from public.site_bans where did = d and (until is null or until > now());
    if found then return jsonb_build_object('ok', true, 'banned', true, 'reason', b.reason, 'until', b.until); end if;
  end if;
  if p_pseudo is not null and p_pseudo <> '' then
    select * into pr from public.players where pseudo_lc = lower(btrim(p_pseudo));
    if found and pr.banned_until is not null and pr.banned_until > now() then
      -- l'appareil est banni lui aussi (sauf un appareil de BIGBOSS)
      if not adm then
        insert into public.site_bans(did, reason, until, by_admin)
          values (d, pr.ban_reason, case when pr.banned_until = 'infinity' then null else pr.banned_until end, 'BIGBOSS')
          on conflict (did) do update set reason = excluded.reason, until = excluded.until, at = now();
      end if;
      insert into public.site_visits(did, pseudo, page, ua) values (d, nullif(left(btrim(p_pseudo),20),''), pg, left(coalesce(p_ua,''),20));
      return jsonb_build_object('ok', true, 'banned', true, 'reason', pr.ban_reason, 'until', pr.banned_until);
    end if;
  end if;
  if not exists(select 1 from public.site_visits where did = d and page = pg and at > now() - interval '2 minutes') then
    insert into public.site_visits(did, pseudo, page, ua) values (d, nullif(left(btrim(coalesce(p_pseudo,'')),20),''), pg, left(coalesce(p_ua,''),20));
  end if;
  if random() < 0.01 then delete from public.site_visits where at < now() - interval '90 days'; end if;
  return jsonb_build_object('ok', true, 'banned', false);
end $function$;

revoke all on function public.adm_device(text, text, text) from public;
grant execute on function public.adm_device(text, text, text) to anon, authenticated;
notify pgrst, 'reload schema';
