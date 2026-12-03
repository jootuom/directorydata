@{

GUID = "f4eea2f3-3da4-42b4-ad2d-e9a8784f154d"

ModuleVersion     = "1.0.0"
PowerShellVersion = "5.1"

Author      = "Joonas Tuomisto"
CompanyName = ""
Copyright   = "(c) 2026 Joonas Tuomisto. All rights reserved."
Description = "Module to extract and display directory replication metadata."

RootModule         = "directorydata.psm1"
NestedModules      = @("helpers.psm1")
FormatsToProcess   = @("directorydata.format.ps1xml")
RequiredModules    = @()
RequiredAssemblies = @()

FunctionsToExport = @("Get-ADObjectMetadata", "Get-ADGroupMemberHistory")
CmdletsToExport   = @()
VariablesToExport = @()
AliasesToExport   = @()

PrivateData = @{
    PSData = @{
    }
}

}
