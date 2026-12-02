-- v1.1.13 : un compte banni bannit aussi chaque nouvel appareil sur lequel il se connecte.
create or replace function public.site_hello(p_did text, p_pseudo text, p_page text, p_ua text)
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare b public.site_bans%rowtype; pr public.players%rowtype; d text := left(coalesce(p_did,''),40); pg text := left(coalesce(p_page,''),60);
begin
  if length(d) < 8 then return jsonb_build_object('ok', false); end if;
  select * into b from public.site_bans where did = d and (until is null or until > now());
  if found then return jsonb_build_object('ok', true, 'banned', true, 'reason', b.reason, 'until', b.until); end if;
  if p_pseudo is not null and p_pseudo <> '' then
    select * into pr from public.players where pseudo_lc = lower(btrim(p_pseudo));
    if found and pr.banned_until is not null and pr.banned_until > now() then
      -- l'appareil est banni lui aussi : il reste banni même si la personne se déconnecte ou crée un autre compte
      insert into public.site_bans(did, reason, until, by_admin)
        values (d, pr.ban_reason, case when pr.banned_until = 'infinity' then null else pr.banned_until end, 'BIGBOSS')
        on conflict (did) do update set reason = excluded.reason, until = excluded.until, at = now();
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
notify pgrst, 'reload schema';
