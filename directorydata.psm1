Set-Variable -Name "ErrorActionPreference" -Value "Stop" -Scope "Script"

# attribute for replication attribute metadata
New-Variable -Name "Attributes" -Value "msDS-ReplAttributeMetadata" -Option "Constant"
# attribute for replication value metadata
New-Variable -Name "Values" -Value "msDS-ReplValueMetadata" -Option "Constant"
# attribute where pretty names for users are stored
New-Variable -Name "DisplayName" -Value "DisplayName" -Option "Constant"
# more accessible variable for newlines
New-Variable -Name "cr" -Value ([Environment]::NewLine) -Option "Constant"

<#

Example XML from a replication event:

pszAttributeName                   : sAMAccountName
dwVersion                          : 1
ftimeLastOriginatingChange         : 2026-08-31T20:38:08Z
uuidLastOriginatingDsaInvocationID : 04578212-ba47-4c40-bbdc-95669421dfc2
usnOriginatingChange               : 12904
usnLocalChange                     : 12904
pszLastOriginatingDsaDN            : CN=NTDS Settings,CN=DC01,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=example,DC=test

#>
function Get-ADObjectMetadata {
    <#
    .SYNOPSIS
    Get attribute change data for an object from replication metadata

    .DESCRIPTION
    This cmdlet will show change data for an object's attributes based on
    the replication metadata stored within the object itself.

    .PARAMETER Identity
    Identity of the target object

    Valid options:
    - DistinguishedName (any object)
    - UserPrincipalName (user objects)
    - SamAccountName (user objects, default)
    - Name (group and computer objects)

    .PARAMETER ObjectClass
    Object class of the target object

    #>
    [CmdletBinding()]
    Param(
        [Parameter(Position=0, Mandatory=$true, ValueFromPipeline=$true)]
        [ValidateNotNullOrEmpty()]
        [string] $Identity,

        [Parameter(ValueFromPipelineByPropertyName=$true)]
        [ValidateSet("User", "Group", "Computer")]
        [string] $ObjectClass = "User"
    )

    process {
        switch ($ObjectClass) {
            { $Identity.StartsWith("CN=", "OrdinalIgnoreCase") } {
                $filter = "(distinguishedName=$Identity)"
                break
            }
            { ($_ -eq "User") -and $Identity.Contains("@") } {
                $filter = "(userPrincipalName=$Identity)"
                break
            }
            "User" {
                $filter = "(&(objectCategory=person)(sAMAccountName=$Identity))"
            }
            "Group" {
                $filter = "(&(objectClass=group)(name=$Identity))"
            }
            "Computer" {
                $filter = "(&(objectClass=computer)(name=$Identity))"
            }
        }

        # -- search for object

        $searcher = [System.DirectoryServices.DirectorySearcher]::New()
        $searcher.Filter = $filter
        $searcher.PropertiesToLoad.Add($DisplayName) -as [void]
        $searcher.PropertiesToLoad.Add($Attributes) -as [void]

        $direntry = $searcher.FindOne()

        if (!$direntry) {
            throw [ArgumentException]::New(
                "No search results for '$Identity' of type '$ObjectClass'."
            )
        }

        # -- parse replication data

        # a root node is needed and NULs need to be removed...
        $xmldata = [xml][string]::format(
            "<root>$cr{0}</root>",
            ($direntry.Properties[$Attributes] -join $cr)
        ).Replace([char]::MinValue -as [char], " ")

        $changes = $xmldata.root.DS_REPL_ATTR_META_DATA

        # -- generate result

        $results = [System.Collections.Generic.List[PSCustomObject]]::New()

        foreach ($change in $changes) {
            $result = [PSCustomObject]@{
                "Identity"    = $Identity
                "Name"        = $direntry.Properties[$DisplayName] -as [string]
                "ObjectClass" = $ObjectClass.ToLower()
                "Attribute"   = $change.pszAttributeName
                "Version"     = $change.dwVersion
                "OriginUSN"   = $change.usnOriginatingChange
                "LocalUSN"    = $change.usnLocalChange
                "Timestamp"   = [DateTime]::Parse($change.ftimeLastOriginatingChange)
                "Origin"      = ([Regex]::Replace(
                    $change.pszLastOriginatingDsaDN,
                    "^CN=NTDS Settings,(CN=.+?),.+?,(DC=.+?)$",
                    "`$1,`$2"
                ) -replace ",", "." -replace "(CN|DC)=", "").ToLower()
            }
            $result.PSTypeNames.Insert(0, "ADObjectMetadata")

            $results.Add($result)
        }

        return ($results | Sort-Object -Property "Timestamp" -Descending)
    }
}

