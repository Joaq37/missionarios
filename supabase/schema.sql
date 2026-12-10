-- =====================================================================
--  MISSIONÁRIOS — banco de dados (Supabase / Postgres)
--  Cole TUDO isto no Supabase → SQL Editor → New query → Run.
--  Pode rodar de novo sem problema (é idempotente na maior parte).
-- =====================================================================

-- ---------- PERFIS ----------------------------------------------------
create table if not exists public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  twitter      text,                       -- @ do X (sem o @)
  verified     boolean not null default false, -- true = veio do login com o X
  name         text check (char_length(name) <= 40),
  birth_date   date,
  sex          text check (sex in ('M','F')),
  show_me      text not null default 'T' check (show_me in ('M','F','T')),
  age_min      int  not null default 18 check (age_min between 18 and 99),
  age_max      int  not null default 99 check (age_max between 18 and 99),
  bio          text check (char_length(bio) <= 500),
  photos       text[] not null default '{}' check (cardinality(photos) <= 3),
  filiado      boolean not null default false,
  filiacao     text check (char_length(filiacao) <= 40),
  porta_voz    text check (char_length(porta_voz) <= 80),
  consent_at   timestamptz,
  created_at   timestamptz not null default now(),
  last_active  timestamptz not null default now()
);
create unique index if not exists profiles_twitter_key on public.profiles (lower(twitter));

-- Validações que dependem da data de hoje / do dono do perfil
create or replace function public.check_profile() returns trigger
language plpgsql set search_path = public as $$
begin
  if new.birth_date is not null and new.birth_date > (current_date - interval '18 years') then
    raise exception 'É preciso ter 18 anos ou mais.';
  end if;
  if new.age_min > new.age_max then
    raise exception 'Faixa de idade inválida.';
  end if;
  -- fotos só podem ser arquivos da própria pasta no Storage (nada de link externo)
  if exists (select 1 from unnest(new.photos) ph where ph not like new.id::text || '/%') then
    raise exception 'Foto inválida.';
  end if;
  if not new.filiado then new.filiacao := null; end if;
  return new;
end $$;
drop trigger if exists profiles_check on public.profiles;
create trigger profiles_check before insert or update on public.profiles
  for each row execute function public.check_profile();

-- Cria o perfil sozinho quando alguém entra pela primeira vez.
-- O @ vem do próprio X (não dá para o usuário inventar).
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
declare h text := coalesce(new.raw_user_meta_data->>'user_name',
                           new.raw_user_meta_data->>'preferred_username');
begin
  if h is not null then
    -- se alguém sem verificação "pegou" esse @, o dono verdadeiro tem prioridade
    update public.profiles set twitter = null where lower(twitter) = lower(h) and not verified;
  end if;
  insert into public.profiles (id, twitter, verified)
  values (new.id, h, h is not null)
  on conflict (id) do nothing;
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Se a pessoa trocar o @ no X, atualiza no próximo login
create or replace function public.sync_twitter_handle() returns trigger
language plpgsql security definer set search_path = public as $$
declare
  h   text := coalesce(new.raw_user_meta_data->>'user_name', new.raw_user_meta_data->>'preferred_username');
  old_h text := coalesce(old.raw_user_meta_data->>'user_name', old.raw_user_meta_data->>'preferred_username');
begin
  if h is not null and h is distinct from old_h then
    update public.profiles set twitter = null where lower(twitter) = lower(h) and id <> new.id and not verified;
    update public.profiles set twitter = h, verified = true where id = new.id;
  end if;
  return new;
end $$;
drop trigger if exists on_auth_user_updated on auth.users;
create trigger on_auth_user_updated after update of raw_user_meta_data on auth.users
  for each row execute function public.sync_twitter_handle();

-- ---------- CURTIDAS / MATCHES / MENSAGENS / DENÚNCIAS ----------------
create table if not exists public.swipes (
  swiper     uuid not null references public.profiles(id) on delete cascade,
  target     uuid not null references public.profiles(id) on delete cascade,
  liked      boolean not null,
  created_at timestamptz not null default now(),
  primary key (swiper, target)
);
create index if not exists swipes_target_idx on public.swipes (target, swiper);

create table if not exists public.matches (
  id         bigint generated always as identity primary key,
  user_a     uuid not null references public.profiles(id) on delete cascade,
  user_b     uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (user_a, user_b),
  check (user_a < user_b)
);

create table if not exists public.messages (
  id         bigint generated always as identity primary key,
  match_id   bigint not null references public.matches(id) on delete cascade,
  sender     uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body       text not null check (char_length(body) between 1 and 1000),  -- só texto
  created_at timestamptz not null default now()
);
create index if not exists messages_match_idx on public.messages (match_id, id);

