-- Conserva la città del noleggio usata dal meteo nella sincronizzazione Supabase.
alter table public.noleggi add column if not exists citta text;

create or replace function public.ergo_read_data(p_token text)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare u public.utenti_autorizzati; result json;
begin
  u:=public.ergo_require_session(p_token,null);
  select json_build_object(
    'products',case when u.ruolo=any(array['Amministratore','Amministratore Scardaci','Magazzino','Magazzino2']) then coalesce((select json_agg(p order by p.nome) from (select id,qr_token,codice,nome,categoria,quantita,quantita_iniziale,quantita_minima,posizione,costo_noleggio,fornitore,costo_acquisto,prezzo_iniziale,note,foto_path,scheda_materiale,scheda_colore,scheda_dimensione,scheda_note,created_at,updated_at from public.prodotti_noleggio) p),'[]'::json) else '[]'::json end,
    'rentals',case when u.ruolo=any(array['Amministratore','Amministratore Scardaci','Magazzino','Magazzino2']) then coalesce((select json_agg(n order by n.inizio) from (select id,client_id,titolo,inizio,fine,stato,location,citta,referente,telefono,note,bolla,ddt,vario,bolla_url,ddt_url,vario_url,bolla_path,ddt_path,vario_path,bolla_mime,ddt_mime,vario_mime from public.noleggi) n),'[]'::json) else '[]'::json end,
    'events',coalesce((select json_agg(e order by e.data,e.id) from (select id,client_id,nome_evento,data,data_display,location,citta,ospiti,bambini,staff,note_tutti,allegati_tutti,note_sala,allegati_sala,note_cucina,allegati_cucina,note_magazzino,allegati_magazzino,allegati_privati,lista_attrezzature,note_storico_tutti,note_storico_sala,note_storico_cucina,note_storico_magazzino,note_storico_admin,created_at,updated_at from public.eventi_catering) e),'[]'::json)
  ) into result;
  return result;
end;
$function$;

create or replace function public.ergo_sync_rentals(p_token text, p_rows jsonb)
returns json
language plpgsql
security definer
set search_path to 'public'
as $function$
declare r jsonb; n integer:=0; hit bigint; u public.utenti_autorizzati;
begin
  u:=public.ergo_require_session(p_token,array['Amministratore','Amministratore Scardaci','Magazzino','Magazzino2']);
  for r in select value from jsonb_array_elements(coalesce(p_rows,'[]'::jsonb)) loop
    select id into hit from public.noleggi where (client_id is not null and client_id=r->>'client_id') or (client_id is null and titolo=r->>'titolo' and inizio=(r->>'inizio')::timestamptz) order by id limit 1;
    if hit is null then
      insert into public.noleggi(client_id,titolo,inizio,fine,stato,location,citta,referente,telefono,note,bolla,ddt,vario,bolla_url,ddt_url,vario_url,bolla_path,ddt_path,vario_path,bolla_mime,ddt_mime,vario_mime)
      values(coalesce(r->>'client_id','n-'||md5((r->>'titolo')||'|'||(r->>'inizio'))),r->>'titolo',(r->>'inizio')::timestamptz,(r->>'fine')::timestamptz,coalesce(r->>'stato','confermato'),r->>'location',r->>'citta',r->>'referente',r->>'telefono',r->>'note',r->>'bolla',r->>'ddt',r->>'vario',nullif(r->>'bolla_url',''),nullif(r->>'ddt_url',''),nullif(r->>'vario_url',''),nullif(r->>'bolla_path',''),nullif(r->>'ddt_path',''),nullif(r->>'vario_path',''),nullif(r->>'bolla_mime',''),nullif(r->>'ddt_mime',''),nullif(r->>'vario_mime',''));
    else
      update public.noleggi set client_id=coalesce(client_id,r->>'client_id'),titolo=r->>'titolo',inizio=(r->>'inizio')::timestamptz,fine=(r->>'fine')::timestamptz,stato=coalesce(r->>'stato','confermato'),location=r->>'location',citta=r->>'citta',referente=r->>'referente',telefono=r->>'telefono',note=r->>'note',bolla=r->>'bolla',ddt=r->>'ddt',vario=r->>'vario',bolla_url=nullif(r->>'bolla_url',''),ddt_url=nullif(r->>'ddt_url',''),vario_url=nullif(r->>'vario_url',''),bolla_path=nullif(r->>'bolla_path',''),ddt_path=nullif(r->>'ddt_path',''),vario_path=nullif(r->>'vario_path',''),bolla_mime=nullif(r->>'bolla_mime',''),ddt_mime=nullif(r->>'ddt_mime',''),vario_mime=nullif(r->>'vario_mime','') where id=hit;
    end if;
    n:=n+1;
  end loop;
  return json_build_object('ok',true,'count',n);
end;
$function$;
