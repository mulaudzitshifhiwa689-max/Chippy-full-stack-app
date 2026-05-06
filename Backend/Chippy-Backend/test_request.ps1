$body = @"
{
  "startLat": -26.1331,
  "startLng": 28.2460,
  "endLat": -26.2041,
  "endLng": 28.0473
}
"@

$headers = @{
    "accept" = "*/*"
    "Authorization" = "Bearer eyJhbGcíOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiJlODI4ZGI2NS00OWEyLTRjZTgtODRhYy1kMzMyOWQ2MzQ5YTYiLCJlbWFpbCI6ImRyaXZlcjJAZ21haWwuY29tIiwiZmlyc3ROYW1lIjoiZHJpdmVyMiIsImxhc3ROYW1lIjoibW9rbyIsInBob25lTnVtYmVyIjoiMDY3NTY2NDU2NSIsImlzUGhvbmVWZXJpZmllZCI6IlRydWUiLCJodHRwOi8vc2NoZW1hcy5taWNyb3NvZnQuY29tL3dzLzIwMDgvMDYvaWRlbnRpdHkvY2xhaW1zL3JvbGUiOiJEZWxpdmVyeURyaXZlciIsImV4cCI6MTc1OTUyNjIzNSwiaXNzIjoiQ2hpcHB5c0Nvcm5lciIsImF1ZCI6IkNoaXBweXNDb3JuZXJBdWRpZW5jZSJ9.sZzBza3gc6rvpluZSgjCUOw8Bf_PQbxVhrpP8xRtPWU"
    "Content-Type" = "application/json"
}

$response = Invoke-RestMethod -Uri "http://localhost:5142/api/Driver/test-route-public" -Method POST -Body $body -ContentType "application/json"

Write-Host "Response:"
$response | ConvertTo-Json -Depth 10
