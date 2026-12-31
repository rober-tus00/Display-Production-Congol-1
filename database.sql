-- Database lengkap untuk PROJECT SUPABASE BARU (kosong).
-- Jalankan sekali di Supabase > SQL Editor (aman diulang).
-- JANGAN dijalankan di project yang sudah dipakai aplikasi lain.

create table if not exists pcc_lines (
  work_date text not null,
  name text not null,
  info jsonb not null default '{}'::jsonb,
  hours jsonb not null default '[]'::jsonb,
  deleted boolean not null default false,
  updated_at timestamptz not null default now(),
  primary key (work_date, name));

create table if not exists pcc_events (
  id uuid primary key,
  work_date text not null,
  name text not null,
  delta jsonb not null,
  by_name text,
  created_at timestamptz not null default now());

create table if not exists pcc_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique,
  name text not null,
  role text not null check (role in ('admin','operator','spv','senior_ie','chief_spv','mechanic','qc')),
  line text);

create table if not exists pcc_delays (
  id uuid primary key default gen_random_uuid(),
  work_date date not null, at_time time not null,
  line text not null, style text, process text not null,
  category text not null, minutes int not null check (minutes between 1 and 900),
  description text, recorded_by text,
  user_id uuid not null default auth.uid(),
  deleted boolean not null default false,
  updated_at timestamptz not null default now());

-- ===== Peran =====
create or replace function pcc_role() returns text language sql stable security definer set search_path = public as
$$ select role from pcc_profiles where user_id = auth.uid() $$;

-- IE/Senior IE boleh semua line; lainnya hanya line pada kolom Line (C2D1 juga C2D1A/C2D1B)
create or replace function pcc_can_edit(p_name text) returns boolean language sql stable security definer set search_path = public as
$$ select exists (select 1 from pcc_profiles p where p.user_id = auth.uid() and (p.role in ('admin','senior_ie') or exists (
     select 1 from unnest(string_to_array(p.line, ',')) l where p_name in (trim(l), trim(l) || 'A', trim(l) || 'B')))) $$;

-- ===== Jam update otomatis =====
create or replace function pcc_touch() returns trigger language plpgsql as
$$ begin new.updated_at := clock_timestamp(); return new; end $$;
drop trigger if exists pcc_z_touch on pcc_lines;
create trigger pcc_z_touch before insert or update on pcc_lines for each row execute function pcc_touch();

-- Nama line baru hanya boleh ditambahkan IE / Senior IE
create or replace function pcc_guard_new_line() returns trigger language plpgsql security definer set search_path = public as
$$ begin
  if auth.uid() is not null
     and not exists (select 1 from pcc_lines where name = new.name)
     and not exists (select 1 from pcc_profiles where user_id = auth.uid() and role in ('admin','senior_ie'))
  then raise exception 'Hanya IE dan Senior IE yang boleh menambah line' using errcode = '42501';
  end if;
  return new;
end $$;
drop trigger if exists pcc_guard_new_line on pcc_lines;
create trigger pcc_guard_new_line before insert on pcc_lines for each row execute function pcc_guard_new_line();

-- SPV & Chief SPV hanya boleh ubah foto, tim, jam; Mechanic & QC hanya input output
create or replace function pcc_guard_info() returns trigger language plpgsql security definer set search_path = public as
$$ declare r text; allowed text[] := '{}';
begin
  select role into r from pcc_profiles where user_id = auth.uid();
  if auth.uid() is null or r in ('admin','senior_ie','operator') then return new; end if;
  if r in ('spv','chief_spv') then allowed := '{photo,team,startTime,breakStart,breakMin}'; end if;
  new.info := old.info || coalesce((select jsonb_object_agg(key, value) from jsonb_each(new.info) where key = any(allowed)), '{}'::jsonb);
  new.deleted := old.deleted;
  return new;
end $$;
drop trigger if exists pcc_guard_info on pcc_lines;
create trigger pcc_guard_info before update on pcc_lines for each row execute function pcc_guard_info();

-- ===== Simpan data line =====
-- p_id unik per kiriman, sehingga kiriman ulang tidak menambah output dua kali
create or replace function pcc_save(p_id uuid, p_date text, p_name text, p_info jsonb,
  p_set_info boolean, p_new boolean, p_delta jsonb, p_by text)
returns void language plpgsql security invoker set search_path = public as $$
declare cur pcc_lines%rowtype; added int; merged jsonb;
begin
  if not coalesce(pcc_can_edit(p_name), false) then
    raise exception 'Tidak diizinkan' using errcode = '42501';
  end if;
  if exists (select 1 from pcc_events where id = p_id) then return; end if;
  insert into pcc_events (id, work_date, name, delta, by_name) values (p_id, p_date, p_name, p_delta, p_by);

  select * into cur from pcc_lines where work_date = p_date and name = p_name for update;
  if not found then
    insert into pcc_lines (work_date, name, info, hours) values (p_date, p_name, p_info, p_delta)
    on conflict (work_date, name) do nothing;
    get diagnostics added = row_count;
    if added = 1 then return; end if;
    select * into cur from pcc_lines where work_date = p_date and name = p_name for update;
  end if;

  if p_new and cur.deleted then -- line yang pernah dihapus dibuat lagi
    update pcc_lines set info = p_info, hours = p_delta, deleted = false where work_date = p_date and name = p_name;
    return;
  end if;

  select coalesce(jsonb_agg(case
           when p_new and coalesce((cur.hours->>i)::numeric, 0) <> 0 then (cur.hours->>i)::numeric
           else greatest(0, coalesce((cur.hours->>i)::numeric, 0) + coalesce((p_delta->>i)::numeric, 0)) end order by i), '[]'::jsonb)
    into merged
    from generate_series(0, greatest(jsonb_array_length(cur.hours), jsonb_array_length(p_delta)) - 1) i;

  update pcc_lines set hours = merged, info = case when p_set_info or p_new then p_info else info end
   where work_date = p_date and name = p_name;
