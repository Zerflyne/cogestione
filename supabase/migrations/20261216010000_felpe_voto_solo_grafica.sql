-- Si vota la grafica, non il colore: votare una grafica vale sia per la felpa bianca sia per la nera.
-- Il colore nella pagina serve solo a guardare. I voti già dati restano validi (il colore salvato
-- viene semplicemente ignorato).

alter table public.felpe_voti alter column colore drop not null;


create or replace function public.felpe_vota(p_dispositivo uuid, p_impronta text, p_grafica text) returns json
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
  if not exists (select 1 from public.felpe_grafiche where codice = p_grafica) then
    raise exception 'scelta' using hint = 'Scelta non valida.';
  end if;
  if exists (select 1 from public.felpe_voti where dispositivo = p_dispositivo) then
    raise exception 'gia_votato' using hint = 'Hai già votato da questo telefono.';
  end if;
  if exists (select 1 from public.felpe_voti where impronta = p_impronta and rete = r) then
    raise exception 'gia_votato_da_qui' using hint = 'Da questo telefono e da questa rete si è già votato.';
  end if;
  if (select count(*) from public.felpe_voti where rete = r and creato > now() - interval '10 minutes') >= 60 then
    raise exception 'troppi' using hint = 'Troppi voti da questa rete. Riprova tra qualche minuto.';
  end if;

  insert into public.felpe_voti (grafica, dispositivo, impronta, rete)
  values (p_grafica, p_dispositivo, p_impronta, r)
  returning * into v;
  return json_build_object('grafica', v.grafica, 'quando', v.creato);
exception when unique_violation then
  raise exception 'gia_votato' using hint = 'Hai già votato da questo telefono.';
end $$;

create or replace function public.felpe_conteggi() returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'totale', (select count(*) from public.felpe_voti),
    'grafiche', (select json_agg(json_build_object(
        'codice', g.codice, 'nome', g.nome,
        'voti', (select count(*) from public.felpe_voti v where v.grafica = g.codice)
      ) order by g.ordine) from public.felpe_grafiche g)
  )
$$;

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
    'mio_voto', case when v.id is null then null else json_build_object('grafica', v.grafica, 'quando', v.creato) end,
    'votato_da_qui', da_qui,
    'risultati', case when c.risultati_pubblici then public.felpe_conteggi() else null end
  );
end $$;

revoke all on function public.felpe_vota(uuid, text, text) from public, anon, authenticated;
grant execute on function public.felpe_vota(uuid, text, text) to anon, authenticated;
revoke all on function public.felpe_conteggi() from public, anon, authenticated;

-- La versione vecchia (con il colore) resta solo per chi ha la pagina aperta mentre si aggiorna il sito:
-- ignora il colore e passa alla nuova.
create or replace function public.felpe_vota(p_dispositivo uuid, p_impronta text, p_grafica text, p_colore text) returns json
language sql volatile security definer set search_path = public as $$
  select public.felpe_vota(p_dispositivo, p_impronta, p_grafica)
$$;
