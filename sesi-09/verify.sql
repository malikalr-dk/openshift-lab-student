-- SQL*Plus. Run as LABAPP in FREEPDB1 after import, before cleanup.
-- Only reads the two training tables. Does not exit the participant's session.
set serveroutput on
declare
  a number;
  b number;
  x number;
  y number;
begin
  if user <> 'LABAPP' or sys_context('USERENV','CON_NAME') <> 'FREEPDB1' then
    raise_application_error(-20001,'Periksa akun dan PDB latihan.');
  end if;
  select count(*) into a from saldo_lab;
  select count(*) into b from saldo_uji;
  select count(*) into x from saldo_lab where id=42 and catatan='sandbox';
  select count(*) into y from saldo_uji where id=42 and catatan='sandbox';
  if a=1 and b=1 and x=1 and y=1 then
    dbms_output.put_line('[PASS] [SKOR] Restore 40/40. Kedua tabel memuat satu baris latihan yang sesuai.');
  else
    raise_application_error(-20002,'[FAIL] [SKOR] Restore 0/40. Periksa jumlah dan isi baris SALDO_LAB serta SALDO_UJI.');
  end if;
end;
/
-- ORA / PLS errors mean the check did not pass.

