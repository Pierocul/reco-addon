-- RECO: vincular juegos con la cuenta de la web.
--
-- Se corre una vez en el SQL Editor de Supabase. No toca ninguna tabla que ya
-- exista: crea tres nuevas y ocho funciones. Se puede volver a correr.
--
-- Como funciona, en corto:
--   1. El juego pide un codigo (reco_pedir_codigo). Recibe el codigo, que se
--      muestra, y un secreto, que no se muestra nunca.
--   2. La persona abre reco-test.vercel.app/?vincular=CODIGO, inicia sesion con
--      Google y la web reclama el codigo (reco_vincular).
--   3. El juego pregunta cada pocos segundos con codigo y secreto
--      (reco_consultar). Cuando el codigo esta reclamado y la cuenta tiene un
--      test, recibe una llave del equipo y el perfil. El codigo se borra.
--   4. Con la llave, el juego refresca el perfil (reco_perfil), manda el resumen
--      de cada sesion (reco_registrar_sesion) o se desconecta (reco_desvincular).
--
-- Las tablas tienen RLS sin politicas: nadie las lee ni escribe directo. Solo
-- las funciones, que son "security definer", y cada una devuelve lo justo.
--
-- Privacidad: el juego recibe el arquetipo, la familia, los ejes y los
-- satelites. Nunca el nombre, el correo, el id de la cuenta ni las respuestas
-- del test: quien hizo el juego no sabe quien lo juega. Las sesiones quedan
-- en reco_sesiones, que solo lee RECO. La persona puede desconectar sus
-- juegos y borrar lo anotado desde la web (reco_mis_juegos, reco_desconectar_juegos).

create extension if not exists pgcrypto with schema extensions;

create table if not exists public.reco_vinculos (
  codigo   text primary key,
  secreto  text not null,
  juego    text not null default '',
  user_id  uuid references auth.users(id) on delete cascade,
  creado   timestamptz not null default now()
);

create table if not exists public.reco_dispositivos (
  llave    text primary key,
  user_id  uuid not null references auth.users(id) on delete cascade,
  juego    text not null default '',
  creado   timestamptz not null default now(),
  usado    timestamptz not null default now()
);

create table if not exists public.reco_sesiones (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid references auth.users(id) on delete cascade,
  juego           text not null default '',
  archetype_code  text,
  resumen         jsonb not null,
  creado          timestamptz not null default now()
);

alter table public.reco_vinculos     enable row level security;
alter table public.reco_dispositivos enable row level security;
alter table public.reco_sesiones     enable row level security;


-- El ultimo test de una cuenta, con los nombres que usa el juego. Interna: no
-- se puede llamar desde afuera.
create or replace function public.reco_ultimo_resultado(p_user uuid)
returns json language sql stable security definer set search_path = public as $$
  select json_build_object(
    'codigo',    r.archetype_code,
    'familia',   r.family,
    'ejes',      r.scores -> 'pct',
    'satelites', r.scores -> 'satellites',
    'fecha',     r.created_at)
  from public.user_results r
  where r.user_id = p_user
  order by r.created_at desc
  limit 1
$$;

-- Hasta la version 0.1 el juego recibia el primer nombre de la cuenta. Ya no.
drop function if exists public.reco_primer_nombre(uuid);

revoke all on function public.reco_ultimo_resultado(uuid) from public, anon, authenticated;


-- 1. El juego pide un codigo. Seis letras sin las que se confunden (0, O, 1, I).
create or replace function public.reco_pedir_codigo(p_juego text)
returns json language plpgsql volatile security definer set search_path = public, extensions as $$
declare
  alfabeto  text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  v_codigo  text;
  v_secreto text;
begin
  delete from public.reco_vinculos where creado < now() - interval '15 minutes';
  loop
    v_codigo := '';
    for i in 1..6 loop
      v_codigo := v_codigo || substr(alfabeto, 1 + get_byte(gen_random_bytes(1), 0) % 32, 1);
    end loop;
    exit when not exists (select 1 from public.reco_vinculos where codigo = v_codigo);
  end loop;
  v_secreto := encode(gen_random_bytes(24), 'hex');
  insert into public.reco_vinculos (codigo, secreto, juego)
    values (v_codigo, v_secreto, left(coalesce(p_juego, ''), 60));
  return json_build_object('estado', 'listo', 'codigo', v_codigo, 'secreto', v_secreto);
end $$;


