-- Limite de 3 fotos por conta (rodar quando o banco voltar a responder).
-- 1) Lista os arquivos que vão sobrar (fotos 4 a 6 de quem tem mais de 3) — para apagar no Storage depois.
select p.id, unnest(p.photos[4:]) as foto_extra from public.profiles p where cardinality(p.photos) > 3;

-- 2) Mantém só as 3 primeiras fotos de cada perfil.
update public.profiles set photos = photos[1:3] where cardinality(photos) > 3;

-- 3) Trava no banco: ninguém consegue salvar mais de 3.
alter table public.profiles drop constraint if exists profiles_photos_check;
alter table public.profiles add constraint profiles_photos_check check (cardinality(photos) <= 3);
