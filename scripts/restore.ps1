param(
    [string]$DumpFile = "result.sql",
    [string]$Container = "postgres",
    [string]$DbUser = "postgres",
    [string]$DbName = "erp",
    [string]$NocoBaseContainer = "nocobase"
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path $DumpFile)) {
    Write-Error "Dump file '$DumpFile' not found."
    exit 1
}

Write-Host "==> Copying '$DumpFile' into container '$Container'..."
docker cp $DumpFile "${Container}:/tmp/rua_restore.sql"

Write-Host "==> Restoring database '$DbName' via pg_restore..."
docker exec $Container pg_restore `
    -U $DbUser `
    -d $DbName `
    --clean `
    --if-exists `
    --no-owner `
    /tmp/rua_restore.sql

docker exec $Container rm -f /tmp/rua_restore.sql

Write-Host "==> Restarting NocoBase container '$NocoBaseContainer' to reload schemas & UI..."
docker restart $NocoBaseContainer | Out-Null

Write-Host "==> Done! Wait ~10-15s then open http://localhost:13000 (nocobase / admin123)."
