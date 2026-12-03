# DirectoryData

This module allows you to extract and view Active Directory replication metadata regarding different objects.

It allows you to see:
* when & where an object's attributes were last updated
* when & where members were added or removed from a group

It does not require the ActiveDirectory module, only .NET builtins are used. Purely as a flex. 

## Get-ADObjectMetadata

Get details on when & where a user/computer/group object's attributes were updated.

Example data (freshly created user account):

    > Get-ADObjectMetadata "tepitest"
    
    Identity    : tepitest (Tepi Testaaja)
    ObjectClass : user
    
    Attribute               Version Timestamp          Origin
    ---------               ------- ---------          ------
    objectCategory                1 3.12.2026 20.24.20 dc01
    sn                            1 3.12.2026 20.24.20 dc01
    givenName                     1 3.12.2026 20.24.20 dc01
    instanceType                  1 3.12.2026 20.24.20 dc01
    whenCreated                   1 3.12.2026 20.24.20 dc01
    displayName                   1 3.12.2026 20.24.20 dc01
    nTSecurityDescriptor          1 3.12.2026 20.24.20 dc01
    name                          1 3.12.2026 20.24.20 dc01
    userAccountControl            4 3.12.2026 20.24.20 dc01
    codePage                      1 3.12.2026 20.24.20 dc01
    countryCode                   1 3.12.2026 20.24.20 dc01
    dBCSPwd                       2 3.12.2026 20.24.20 dc01
    logonHours                    1 3.12.2026 20.24.20 dc01
    unicodePwd                    2 3.12.2026 20.24.20 dc01
    ntPwdHistory                  2 3.12.2026 20.24.20 dc01
    pwdLastSet                    2 3.12.2026 20.24.20 dc01
    primaryGroupID                1 3.12.2026 20.24.20 dc01
    supplementalCredentials       1 3.12.2026 20.24.20 dc01
    objectSid                     1 3.12.2026 20.24.20 dc01
    accountExpires                1 3.12.2026 20.24.20 dc01
    lmPwdHistory                  2 3.12.2026 20.24.20 dc01
    sAMAccountName                1 3.12.2026 20.24.20 dc01
    sAMAccountType                1 3.12.2026 20.24.20 dc01
    userPrincipalName             1 3.12.2026 20.24.20 dc01
    cn                            1 3.12.2026 20.24.20 dc01
    objectClass                   1 3.12.2026 20.24.20 dc01

## Get-ADGroupMemberHistory

Get details on when & where a group's members were added/removed.

Example data:

    > Get-ADGroupMemberHistory "Domain Admins"
    
    Group: Domain Admins
    
    MemberName                MemberClass TimeAdded          TimeRemoved Origin
    ----------                ----------- ---------          ----------- ------
    jootuom (Joonas Tuomisto) user        31.8.2026 23.38.10             dc01
    Administrator             user        31.8.2026 23.36.09             dc01