-- 2. La web, con la sesion iniciada, reclama el codigo para su cuenta.
create or replace function public.reco_vincular(p_codigo text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare
  v_filas int;
begin
  if auth.uid() is null then
    return json_build_object('ok', false, 'motivo', 'sin_sesion');
  end if;
  update public.reco_vinculos set user_id = auth.uid()
   where codigo = upper(trim(p_codigo))
     and user_id is null
     and creado > now() - interval '15 minutes';
  get diagnostics v_filas = row_count;
  return json_build_object(
    'ok',         v_filas = 1,
    'motivo',     case when v_filas = 1 then '' else 'codigo_invalido' end,
    'tiene_test', exists (select 1 from public.user_results where user_id = auth.uid()));
end $$;


-- 3. El juego pregunta si ya reclamaron su codigo.
create or replace function public.reco_consultar(p_codigo text, p_secreto text)
returns json language plpgsql volatile security definer set search_path = public, extensions as $$
declare
  v_vinculo   public.reco_vinculos;
  v_resultado json;
  v_llave     text;
begin
  select * into v_vinculo from public.reco_vinculos
   where codigo = upper(trim(p_codigo)) and secreto = p_secreto
     and creado > now() - interval '15 minutes';
  if not found then
    return json_build_object('estado', 'vencido');
  end if;
  if v_vinculo.user_id is null then
    return json_build_object('estado', 'esperando');
  end if;
  v_resultado := public.reco_ultimo_resultado(v_vinculo.user_id);
  if v_resultado is null then
    return json_build_object('estado', 'sin_test');
  end if;
  v_llave := encode(gen_random_bytes(32), 'hex');
  insert into public.reco_dispositivos (llave, user_id, juego)
    values (v_llave, v_vinculo.user_id, v_vinculo.juego);
  delete from public.reco_vinculos where codigo = v_vinculo.codigo;
  return json_build_object(
    'estado', 'listo',
    'llave',  v_llave,
    'perfil', v_resultado);
end $$;


-- 4. El juego, ya vinculado, pide el perfil de nuevo (por si repitio el test).
create or replace function public.reco_perfil(p_llave text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare
  v_user uuid;
begin
  update public.reco_dispositivos set usado = now()
   where llave = p_llave returning user_id into v_user;
  if v_user is null then
    return json_build_object('estado', 'sin_vinculo');
  end if;
  return json_build_object(
    'estado', 'listo',
    'perfil', public.reco_ultimo_resultado(v_user));
end $$;


create or replace function public.reco_desvincular(p_llave text)
returns json language sql volatile security definer set search_path = public as $$
  with borrado as (delete from public.reco_dispositivos where llave = p_llave returning 1)
  select json_build_object('estado', 'listo')
$$;


-- 5. El resumen de una sesion de juego, para cruzarlo con el arquetipo.
create or replace function public.reco_registrar_sesion(p_llave text, p_resumen jsonb)
returns json language plpgsql volatile security definer set search_path = public as $$
declare
  v_disp public.reco_dispositivos;
begin
  select * into v_disp from public.reco_dispositivos where llave = p_llave;
  if not found then
    return json_build_object('estado', 'sin_vinculo');
  end if;
  if octet_length(p_resumen::text) > 200000 then
    return json_build_object('estado', 'error', 'motivo', 'resumen demasiado grande');
  end if;
  insert into public.reco_sesiones (user_id, juego, archetype_code, resumen)
    values (v_disp.user_id, v_disp.juego,
            (public.reco_ultimo_resultado(v_disp.user_id) ->> 'codigo'), p_resumen);
  return json_build_object('estado', 'listo');
end $$;


-- 6. Desde la web, con la sesion iniciada: que juegos tiene conectados la
--    persona, y desconectarlos (con o sin borrar lo que anotaron).
create or replace function public.reco_mis_juegos()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_agg(json_build_object(
           'juego', d.juego, 'conectado', d.creado, 'usado', d.usado,
           'sesiones', (select count(*) from public.reco_sesiones s
                         where s.user_id = d.user_id and s.juego = d.juego))
         order by d.usado desc), '[]'::json)
  from public.reco_dispositivos d
  where d.user_id = auth.uid()
$$;


create or replace function public.reco_desconectar_juegos(p_borrar_sesiones boolean)
returns json language plpgsql volatile security definer set search_path = public as $$
declare
  v_juegos   int;
  v_sesiones int := 0;
begin
  if auth.uid() is null then
    return json_build_object('ok', false, 'motivo', 'sin_sesion');
  end if;
  delete from public.reco_dispositivos where user_id = auth.uid();
  get diagnostics v_juegos = row_count;
  if p_borrar_sesiones then
    delete from public.reco_sesiones where user_id = auth.uid();
    get diagnostics v_sesiones = row_count;
  end if;
  return json_build_object('ok', true, 'juegos', v_juegos, 'sesiones', v_sesiones);
end $$;


grant execute on function public.reco_pedir_codigo(text)              to anon, authenticated;
grant execute on function public.reco_consultar(text, text)           to anon, authenticated;
grant execute on function public.reco_perfil(text)                    to anon, authenticated;
grant execute on function public.reco_desvincular(text)               to anon, authenticated;
grant execute on function public.reco_registrar_sesion(text, jsonb)   to anon, authenticated;
-- Reclamar un codigo pide sesion iniciada (igual lo revisa por dentro).
revoke execute on function public.reco_vincular(text) from public, anon;
grant execute on function public.reco_vincular(text)                  to authenticated;
revoke execute on function public.reco_mis_juegos() from public, anon;
grant execute on function public.reco_mis_juegos()                    to authenticated;
revoke execute on function public.reco_desconectar_juegos(boolean) from public, anon;
grant execute on function public.reco_desconectar_juegos(boolean)     to authenticated;
