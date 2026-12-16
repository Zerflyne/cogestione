-- Votazione delle grafiche delle felpe d'istituto (pagina pubblica /felpe/).
--
-- Niente accesso: chi apre il link vota e basta. Per non far votare due volte la stessa
-- persona il voto è legato a tre cose, controllate qui sul server:
--   1. dispositivo: un codice casuale che il telefono conserva in tre posti
--      (localStorage, cookie, IndexedDB). Ricaricare, chiudere il browser o cancellarne
--      solo uno non basta per votare di nuovo.
--   2. impronta + rete: un riassunto (hash) delle caratteristiche stabili del telefono
--      (modello di schermo, sistema, lingua, fuso, scheda grafica...) insieme alla rete
--      da cui arriva il voto. Ferma chi riprova in navigazione privata o con un altro
--      browser sullo stesso telefono e sulla stessa rete.
--   3. limite per rete: al massimo 60 voti ogni 10 minuti dalla stessa rete, contro chi
--      prova a votare in automatico con uno script.
-- Nessun dato personale: l'indirizzo IP non si salva mai, si salva solo un hash con un
-- "sale" segreto. Alla chiusura si può cancellare il sale (felpe_chiudi) e i voti restano
-- anonimi per sempre.
--
-- Questa migrazione toglie anche il registro degli ingressi alla festa (/ingresso/),
-- che non serve più.

-- ── Via il registro della festa ───────────────────────────────────────────────────────
do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    execute $q$select cron.unschedule(jobid) from cron.job where jobname = 'festa-pulizia'$q$;
  end if;
end $$;
drop function if exists public.festa_imposta_pin(text);
drop function if exists public.festa_sblocca(text);
drop function if exists public.festa_controlla(uuid);
drop function if exists public.festa_elenco(uuid);
drop function if exists public.festa_aggiungi(uuid, text, text, text, uuid);
drop function if exists public.festa_segna(uuid, uuid, boolean);
drop function if exists public.festa_elimina(uuid, uuid);
drop function if exists public.festa_svuota(uuid);
drop table if exists public.festa_persone, public.festa_tentativi, public.festa_postazioni, public.festa_config;

-- ── Votazione felpe ───────────────────────────────────────────────────────────────────
create table public.felpe_config (
  id                  int primary key default 1 check (id = 1),
  aperta              boolean not null default true,
  chiusura            timestamptz,                -- facoltativa: dopo quest'ora non si vota più
  risultati_pubblici  boolean not null default false,
  sale                text                        -- null = votazione chiusa per sempre
);
insert into public.felpe_config (id, sale) values (1, encode(extensions.gen_random_bytes(24), 'hex'));

create table public.felpe_grafiche (
  codice  text primary key,
  nome    text not null,
  ordine  int not null default 0
);
insert into public.felpe_grafiche (codice, nome, ordine) values
  ('atlante-astronave',  'Atlante e l’astronave', 1),
  ('atlante-vitruviano', 'Atlante vitruviano',    2),
  ('lumaca-barometro',   'Lumaca e barometro',    3),
  ('ricchi-e-morti',     'Ricchi e morti',        4),
  ('sirena',             'Sirena',                5),
  ('torricelli-urlo',    'L’urlo di Torricelli',  6);

create table public.felpe_voti (
  id           bigint generated always as identity primary key,
  grafica      text not null references public.felpe_grafiche (codice),
  colore       text not null check (colore in ('bianco', 'nero')),
  dispositivo  uuid not null unique,
  impronta     text not null check (length(impronta) between 16 and 128),
  rete         text not null,
  creato       timestamptz not null default now()
);
create unique index felpe_voti_impronta_rete on public.felpe_voti (impronta, rete);
create index felpe_voti_rete_creato on public.felpe_voti (rete, creato);

alter table public.felpe_config   enable row level security;
alter table public.felpe_grafiche enable row level security;
alter table public.felpe_voti     enable row level security;
-- Nessuna policy: si passa solo dalle funzioni qui sotto.
revoke all on public.felpe_config, public.felpe_grafiche, public.felpe_voti from anon, authenticated;

