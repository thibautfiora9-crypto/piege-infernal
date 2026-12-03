-- ========== VILLE FOLLE 3D : cadeaux en argent de l'admin ==========
-- A coller dans Supabase > SQL Editor > New query > Run. Peut etre relance sans danger.
-- Corrige le message « not found » du panel admin : ces fonctions n'existaient pas encore.
-- adm_gift       : BIGBOSS (admin) donne de l'argent a un joueur (aussi les primes de 10 000 $ des idees).
-- vf_gift_claim  : le jeu recupere les cadeaux du joueur connecte (une seule fois chacun).

create table if not exists public.vf_gifts (
  id bigserial primary key,
  player_id bigint not null references public.players(id) on delete cascade,
  amount bigint not null check (amount > 0 and amount <= 2000000000),
  reason text not null default '',
  created timestamptz not null default now(),
  claimed_at timestamptz
);
create index if not exists vf_gifts_todo on public.vf_gifts(player_id) where claimed_at is null;
alter table public.vf_gifts enable row level security;
revoke all on public.vf_gifts from anon, authenticated;

create or replace function public.adm_gift(p_pseudo text, p_pin text, p_target text, p_amount bigint, p_reason text)
returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare t public.players%rowtype;
begin
  if not public.adm_ok(p_pseudo, p_pin) then return jsonb_build_object('ok', false, 'err', 'admin'); end if;
  if p_amount is null or p_amount < 1 or p_amount > 2000000000 then return jsonb_build_object('ok', false, 'err', 'amount'); end if;
  select * into t from public.players where pseudo_lc = lower(btrim(coalesce(p_target, '')));
  if not found then return jsonb_build_object('ok', false, 'err', 'notfound'); end if;
  insert into public.vf_gifts(player_id, amount, reason) values (t.id, p_amount, left(coalesce(p_reason, ''), 120));
  return jsonb_build_object('ok', true, 'pseudo', t.pseudo);
end $function$;

create or replace function public.vf_gift_claim(p_pseudo text, p_pin text)
returns jsonb language plpgsql security definer set search_path = public, extensions as $function$
declare v bigint; total bigint;
begin
  v := public.gp_check(p_pseudo, p_pin);
  if v is null or v = -1 then return jsonb_build_object('ok', false, 'err', 'bad'); end if;
  with g as (update public.vf_gifts set claimed_at = now() where player_id = v and claimed_at is null returning amount)
  select coalesce(sum(amount), 0) into total from g;
  return jsonb_build_object('ok', true, 'amount', total);
end $function$;

-- l'ancienne version (p_amount integer, max 10 millions) faisait doublon et bloquait l'appel (PGRST203)
drop function if exists public.adm_gift(text, text, text, integer, text);
revoke all on function public.adm_gift(text, text, text, bigint, text) from public;
revoke all on function public.vf_gift_claim(text, text) from public;
grant execute on function public.adm_gift(text, text, text, bigint, text) to anon, authenticated;
grant execute on function public.vf_gift_claim(text, text) to anon, authenticated;
notify pgrst, 'reload schema';