end $$;

-- Hari baru: salin daftar line terakhir (output nol)
create or replace function pcc_rollover(p_date text) returns void language plpgsql security definer set search_path = public as $$
begin
  if pcc_role() is null or exists (select 1 from pcc_lines where work_date = p_date) then return; end if;
  insert into pcc_lines (work_date, name, info, hours)
  select p_date, name, info - 'loss' - 'otMc' - 'otHr', '[]'::jsonb from pcc_lines
  where not deleted and work_date = (select max(work_date) from pcc_lines where work_date < p_date and not deleted)
  on conflict do nothing;
end $$;

-- ===== Akun pertama (hanya bisa dipanggil dari SQL Editor) =====
create or replace function pcc_set_user(p_username text, p_name text, p_role text, p_line text default null)
returns void language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  select id into uid from auth.users where email = lower(p_username) || '@usgcongol.example.com';
  if uid is null then raise exception 'Buat dulu user %@usgcongol.example.com di Authentication', lower(p_username); end if;
  insert into pcc_profiles values (uid, lower(p_username), p_name, p_role, nullif(upper(p_line), ''))
  on conflict (user_id) do update set username = excluded.username, name = excluded.name, role = excluded.role, line = excluded.line;
end $$;

-- ===== Keamanan =====
alter table pcc_lines enable row level security;
alter table pcc_events enable row level security;
alter table pcc_profiles enable row level security;
alter table pcc_delays enable row level security;

revoke all on pcc_lines, pcc_events, pcc_profiles, pcc_delays from anon, authenticated;
grant select on pcc_lines to anon;
grant select, insert, update on pcc_lines to authenticated;
grant select, insert on pcc_events to authenticated;
grant select on pcc_profiles to authenticated;
grant select, insert, update on pcc_delays to authenticated;
grant select, insert, update, delete on pcc_lines, pcc_events, pcc_profiles, pcc_delays to service_role;

drop policy if exists pcc_lines_public_read on pcc_lines;
drop policy if exists pcc_lines_read on pcc_lines;
drop policy if exists pcc_lines_add on pcc_lines;
drop policy if exists pcc_lines_edit on pcc_lines;
-- Monitoring bisa dilihat tanpa login. Hapus baris ini jika tidak ingin publik.
create policy pcc_lines_public_read on pcc_lines for select to anon using (true);
create policy pcc_lines_read on pcc_lines for select to authenticated using (pcc_role() is not null);
create policy pcc_lines_add on pcc_lines for insert to authenticated with check (pcc_can_edit(name));
create policy pcc_lines_edit on pcc_lines for update to authenticated using (pcc_can_edit(name)) with check (pcc_can_edit(name));

drop policy if exists pcc_events_read on pcc_events;
drop policy if exists pcc_events_add on pcc_events;
create policy pcc_events_read on pcc_events for select to authenticated using (pcc_role() is not null);
create policy pcc_events_add on pcc_events for insert to authenticated with check (pcc_can_edit(name));

drop policy if exists pcc_profiles_read on pcc_profiles;
create policy pcc_profiles_read on pcc_profiles for select to authenticated using (user_id = auth.uid() or pcc_role() = 'admin');

drop policy if exists pcc_delays_read on pcc_delays;
drop policy if exists pcc_delays_add on pcc_delays;
drop policy if exists pcc_delays_edit on pcc_delays;
create policy pcc_delays_read on pcc_delays for select to authenticated using (pcc_role() is not null);
create policy pcc_delays_add on pcc_delays for insert to authenticated
  with check (user_id = auth.uid() and (pcc_can_edit(line) or pcc_role() in ('chief_spv','mechanic','qc')));
create policy pcc_delays_edit on pcc_delays for update to authenticated
  using (user_id = auth.uid() or pcc_role() in ('admin','senior_ie'))
  with check (pcc_role() in ('admin','senior_ie') or (user_id = auth.uid() and (pcc_can_edit(line) or pcc_role() in ('chief_spv','mechanic','qc'))));

revoke execute on function pcc_set_user(text, text, text, text) from public, anon, authenticated;
revoke execute on function pcc_save(uuid, text, text, jsonb, boolean, boolean, jsonb, text) from public, anon;
revoke execute on function pcc_rollover(text) from public, anon;
grant execute on function pcc_save(uuid, text, text, jsonb, boolean, boolean, jsonb, text) to authenticated;
grant execute on function pcc_rollover(text) to authenticated;

-- Pembaruan langsung antar perangkat
do $$ begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
     and not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'pcc_lines')
  then alter publication supabase_realtime add table pcc_lines;
  end if;
end $$;
