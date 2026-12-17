-- La votazione delle felpe si chiude da sola alla fine del 7 gennaio 2027 (ora italiana).
-- Da quel momento i risultati diventano pubblici da soli: la pagina /votazioni/ e /felpe/ li mostrano.
-- Prima della chiusura restano visibili solo ai rappresentanti (/felpe/#risultati), salvo che
-- risultati_pubblici venga messo a true a mano.
--
-- Per spostare la chiusura: update public.felpe_config set chiusura = '2027-01-07 14:00 Europe/Rome';
-- (e aggiorna anche `chiusura` in src/sito/contenuti.js, che decide il testo del pop-up in homepage).

update public.felpe_config
   set chiusura = timestamptz '2027-01-08 00:00:00 Europe/Rome'
 where id = 1;

create or replace function public.felpe_stato(p_dispositivo uuid, p_impronta text) returns json
language plpgsql stable security definer set search_path = public as $$
declare
  c  public.felpe_config;
  v  public.felpe_voti;
  da_qui boolean := false;
  finita boolean;
begin
  select * into c from public.felpe_config where id = 1;
  finita := c.chiusura is not null and now() >= c.chiusura;
  if p_dispositivo is not null then
    select * into v from public.felpe_voti where dispositivo = p_dispositivo;
  end if;
  if v.id is null and p_impronta is not null then
    da_qui := exists (select 1 from public.felpe_voti where impronta = p_impronta and rete = public.felpe_rete());
  end if;
  return json_build_object(
    'aperta', c.aperta and c.sale is not null and not finita,
    'chiusura', c.chiusura,
    'grafiche', (select json_agg(json_build_object('codice', codice, 'nome', nome) order by ordine) from public.felpe_grafiche),
    'mio_voto', case when v.id is null then null else json_build_object('grafica', v.grafica, 'quando', v.creato) end,
    'votato_da_qui', da_qui,
    'risultati', case when c.risultati_pubblici or finita then public.felpe_conteggi() else null end
  );
end $$;
