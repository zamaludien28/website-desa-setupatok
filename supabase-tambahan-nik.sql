-- Jalankan SEKALI di SQL Editor bila Anda sudah menjalankan supabase.sql sebelumnya.
-- Cek status memakai NIK + nomor HP yang didaftarkan. Hanya mengembalikan status, tanpa data diri dan tanpa berkas.
create function cek_status_nik(n text, h text) returns table(jenis text,status text,catatan text,tgl timestamptz)
language sql security definer set search_path=public as
$$ select jenis,status,catatan,tgl from pengajuan
   where length(regexp_replace(h,'\D','','g'))>=9
     and nik=trim(n)
     and right(regexp_replace(hp,'\D','','g'),9)=right(regexp_replace(h,'\D','','g'),9)
   order by tgl desc limit 10 $$;
grant execute on function cek_status_nik to anon, authenticated;
