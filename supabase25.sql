-- ========== VILLE FOLLE DE LA HESS : plus AUCUNE limite pour donner de l'argent (demande de BIGBOSS) ==========
-- A coller dans Supabase > SQL Editor > New query > Run. Peut etre relance sans danger.
-- Avant : max 1 000 000 000 000 000 $ par envoi. Maintenant : pas de maximum (nombre "numeric" sans plafond).
-- Seul BIGBOSS (admin avec son PIN) peut toujours envoyer ou retirer de l'argent.

alter table public.vf_gifts drop constraint if exists vf_gifts_amount_check;
alter table public.vf_gifts alter column amount type numeric using amount::numeric;
alter table public.vf_gifts add constraint vf_gifts_amount_check check (amount <> 0);

-- l'ancienne version (bigint) ferait doublon avec la nouvelle (numeric)
drop function if exists public.adm_gift(text, text, text, bigint, text);

create or replace function public.adm_gift(p_pseudo text, p_pin text, p_target text, p_amount numeric, p_reason text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare t public.players%rowtype;
begin
  if not public.adm_ok(p_pseudo, p_pin) then return jsonb_build_object('ok', false, 'err', 'admin'); end if;
  if p_amount is null or p_amount = 0 or p_amount <> trunc(p_amount) then return jsonb_build_object('ok', false, 'err', 'amount'); end if;
  select * into t from public.players where pseudo_lc = lower(btrim(coalesce(p_target, '')));
  if not found then return jsonb_build_object('ok', false, 'err', 'notfound'); end if;
  insert into public.vf_gifts(player_id, amount, reason) values (t.id, p_amount, left(coalesce(p_reason, ''), 120));
  return jsonb_build_object('ok', true, 'pseudo', t.pseudo);
end $function$;

create or replace function public.vf_gift_claim(p_pseudo text, p_pin text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $function$
declare v bigint; total numeric;
begin
  v := public.gp_check(p_pseudo, p_pin);
  if v is null or v = -1 then return jsonb_build_object('ok', false, 'err', 'bad'); end if;
  with g as (update public.vf_gifts set claimed_at = now() where player_id = v and claimed_at is null returning amount)
  select coalesce(sum(amount), 0) into total from g;
  return jsonb_build_object('ok', true, 'amount', total);
end $function$;

-- classement : plus de plafond
create or replace function public.vf_top()
returns jsonb language sql security definer set search_path = public as $$
  select coalesce(jsonb_agg(x order by (x->>'m')::numeric desc), '[]'::jsonb) from (
    select jsonb_build_object('p', p.pseudo,
      'm', trunc(greatest(0, coalesce((public.vf_try_json(s.data)->>'m')::numeric, 0))),
      'k', greatest(0, coalesce((public.vf_try_json(s.data)->>'k')::numeric, 0))::bigint,
      'rb', greatest(0, coalesce((public.vf_try_json(s.data)->>'rb')::numeric, 0))::bigint,
      'mk', greatest(0, coalesce((public.vf_try_json(s.data)->>'mk')::numeric, 0))::bigint) as x
    from public.vf_saves s join public.players p on p.id = s.player_id
    where s.updated_at > now() - interval '60 days'
    order by coalesce((public.vf_try_json(s.data)->>'m')::numeric, 0) desc limit 20) q $$;

revoke all on function public.adm_gift(text, text, text, numeric, text) from public;
revoke all on function public.vf_gift_claim(text, text) from public;
grant execute on function public.adm_gift(text, text, text, numeric, text) to anon, authenticated;
grant execute on function public.vf_gift_claim(text, text) to anon, authenticated;
grant execute on function public.vf_top() to anon, authenticated;
notify pgrst, 'reload schema';
