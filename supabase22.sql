-- ========== VILLE FOLLE 3D : retirer de l'argent + plus de limites ==========
-- A coller dans Supabase > SQL Editor > New query > Run. Peut etre relance sans danger.
-- adm_gift accepte maintenant un montant NEGATIF : BIGBOSS retire de l'argent a un joueur (jamais sous 0 $ en jeu).
-- Limite des cadeaux : 1 000 000 000 000 000 $ (au lieu de 2 milliards). Classement : plus de plafond a 99 999 999 $.

alter table public.vf_gifts drop constraint if exists vf_gifts_amount_check;
alter table public.vf_gifts add constraint vf_gifts_amount_check check (amount <> 0 and amount between -1000000000000000 and 1000000000000000);

create or replace function public.adm_gift(p_pseudo text, p_pin text, p_target text, p_amount bigint, p_reason text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare t public.players%rowtype;
begin
  if not public.adm_ok(p_pseudo, p_pin) then return jsonb_build_object('ok', false, 'err', 'admin'); end if;
  if p_amount is null or p_amount = 0 or p_amount < -1000000000000000 or p_amount > 1000000000000000 then return jsonb_build_object('ok', false, 'err', 'amount'); end if;
  select * into t from public.players where pseudo_lc = lower(btrim(coalesce(p_target, '')));
  if not found then return jsonb_build_object('ok', false, 'err', 'notfound'); end if;
  insert into public.vf_gifts(player_id, amount, reason) values (t.id, p_amount, left(coalesce(p_reason, ''), 120));
  return jsonb_build_object('ok', true, 'pseudo', t.pseudo);
end $function$;

create or replace function public.vf_top()
returns jsonb language sql security definer set search_path = public as $$
  select coalesce(jsonb_agg(x order by (x->>'m')::numeric desc), '[]'::jsonb) from (
    select jsonb_build_object('p', p.pseudo,
      'm', greatest(0, least(1000000000000000, coalesce((public.vf_try_json(s.data)->>'m')::numeric, 0)))::bigint,
      'k', greatest(0, coalesce((public.vf_try_json(s.data)->>'k')::numeric, 0))::bigint,
      'rb', greatest(0, coalesce((public.vf_try_json(s.data)->>'rb')::numeric, 0))::bigint,
      'mk', greatest(0, coalesce((public.vf_try_json(s.data)->>'mk')::numeric, 0))::bigint) as x
    from public.vf_saves s join public.players p on p.id = s.player_id
    where s.updated_at > now() - interval '60 days'
    order by coalesce((public.vf_try_json(s.data)->>'m')::numeric, 0) desc limit 20) q $$;

revoke all on function public.adm_gift(text, text, text, bigint, text) from public;
grant execute on function public.adm_gift(text, text, text, bigint, text) to anon, authenticated;
grant execute on function public.vf_top() to anon, authenticated;
notify pgrst, 'reload schema';