create table if not exists public.reports (
  id         bigint generated always as identity primary key,
  reporter   uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  reported   uuid not null references public.profiles(id) on delete cascade,
  reason     text check (char_length(reason) <= 500),
  created_at timestamptz not null default now()
);

-- ---------- SEGURANÇA (RLS + permissões por coluna) --------------------
alter table public.profiles enable row level security;
alter table public.swipes   enable row level security;
alter table public.matches  enable row level security;
alter table public.messages enable row level security;
alter table public.reports  enable row level security;

revoke all on public.profiles, public.swipes, public.matches, public.messages, public.reports from anon, authenticated;

-- Perfis: cada um lê e edita SÓ o próprio perfil (e só as colunas permitidas).
-- Os perfis dos outros chegam apenas pelas funções deck() e my_matches(),
-- que devolvem só os campos públicos (sem nº de filiação, data exata de nascimento etc.).
grant select on public.profiles to authenticated;
grant update (name, birth_date, sex, show_me, age_min, age_max, bio, photos,
              filiado, filiacao, porta_voz, consent_at, last_active)
  on public.profiles to authenticated;
drop policy if exists "perfis: ler"   on public.profiles;
drop policy if exists "perfis: ler o meu" on public.profiles;
drop policy if exists "perfis: editar o meu" on public.profiles;
create policy "perfis: ler o meu" on public.profiles for select to authenticated using (id = auth.uid());
create policy "perfis: editar o meu" on public.profiles for update to authenticated
  using (id = auth.uid()) with check (id = auth.uid());

-- Swipes: ninguém lê direto (só pelas funções abaixo) → ninguém descobre quem curtiu quem

-- Matches: só os dois envolvidos veem; qualquer um dos dois pode desfazer
grant select, delete on public.matches to authenticated;
drop policy if exists "matches: meus" on public.matches;
drop policy if exists "matches: desfazer" on public.matches;
create policy "matches: meus" on public.matches for select to authenticated
  using (auth.uid() in (user_a, user_b));
create policy "matches: desfazer" on public.matches for delete to authenticated
  using (auth.uid() in (user_a, user_b));

-- Mensagens: só quem está no match lê e escreve
grant select on public.messages to authenticated;
grant insert (match_id, body) on public.messages to authenticated;
drop policy if exists "mensagens: ler" on public.messages;
drop policy if exists "mensagens: enviar" on public.messages;
create policy "mensagens: ler" on public.messages for select to authenticated
  using (exists (select 1 from public.matches m where m.id = match_id and auth.uid() in (m.user_a, m.user_b)));
create policy "mensagens: enviar" on public.messages for insert to authenticated
  with check (sender = auth.uid()
              and exists (select 1 from public.matches m where m.id = match_id and auth.uid() in (m.user_a, m.user_b)));

-- Denúncias: qualquer um envia; só você (admin) lê pelo painel do Supabase
grant insert (reported, reason) on public.reports to authenticated;
drop policy if exists "denuncias: enviar" on public.reports;
create policy "denuncias: enviar" on public.reports for insert to authenticated
  with check (reporter = auth.uid());

-- ---------- FUNÇÕES QUE O APP CHAMA ----------------------------------
-- Pilha de perfis para deslizar (respeita filtros dos DOIS lados).
-- Devolve só campos públicos. A data de nascimento vem trocada por 1º de janeiro
-- do ano que dá a mesma idade (a idade aparece certa, o aniversário fica escondido).
drop function if exists public.deck(int);
create function public.deck(p_limit int default 30)
returns table (id uuid, twitter text, verified boolean, name text, birth_date date,
               sex text, bio text, photos text[], filiado boolean, porta_voz text)
language sql stable security definer set search_path = public as $$
  select p.id, p.twitter, p.verified, p.name,
         (date_trunc('year', current_date) - make_interval(years => extract(year from age(p.birth_date))::int))::date,
         p.sex, p.bio, p.photos, p.filiado, p.porta_voz
  from public.profiles p
  join public.profiles me on me.id = auth.uid()
  where p.id <> me.id
    and p.consent_at is not null and p.twitter is not null and p.name is not null
    and p.sex is not null and p.birth_date is not null and cardinality(p.photos) >= 1
    and (me.show_me = 'T' or p.sex = me.show_me)
    and (p.show_me  = 'T' or p.show_me = me.sex)
    and extract(year from age(p.birth_date))  between me.age_min and me.age_max
    and extract(year from age(me.birth_date)) between p.age_min  and p.age_max
    and not exists (select 1 from public.swipes s where s.swiper = me.id and s.target = p.id)
    and not exists (select 1 from public.swipes s where s.swiper = p.id and s.target = me.id and not s.liked)
  order by random()
  limit least(greatest(p_limit, 1), 50);
