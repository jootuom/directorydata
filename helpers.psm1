Set-Variable -Name "ErrorActionPreference" -Value "Stop" -Scope "Script"

# attribute where pretty names for users are stored
New-Variable -Name "DisplayName" -Value "DisplayName" -Option "Constant"
# epoch value for FILETIME
New-Variable -Name "epoch" -Value ([DateTime]::Parse("1601-01-01T00:00:00Z")) -Option "Constant"

function Convert-Timestamp {
    <#
    .SYNOPSIS
    Convert timestamp strings to dates

    #>
    [CmdletBinding()]
    Param([string] $Timestamp)

    $ts = [DateTime]::Parse($Timestamp)

    switch ($ts -eq $epoch) {
        $true  { $result = $null }
        $false { $result = $ts   }
    }

    return $result
}

function Convert-LdapPath {
    <#
    .SYNOPSIS
    Convert distinguished name to detailed object

    #>
    [CmdletBinding()]
    Param([string] $DistinguishedName)

    # TODO: are errors ever possible?
    $entry = [System.DirectoryServices.DirectoryEntry]::New(
        "LDAP://" + $DistinguishedName
    )

    switch ($entry.SchemaClassName) {
        "user" {
            $result = @{
                "Identity"    = $entry.Properties["SamAccountName"] -as [string]
                "Name"        = $entry.Properties[$DisplayName] -as [string]
                "ObjectClass" = $_
            }
        }
        default {
            $result = @{
                "Identity"    = $entry.Properties["SamAccountName"] -as [string]
                "Name"        = $entry.Name -as [string]
                "ObjectClass" = $_
            }
        }
    }

    return $result -as [PSCustomObject]
}