<#

Example XML from a replication event:

pszAttributeName                   : member
pszObjectDn                        : CN=Administrator,CN=Users,DC=example,DC=test
cbData                             : 0
pbData                             :
ftimeDeleted                       : 1601-01-01T00:00:00Z
ftimeCreated                       : 2026-08-31T20:36:09Z
dwVersion                          : 1
ftimeLastOriginatingChange         : 2026-08-31T20:36:09Z
uuidLastOriginatingDsaInvocationID : 04578212-ba47-4c40-bbdc-95669421dfc2
usnOriginatingChange               : 12384
usnLocalChange                     : 12384
pszLastOriginatingDsaDN            : CN=NTDS Settings,CN=DC01,CN=Servers,CN=Default-First-Site-Name,CN=Sites,CN=Configuration,DC=example,DC=test

#>
function Get-ADGroupMemberHistory {
    <#
    .SYNOPSIS
    Get historical group membership data from replication metadata

    .DESCRIPTION
    This cmdlet will show historical group membership data based on
    the replication metadata stored in group objects.

    You can see when a member was added or removed from the group.

    .PARAMETER Identity
    Target group name

    #>
    [CmdletBinding()]
    Param(
        [Parameter(Position=0, Mandatory=$true, ValueFromPipeline=$true)]
        [ValidateNotNullOrEmpty()]
        [string] $Identity
    )

    process {
        # -- search for object

        $searcher = [System.DirectoryServices.DirectorySearcher]::New()
        $searcher.Filter = "(&(objectClass=group)(name=$Identity))"
        $searcher.PropertiesToLoad.Add($Values) -as [void]

        $direntry = $searcher.FindOne()

        if (!$direntry) {
            throw [ArgumentException]::New(
                "No search results for '$Identity'."
            )
        }

        # -- parse replication data

        # a root node is needed and NULs need to be removed...
        $xmldata = [xml][string]::format(
            "<root>$cr{0}</root>",
            ($direntry.Properties[$Values] -join $cr)
        ).Replace([char]::MinValue -as [char], " ")

        $changes = $xmldata.root.DS_REPL_VALUE_META_DATA.Where({
            $_.pszAttributeName -eq "member"
        })

        # -- generate result

        $results = [System.Collections.Generic.List[PSCustomObject]]::New()

        foreach ($change in $changes) {
            $member = Convert-LdapPath $change.pszObjectDn

            $result = [PSCustomObject]@{
                "Identity"       = $Identity
                "MemberIdentity" = $member.Identity
                "MemberName"     = $member.Name
                "MemberClass"    = $member.ObjectClass
                "TimeAdded"      = Convert-Timestamp $change.ftimeCreated
                "TimeRemoved"    = Convert-Timestamp $change.ftimeDeleted
                "Version"        = $change.dwVersion
                "OriginUSN"      = $change.usnOriginatingChange
                "LocalUSN"       = $change.usnLocalChange
                "Timestamp"      = [DateTime]::Parse(
                    $change.ftimeLastOriginatingChange
                )
                "Origin"         = ([Regex]::Replace(
                    $change.pszLastOriginatingDsaDN,
                    "^CN=NTDS Settings,(CN=.+?),.+?,(DC=.+?)$",
                    "`$1,`$2"
                ) -replace ",", "." -replace "(CN|DC)=", "").ToLower()
            }
            $result.PSTypeNames.Insert(0, "ADGroupMemberMetadata")

            $results.Add($result)
        }

        return ($results | Sort-Object -Property "Timestamp" -Descending)
    }
}
