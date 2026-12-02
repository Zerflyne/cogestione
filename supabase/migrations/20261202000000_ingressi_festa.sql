-- Registro degli ingressi a una festa (pagina nascosta /ingresso/).
-- Niente account: chi sta all'ingresso sblocca la pagina con un PIN e riceve un gettone
-- di postazione. Le tabelle non sono leggibili da nessuno direttamente: tutto passa da
-- funzioni che controllano il gettone. Ogni mattina alle 6 (ora italiana) si cancella tutto.
--
-- Il PIN non sta in questo file. Si imposta (o si cambia) dal SQL editor con:
--   select public.festa_imposta_pin('123456');

create table public.festa_config (
  id        int primary key default 1 check (id = 1),
  pin_hash  text not null
);

create table public.festa_postazioni (
  gettone   uuid primary key default gen_random_uuid(),
  creata    timestamptz not null default now()
);

create table public.festa_tentativi (
  quando    timestamptz not null default now()
);

create table public.festa_persone (
  id            uuid primary key default gen_random_uuid(),
  tipo          text not null check (tipo in ('interno', 'esterno')),
  nome          text not null check (length(btrim(nome)) between 1 and 60),
  cognome       text not null check (length(btrim(cognome)) between 1 and 60),
  classe        text not null default '' check (length(classe) <= 10),
  accompagna    uuid references public.festa_persone (id) on delete cascade,
  entrato       timestamptz not null default now(),
  uscito        timestamptz,
  check ((tipo = 'interno' and accompagna is null) or (tipo = 'esterno' and accompagna is not null))
);
-- Un solo esterno per ogni interno.
create unique index festa_un_ospite on public.festa_persone (accompagna) where accompagna is not null;

alter table public.festa_config     enable row level security;
alter table public.festa_postazioni enable row level security;
alter table public.festa_tentativi  enable row level security;
alter table public.festa_persone    enable row level security;
-- Nessuna policy: anon e authenticated non vedono niente direttamente.
revoke all on public.festa_config, public.festa_postazioni, public.festa_tentativi, public.festa_persone from anon, authenticated;

create or replace function public.festa_imposta_pin(p text) returns void
language sql security definer set search_path = public, extensions as $$
  insert into public.festa_config (id, pin_hash) values (1, extensions.crypt(p, extensions.gen_salt('bf', 8)))
  on conflict (id) do update set pin_hash = excluded.pin_hash;
  delete from public.festa_postazioni where true;
$$;
revoke all on function public.festa_imposta_pin(text) from public, anon, authenticated;

-- Sblocca una postazione. Dopo 30 PIN sbagliati in 10 minuti blocca i nuovi sblocchi
-- (le postazioni già sbloccate continuano a funzionare).
create or replace function public.festa_sblocca(p text) returns uuid
language plpgsql security definer set search_path = public, extensions as $$
declare
  h text;
  g uuid;
begin
  if (select count(*) from public.festa_tentativi where quando > now() - interval '10 minutes') >= 30 then
    raise exception 'Troppi tentativi sbagliati: riprova tra qualche minuto.';
  end if;
  select pin_hash into h from public.festa_config where id = 1;
  if h is null or extensions.crypt(coalesce(p, ''), h) <> h then
    insert into public.festa_tentativi default values;
    return null;
  end if;
  insert into public.festa_postazioni default values returning gettone into g;
  return g;
end $$;

create or replace function public.festa_controlla(g uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if g is null or not exists (select 1 from public.festa_postazioni where gettone = g) then
    raise exception 'PIN_SCADUTO';
  end if;
end $$;
revoke all on function public.festa_controlla(uuid) from public, anon, authenticated;

create or replace function public.festa_elenco(g uuid) returns setof public.festa_persone
language plpgsql security definer set search_path = public as $$
begin
  perform public.festa_controlla(g);
  return query select * from public.festa_persone order by entrato desc;
end $$;

create or replace function public.festa_aggiungi(g uuid, p_nome text, p_cognome text, p_classe text, p_accompagna uuid)
returns public.festa_persone
language plpgsql security definer set search_path = public as $$
declare
  r public.festa_persone;
begin
  perform public.festa_controlla(g);
  if p_accompagna is null then
    if exists (select 1 from public.festa_persone where tipo = 'interno'
               and lower(btrim(nome)) = lower(btrim(p_nome)) and lower(btrim(cognome)) = lower(btrim(p_cognome))
               and upper(btrim(classe)) = upper(btrim(coalesce(p_classe, '')))) then
      raise exception 'Questa persona è già registrata: cercala nell''elenco.';
    end if;
    insert into public.festa_persone (tipo, nome, cognome, classe)
    values ('interno', btrim(p_nome), btrim(p_cognome), upper(btrim(coalesce(p_classe, ''))))
    returning * into r;
  else
    if not exists (select 1 from public.festa_persone where id = p_accompagna and tipo = 'interno') then
      raise exception 'L''interno a cui collegare l''ospite non esiste.';
    end if;
    if exists (select 1 from public.festa_persone where accompagna = p_accompagna) then
      raise exception 'Questo interno ha già un ospite.';
    end if;
    insert into public.festa_persone (tipo, nome, cognome, accompagna)
    values ('esterno', btrim(p_nome), btrim(p_cognome), p_accompagna)
    returning * into r;
  end if;
  return r;
end $$;

-- dentro = false segna l'uscita, true il rientro.
create or replace function public.festa_segna(g uuid, p_id uuid, dentro boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public.festa_controlla(g);
  update public.festa_persone set uscito = case when dentro then null else now() end where id = p_id;
end $$;

create or replace function public.festa_elimina(g uuid, p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public.festa_controlla(g);
  delete from public.festa_persone where id = p_id;
end $$;

create or replace function public.festa_svuota(g uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform public.festa_controlla(g);
  delete from public.festa_persone where true;
end $$;

grant execute on function public.festa_sblocca(text) to anon, authenticated;
grant execute on function public.festa_elenco(uuid) to anon, authenticated;
grant execute on function public.festa_aggiungi(uuid, text, text, text, uuid) to anon, authenticated;
grant execute on function public.festa_segna(uuid, uuid, boolean) to anon, authenticated;
grant execute on function public.festa_elimina(uuid, uuid) to anon, authenticated;
grant execute on function public.festa_svuota(uuid) to anon, authenticated;

-- Cancellazione automatica: ogni giorno alle 05:00 UTC (06:00 in Italia d'inverno)
-- spariscono persone, postazioni sbloccate e tentativi.
create extension if not exists pg_cron;
select cron.schedule('festa-pulizia', '0 5 * * *', $$
  delete from public.festa_persone where true;
  delete from public.festa_postazioni where true;
  delete from public.festa_tentativi where true;
$$);
