-- Jalankan di Supabase: SQL Editor > New query > Run

create table profil(id int primary key, data jsonb not null default '{}');
create table perangkat(id bigserial primary key, urut int default 0, nama text not null, jabatan text not null, foto text);
create table berita(id bigserial primary key, judul text not null, isi text, tanggal date default current_date);
create table pengajuan(
  id bigserial primary key,
  kode text unique not null default 'STP-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,12)),
  nama text not null, nik text not null check (nik ~ '^\d{16}$'), hp text, jenis text not null,
  alamat text, usaha jsonb, sejak text, perlu text,
  status text not null default 'Diterima', catatan text default '', tgl timestamptz default now());
create table berkas(id bigserial primary key, pengajuan_id bigint references pengajuan(id) on delete cascade,
  jenis text check (jenis in ('ktp','kk','lain')), data text not null);
create table pengaduan(id bigserial primary key, nama text, isi text not null, status text default 'Baru', tgl timestamptz default now());
create table admins(user_id uuid primary key references auth.users(id) on delete cascade);

create function is_admin() returns boolean language sql security definer stable set search_path=public
as $$ select exists(select 1 from admins where user_id=auth.uid()) $$;

alter table profil enable row level security;   alter table perangkat enable row level security;
alter table berita enable row level security;   alter table pengajuan enable row level security;
alter table berkas enable row level security;   alter table pengaduan enable row level security;
alter table admins enable row level security;

-- Publik hanya boleh MEMBACA profil, perangkat, berita
create policy "baca profil" on profil for select using (true);
create policy "baca perangkat" on perangkat for select using (true);
create policy "baca berita" on berita for select using (true);

-- Admin boleh semuanya. Pengajuan dan berkas TIDAK punya aturan untuk publik sama sekali.
do $$ declare t text; begin
  foreach t in array array['profil','perangkat','berita','pengajuan','berkas','pengaduan'] loop
    execute format('create policy "admin %1$s" on %1$I for all to authenticated using (is_admin()) with check (is_admin())', t);
  end loop; end $$;

-- Warga boleh mengirim pengaduan, tidak boleh membacanya
create policy "kirim aduan" on pengaduan for insert to anon, authenticated with check (status='Baru' and length(isi)<2000);

-- Warga mengirim pengajuan lewat fungsi ini; hasilnya hanya kode pelacakan
create function buat_pengajuan(p jsonb, b jsonb) returns text language plpgsql security definer set search_path=public as $$
declare v pengajuan; j text;
begin
  if coalesce(p->>'nama','')='' or (p->>'nik') !~ '^\d{16}$' then raise exception 'Data tidak valid'; end if;
  if coalesce(b->>'ktp','')='' or coalesce(b->>'kk','')='' then raise exception 'KTP dan KK wajib diunggah'; end if;
  insert into pengajuan(nama,nik,hp,jenis,alamat,usaha,sejak,perlu)
  values (left(p->>'nama',120),p->>'nik',left(p->>'hp',20),left(p->>'jenis',80),left(p->>'alamat',400),
          nullif(p->'usaha','null'::jsonb),left(p->>'sejak',4),left(p->>'perlu',500)) returning * into v;
  foreach j in array array['ktp','kk','lain'] loop
    if coalesce(b->>j,'')<>'' then
      if length(b->>j)>1200000 or (b->>j) !~ '^data:(image/(jpeg|png)|application/pdf);base64,' then
        raise exception 'Berkas tidak valid'; end if;
      insert into berkas(pengajuan_id,jenis,data) values (v.id,j,b->>j);
    end if;
  end loop;
  return v.kode;
end $$;

-- Hanya pemegang kode yang bisa melihat status, data, dan berkasnya
create function cek_status(k text) returns table(jenis text,status text,catatan text,tgl timestamptz)
language sql security definer set search_path=public as
$$ select jenis,status,catatan,tgl from pengajuan where kode=upper(trim(k)) $$;
create function lihat_pengajuan(k text) returns jsonb language sql security definer set search_path=public as
$$ select to_jsonb(p)-'id' || jsonb_build_object('berkas',(select coalesce(jsonb_agg(jenis),'[]'::jsonb) from berkas where pengajuan_id=p.id))
   from pengajuan p where kode=upper(trim(k)) $$;
create function lihat_berkas(k text, j text) returns text language sql security definer set search_path=public as
$$ select b.data from berkas b join pengajuan p on p.id=b.pengajuan_id where p.kode=upper(trim(k)) and b.jenis=j $$;
grant execute on function buat_pengajuan, cek_status, lihat_pengajuan, lihat_berkas to anon, authenticated;

insert into profil(id,data) values (1,'{}');
insert into perangkat(urut,nama,jabatan) values (1,'[Nama]','Kepala Desa'),(2,'[Nama]','Sekretaris Desa');

-- SETELAH membuat akun admin di Authentication > Users (email admin@setupatok.example + password):
-- insert into admins select id from auth.users where email='admin@setupatok.example';
-- Cek status dengan NIK + nomor HP (hanya status)
-- Cek status memakai NIK + nomor HP yang didaftarkan. Hanya mengembalikan status, tanpa data diri dan tanpa berkas.
create function cek_status_nik(n text, h text) returns table(jenis text,status text,catatan text,tgl timestamptz)
language sql security definer set search_path=public as
$$ select jenis,status,catatan,tgl from pengajuan
   where length(regexp_replace(h,'\D','','g'))>=9
     and nik=trim(n)
     and right(regexp_replace(hp,'\D','','g'),9)=right(regexp_replace(h,'\D','','g'),9)
   order by tgl desc limit 10 $$;
grant execute on function cek_status_nik to anon, authenticated;
