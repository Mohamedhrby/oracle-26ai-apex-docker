# Windows PowerShell version of set-admin-password.sh: set the APEX instance
# administrator password (INTERNAL workspace, user ADMIN) to APEX_ADMIN_PWD
# from .env. Run once after the first start has finished installing APEX.
#
#   .\scripts\set-admin-password.ps1
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

$envFile = @{}
Get-Content .env | Where-Object { $_ -match '^\s*([A-Z_]+)=(.*)$' } | ForEach-Object {
  $envFile[$Matches[1]] = $Matches[2].Trim()
}
$OraclePwd = $envFile['ORACLE_PWD']
$AdminPwd  = $envFile['APEX_ADMIN_PWD']
if (-not $OraclePwd) { throw 'ORACLE_PWD not set in .env' }
if (-not $AdminPwd)  { throw 'APEX_ADMIN_PWD not set in .env' }
if (($OraclePwd + $AdminPwd) -match '["~]') { throw 'Passwords must not contain " or ~' }
$DbContainer = if ($env:DB_CONTAINER) { $env:DB_CONTAINER } else { 'ora26ai-db' }
$OrdsPort    = if ($envFile['ORDS_PORT']) { $envFile['ORDS_PORT'] } else { '8080' }

# The SQL (passwords included) goes to SQL*Plus over stdin, so no password
# ever appears on a command line or in the container's process list.
$sql = @"
whenever sqlerror exit failure
connect sys/"$OraclePwd"@localhost:1521/FREEPDB1 as sysdba
set feedback off verify off define off
declare
  l_schema varchar2(128);
begin
  select schema into l_schema from dba_registry where comp_id = 'APEX';
  execute immediate 'alter session set current_schema = ' || l_schema;
end;
/
begin
  apex_util.set_workspace(p_workspace => 'INTERNAL');
  apex_util.edit_user(
    p_user_id                      => apex_util.get_user_id('ADMIN'),
    p_user_name                    => 'ADMIN',
    p_web_password                 => q'~$AdminPwd~',
    p_new_password                 => q'~$AdminPwd~',
    p_change_password_on_first_use => 'N');
  apex_util.unlock_account(p_user_name => 'ADMIN');
  commit;
end;
/
exit
"@

# Windows PowerShell can pipe to native programs with a UTF-8 byte-order
# mark. SQL*Plus reads the BOM as part of the first line and drops that line -
# here "whenever sqlerror exit failure", which would let errors pass silently.
# In 5.1 the console encodings decide this too, not just $OutputEncoding, so
# all three are set BOM-free for the call and restored afterwards.
$noBom = New-Object System.Text.UTF8Encoding $false
$saved = @([Console]::InputEncoding, [Console]::OutputEncoding, $OutputEncoding)
try {
  [Console]::InputEncoding = $noBom; [Console]::OutputEncoding = $noBom; $OutputEncoding = $noBom
  $sql | docker exec -i $DbContainer sqlplus -s /nolog
  $rc = $LASTEXITCODE
} finally {
  [Console]::InputEncoding = $saved[0]; [Console]::OutputEncoding = $saved[1]; $OutputEncoding = $saved[2]
}
if ($rc -ne 0) { throw "SQL*Plus failed (exit $rc) - is the stack up and APEX installed?" }
Write-Host 'OK: APEX instance administrator password updated.'
Write-Host "Sign in at http://localhost:$OrdsPort/ords/apex  -> workspace INTERNAL, user ADMIN."