$$;

-- Curtir / não curtir. Devolve o id do match quando dá match, senão null.
create or replace function public.swipe(p_target uuid, p_liked boolean)
returns bigint
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); mid bigint;
begin
  if me is null or p_target = me then raise exception 'Ação inválida.'; end if;
  insert into public.swipes (swiper, target, liked) values (me, p_target, p_liked)
    on conflict (swiper, target) do update set liked = excluded.liked, created_at = now();
  if p_liked and exists (select 1 from public.swipes where swiper = p_target and target = me and liked) then
    insert into public.matches (user_a, user_b) values (least(me, p_target), greatest(me, p_target))
      on conflict (user_a, user_b) do nothing
      returning id into mid;
    if mid is null then
      select id into mid from public.matches where user_a = least(me, p_target) and user_b = greatest(me, p_target);
    end if;
  end if;
  return mid;
end $$;

-- Lista de matches com a última mensagem de cada conversa (só campos públicos do outro)
create or replace function public.my_matches()
returns table (match_id bigint, created_at timestamptz, other jsonb,
               last_body text, last_at timestamptz, last_sender uuid)
language sql stable security definer set search_path = public as $$
  select m.id, m.created_at,
         jsonb_build_object('id', p.id, 'twitter', p.twitter, 'verified', p.verified, 'name', p.name,
           'birth_date', (date_trunc('year', current_date) - make_interval(years => extract(year from age(p.birth_date))::int))::date,
           'sex', p.sex, 'bio', p.bio, 'photos', p.photos, 'filiado', p.filiado, 'porta_voz', p.porta_voz),
         lm.body, lm.created_at, lm.sender
  from public.matches m
  join public.profiles p on p.id = case when m.user_a = auth.uid() then m.user_b else m.user_a end
  left join lateral (
    select body, created_at, sender from public.messages
    where match_id = m.id order by id desc limit 1
  ) lm on true
  where auth.uid() in (m.user_a, m.user_b)
  order by coalesce(lm.created_at, m.created_at) desc;
$$;

-- Só no modo "anonimo": a pessoa digita o próprio @ (fica marcado como NÃO verificado)
create or replace function public.claim_handle(p_handle text)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Não autenticado.'; end if;
  if exists (select 1 from public.profiles where id = auth.uid() and verified) then
    raise exception 'Seu @ vem do login com o X e não pode ser trocado aqui.';
  end if;
  if p_handle !~ '^[A-Za-z0-9_]{1,15}$' then raise exception '@ inválido.'; end if;
  if exists (select 1 from public.profiles where lower(twitter) = lower(p_handle) and id <> auth.uid()) then
    raise exception 'Esse @ já está em uso.';
  end if;
  update public.profiles set twitter = p_handle, verified = false where id = auth.uid();
end $$;

-- Excluir a própria conta (apaga perfil, curtidas, matches e mensagens)
create or replace function public.delete_me()
returns void
language plpgsql security definer set search_path = public, auth as $$
begin
  delete from auth.users where id = auth.uid();
end $$;

revoke execute on function public.deck(int), public.swipe(uuid, boolean), public.my_matches(),
  public.claim_handle(text), public.delete_me() from public, anon;
grant execute on function public.deck(int), public.swipe(uuid, boolean), public.my_matches(),
  public.claim_handle(text), public.delete_me() to authenticated;

-- ---------- TEMPO REAL (chat e avisos de match) ------------------------
do $$ begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.matches;
exception when duplicate_object then null; end $$;

-- ---------- FOTOS (Storage) ------------------------------------------
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('fotos', 'fotos', true, 2097152, array['image/jpeg','image/png','image/webp'])
on conflict (id) do update set public = true, file_size_limit = 2097152,
  allowed_mime_types = array['image/jpeg','image/png','image/webp'];

drop policy if exists "fotos: enviar na minha pasta" on storage.objects;
drop policy if exists "fotos: ver as minhas" on storage.objects;
drop policy if exists "fotos: apagar as minhas" on storage.objects;
create policy "fotos: enviar na minha pasta" on storage.objects for insert to authenticated
  with check (bucket_id = 'fotos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "fotos: ver as minhas" on storage.objects for select to authenticated
  using (bucket_id = 'fotos' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "fotos: apagar as minhas" on storage.objects for delete to authenticated
  using (bucket_id = 'fotos' and (storage.foldername(name))[1] = auth.uid()::text);