-- La rete da cui arriva la richiesta, già passata nell'hash con il sale.
-- cf-connecting-ip lo scrive Cloudflare (davanti a Supabase) e non si può falsificare.
create or replace function public.felpe_rete() returns text
language plpgsql stable security definer set search_path = public, extensions as $$
declare
  h   json := coalesce(nullif(current_setting('request.headers', true), ''), '{}')::json;
  ip  text := coalesce(h ->> 'cf-connecting-ip',
                       btrim(split_part(h ->> 'x-forwarded-for', ',', 1)),
                       h ->> 'x-real-ip', 'sconosciuta');
  s   text := (select sale from public.felpe_config where id = 1);
begin
  -- IPv6: conta la rete di casa o del telefono (/64), non il singolo indirizzo, che cambia spesso.
  if position(':' in ip) > 0 then
    ip := array_to_string((string_to_array(ip, ':'))[1:4], ':');
  end if;
  return encode(extensions.digest(coalesce(s, '') || '|' || ip, 'sha256'), 'hex');
end $$;
revoke all on function public.felpe_rete() from public, anon, authenticated;

-- Stato per la pagina: grafiche, se si può votare, se questo telefono ha già votato,
-- e i risultati quando sono pubblici.
create or replace function public.felpe_stato(p_dispositivo uuid, p_impronta text) returns json
language plpgsql stable security definer set search_path = public as $$
declare
  c  public.felpe_config;
  v  public.felpe_voti;
  da_qui boolean := false;
begin
  select * into c from public.felpe_config where id = 1;
  select * into v from public.felpe_voti where dispositivo = p_dispositivo;
  if v.id is null and p_impronta is not null then
    da_qui := exists (select 1 from public.felpe_voti where impronta = p_impronta and rete = public.felpe_rete());
  end if;
  return json_build_object(
    'aperta', c.aperta and c.sale is not null and (c.chiusura is null or now() < c.chiusura),
    'chiusura', c.chiusura,
    'grafiche', (select json_agg(json_build_object('codice', codice, 'nome', nome) order by ordine) from public.felpe_grafiche),
    -- Il voto si mostra solo a chi l'ha dato da questo stesso dispositivo.
    'mio_voto', case when v.id is null then null else json_build_object('grafica', v.grafica, 'colore', v.colore, 'quando', v.creato) end,
    'votato_da_qui', da_qui,
    'risultati', case when c.risultati_pubblici then public.felpe_conteggi() else null end
  );
end $$;

create or replace function public.felpe_conteggi() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'totale', (select count(*) from public.felpe_voti),
    'grafiche', (select json_agg(json_build_object(
        'codice', g.codice, 'nome', g.nome,
        'bianco', (select count(*) from public.felpe_voti v where v.grafica = g.codice and v.colore = 'bianco'),
        'nero',   (select count(*) from public.felpe_voti v where v.grafica = g.codice and v.colore = 'nero')
      ) order by g.ordine) from public.felpe_grafiche g)
  )
$$;
revoke all on function public.felpe_conteggi() from public, anon, authenticated;

create or replace function public.felpe_vota(p_dispositivo uuid, p_impronta text, p_grafica text, p_colore text) returns json
language plpgsql volatile security definer set search_path = public as $$
declare
  c  public.felpe_config;
  r  text := public.felpe_rete();
  v  public.felpe_voti;
