---
title: Adding a command
nav_order: 4
---

# Adding a command

1. Create `Get-MSGR<Thing>.ps1` in the right folder under `MSGraphRestAPI/Public` (Users, Groups, Devices or Intune).
2. Write comment-based help (`.SYNOPSIS`, `.DESCRIPTION`, `.PARAMETER`, `.EXAMPLE`). The docs page is built from it.
   For each `.EXAMPLE`, put the command on the first line, a blank line, then a short title. The title
   becomes the example's heading and its entry in the page contents:

   ```powershell
   .EXAMPLE
       Get-MSGRGroup -Search 'autopilot'

       Find groups whose names contain a word.
   ```

3. Build the request with the shared helper:

   ```powershell
   Invoke-MSGRGetRequest -Resource 'deviceManagement/deviceCompliancePolicies' -Query @{ '$filter' = $Filter; '$select' = $Property }
   ```

4. Add the function name to `FunctionsToExport` in `MSGraphRestAPI.psd1`.
5. Regenerate the command pages and commit them:

   ```powershell
   ./tools/Build-Docs.ps1
   ```
