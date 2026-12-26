# Start DealPulse JO (No-AI Live Jordan Tech & Temu Deals Server + Flutter Web App)
param(
    [int]$Port = 8000,
    [string]$BindHost = "0.0.0.0"
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location (Join-Path $Root "backend")

Write-Host "Starting DealPulse JO API + Flutter Web on http://localhost:$Port ..." -ForegroundColor Cyan
uv run uvicorn app.main:app --host $BindHost --port $Port