begin
  select * into c from public.felpe_config where id = 1;
  if not (c.aperta and c.sale is not null and (c.chiusura is null or now() < c.chiusura)) then
    raise exception 'chiusa' using hint = 'La votazione è chiusa.';
  end if;
  if p_dispositivo is null or p_impronta is null or length(p_impronta) not between 16 and 128 then
    raise exception 'richiesta' using hint = 'Richiesta non valida.';
  end if;
  if not exists (select 1 from public.felpe_grafiche where codice = p_grafica) or p_colore not in ('bianco', 'nero') then
    raise exception 'scelta' using hint = 'Scelta non valida.';
  end if;

  select * into v from public.felpe_voti where dispositivo = p_dispositivo;
  if v.id is not null then
    raise exception 'gia_votato' using hint = 'Hai già votato da questo telefono.';
  end if;
  if exists (select 1 from public.felpe_voti where impronta = p_impronta and rete = r) then
    raise exception 'gia_votato_da_qui' using hint = 'Da questo telefono e da questa rete si è già votato.';
  end if;
  if (select count(*) from public.felpe_voti where rete = r and creato > now() - interval '10 minutes') >= 60 then
    raise exception 'troppi' using hint = 'Troppi voti da questa rete. Riprova tra qualche minuto.';
  end if;

  insert into public.felpe_voti (grafica, colore, dispositivo, impronta, rete)
  values (p_grafica, p_colore, p_dispositivo, p_impronta, r)
  returning * into v;
  return json_build_object('grafica', v.grafica, 'colore', v.colore, 'quando', v.creato);
exception when unique_violation then
  raise exception 'gia_votato' using hint = 'Hai già votato da questo telefono.';
end $$;

-- Per i rappresentanti d'istituto (accesso con Google sulla cogestione): risultati e
-- un indizio sui tentativi di voto doppio (stesso telefono da reti diverse).
create or replace function public.felpe_risultati() returns json
language plpgsql stable security definer set search_path = public as $$
declare
  c public.felpe_config;
begin
  select * into c from public.felpe_config where id = 1;
  if not public.privilegiato() then
    raise exception 'Solo i rappresentanti d''istituto vedono i risultati.';
  end if;
  return json_build_object(
    'conteggi', public.felpe_conteggi(),
    'aperta', c.aperta and c.sale is not null and (c.chiusura is null or now() < c.chiusura),
    'chiusa_per_sempre', c.sale is null,
    'chiusura', c.chiusura,
    'risultati_pubblici', c.risultati_pubblici,
    'stessa_impronta_altre_reti', (select coalesce(sum(n - 1), 0) from (
        select count(*) n from public.felpe_voti group by impronta having count(*) > 1) x),
    'ultime_24_ore', (select count(*) from public.felpe_voti where creato > now() - interval '24 hours')
  );
end $$;

create or replace function public.felpe_imposta(p_aperta boolean, p_risultati_pubblici boolean, p_chiusura timestamptz) returns void
language plpgsql volatile security definer set search_path = public as $$
begin
  if not public.privilegiato() then
    raise exception 'Solo i rappresentanti d''istituto possono cambiare la votazione.';
  end if;
  update public.felpe_config
     set aperta = p_aperta, risultati_pubblici = p_risultati_pubblici, chiusura = p_chiusura
   where id = 1;
end $$;

-- Chiusura definitiva: si butta il sale, così nessuno potrà più collegare un voto a una rete.
create or replace function public.felpe_chiudi() returns void
language plpgsql volatile security definer set search_path = public as $$
begin
  if not public.privilegiato() then
    raise exception 'Solo i rappresentanti d''istituto possono chiudere la votazione.';
  end if;
  update public.felpe_config set aperta = false, sale = null where id = 1;
  update public.felpe_voti set rete = 'cancellata-' || id where true;
end $$;

revoke all on function public.felpe_stato(uuid, text), public.felpe_vota(uuid, text, text, text),
  public.felpe_risultati(), public.felpe_imposta(boolean, boolean, timestamptz), public.felpe_chiudi() from public, anon, authenticated;
grant execute on function public.felpe_stato(uuid, text) to anon, authenticated;
grant execute on function public.felpe_vota(uuid, text, text, text) to anon, authenticated;
grant execute on function public.felpe_risultati() to authenticated;
grant execute on function public.felpe_imposta(boolean, boolean, timestamptz) to authenticated;
grant execute on function public.felpe_chiudi() to authenticated;
