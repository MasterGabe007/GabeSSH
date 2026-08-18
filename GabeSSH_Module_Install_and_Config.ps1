<#
	GabeSSH PowerShell Module Installation Script
	Updated installation script for the GabeSSH module. 
	
    It includes the new -list parameter with validation to accept users, conns, connections, or bookmarks.
	When listing connections, it cross-references the saved users and the bookmark's SSH key settings to display the available logon methods dynamically.
	
	Run this updated script in your PowerShell console to install or update the GabeSSH module.
	
	COMMANDS LIST:
		# Connection and New Configs
		GabeSSH [-Target] <string> [-cmd <string>]  [<CommonParameters>]
		GabeSSH -Conn <string> [-cmd <string>]  [<CommonParameters>]
		GabeSSH -AddUser <string> -pass <Object>  [<CommonParameters>]
		GabeSSH -UpdateUser <string> -pass <Object>  [<CommonParameters>]
		GabeSSH -RemoveUser <string>  [<CommonParameters>]
		GabeSSH -NewConn -name <string> -serv <string> -user <string> [-sshKey <string>]  [<CommonParameters>]
        GabeSSH -RemoveConn -name <string>
		GabeSSH -List {users | conns | connections | bookmarks}  [<CommonParameters>]
		
		# List all stored users
		GabeSSH -list users
		
		# List all bookmarks (these three are identical)
		GabeSSH -list conns
		GabeSSH -list connections
		GabeSSH -list bookmarks
#>


$moduleDirs = $env:PSModulePath -split ';'
$userModulePath = $moduleDirs[0] 

# main module file path
$gabeSshPath = Join-Path $userModulePath "GabeSSH"
if (-not (Test-Path $gabeSshPath)) {
    New-Item -ItemType Directory -Path $gabeSshPath -Force | Out-Null
}

$psm1Path = Join-Path $gabeSshPath "GabeSSH.psm1"

# dependencies script
$dependenciesScriptPath  = Join-Path $PSScriptRoot "GabeSSH_Dependencies_Check_and_Install.ps1"
[bool]$checkDependencies = if (Test-Path $dependenciesScriptPath) { $true } else { $false }

# documentation/md file path
$mdFilePath = Join-Path $PSScriptRoot "GabeSSH_Documentation.md"
[bool]$hasMDfile = if (Test-Path $mdFilePath) { $true } else { $false }


# main psm1 module code
$moduleCode = @'
function GabeSSH {
    <#
        .SYNOPSIS
        A native PowerShell module that provides a secure, streamlined wrapper for SSH and sshpass.

        .DESCRIPTION
        GabeSSH allows you to securely store credentials, create connection bookmarks, and execute remote SSH commands non-interactively without leaving plaintext passwords in your scripts. 

        Features:
        - Direct Execution: Run SSH commands and capture output and exit codes as native PowerShell objects.
        - Secure Storage: Encrypts passwords using Windows DPAPI (Data Protection API) for automated login.
        - Bookmarks: Save frequently used server details (with/without SSH keys) as quick-access bookmarks.
        - Easy Listing: View stored users and configured bookmarks at a glance.

        .PARAMETER Target
        Specifies the direct connection target in the format user@server.

        .PARAMETER Conn
        Specifies the name of a saved connection bookmark to use for the session.

        .PARAMETER Cmd
        The remote command to execute. If omitted, an interactive session is launched.
        If a command is passed - Returns an object formatted as: @{ exitCode=0; response="output" }

        .PARAMETER AddUser
        Adds a new user to the secure local credential store.

        .PARAMETER UpdateUser
        Updates the password for an existing user in the credential store.

        .PARAMETER RemoveUser
        Removes a user from the secure local credential store.

        .PARAMETER Pass
        The password to store. Accepts either a PS-SecureString object or a plain text string (which is immediately encrypted).

        .PARAMETER NewConn
        Switch parameter to initiate the creation of a new connection bookmark.

        .PARAMETER RemoveConn
        Switch parameter to initiate the removal of an existing connection bookmark.

        .PARAMETER Name
        The shortcut name for the existing or new connection bookmark (e.g., "pi-local").

        .PARAMETER Serv
        The server address or IP for the new connection bookmark.

        .PARAMETER User
        The username to associate with the new connection bookmark.

        .PARAMETER SshKey
        The absolute path to an SSH private key file to use for the bookmark (Optional).

        .PARAMETER List
        Lists stored data. Accepted values are 'users', 'conns', 'connections', or 'bookmarks'.

        .EXAMPLE
        # Add a user with a plain text password (encrypts automatically)
        GabeSSH -AddUser "admin" -pass "MySecretPassword123!"

        .EXAMPLE
        # Create a bookmark using the stored user credentials
        GabeSSH -NewConn -name "pi-local" -serv "192.168.1.50" -user "gabe"
        
        .EXAMPLE
        # Create a bookmark using an SSH Private Key
        GabeSSH -NewConn -name "aws-server" -serv "ec2.aws.com" -user "admin" -sshKey "C:\keys\mykey.pem"
        
        .EXAMPLE
        # Remove an existing bookmark
        GabeSSH -RemoveConn -name "aws-server"

        .EXAMPLE
        # Run a command via direct connection
        $result = GabeSSH gabe@192.168.1.50 -cmd "uptime"

        .EXAMPLE
        # Run a command and capture output
        $result = GabeSSH gabe@192.168.1.50 -cmd "uptime"
        Write-Host "Exit Code: $($result.exitCode)"
        Write-Host "Data: $($result.response)"
        
        .EXAMPLE
        # Run a command via a saved bookmark
        $result = GabeSSH -conn "pi-local" -cmd "ls -la /var/log"

        .EXAMPLE
        # List all connection bookmarks
        GabeSSH -list conns

        .NOTES
        Data is stored securely in $env:APPDATA\GabeSSH. Passwords are bound to your specific Windows user profile via DPAPI.
    #>

    [CmdletBinding(DefaultParameterSetName = 'DirectConnect')]
    param(
        # --- Direct Connection ---
        [Parameter(ParameterSetName = 'DirectConnect', Position = 0, Mandatory = $true)]
        [string]$Target,

        # --- Bookmark Connection ---
        [Parameter(ParameterSetName = 'BookmarkConnect', Mandatory = $true)]
        [string]$Conn,

        # --- Command Execution ---
        [Parameter(ParameterSetName = 'DirectConnect')]
        [Parameter(ParameterSetName = 'BookmarkConnect')]
        [string]$Cmd,

        # --- User Credential Management ---
        [Parameter(ParameterSetName = 'AddUser', Mandatory = $true)]
        [string]$AddUser,

        [Parameter(ParameterSetName = 'UpdateUser', Mandatory = $true)]
        [string]$UpdateUser,

        [Parameter(ParameterSetName = 'RemoveUser', Mandatory = $true)]
        [string]$RemoveUser,

        [Parameter(ParameterSetName = 'AddUser', Mandatory = $true)]
        [Parameter(ParameterSetName = 'UpdateUser', Mandatory = $true)]
        [object]$Pass,

        # --- Bookmark Management ---
        [Parameter(ParameterSetName = 'NewConn', Mandatory = $true)]
        [switch]$NewConn,

        [Parameter(ParameterSetName = 'RemoveConn', Mandatory = $true)]
        [switch]$RemoveConn,

        [Parameter(ParameterSetName = 'NewConn', Mandatory = $true)]
        [Parameter(ParameterSetName = 'RemoveConn', Mandatory = $true)]
        [string]$Name,

        [Parameter(ParameterSetName = 'NewConn', Mandatory = $true)]
        [string]$Serv,

        [Parameter(ParameterSetName = 'NewConn', Mandatory = $true)]
        [string]$User,

        [Parameter(ParameterSetName = 'NewConn')]
        [string]$SshKey,

        # --- Listing Management ---
        [Parameter(ParameterSetName = 'List', Mandatory = $true)]
        [ValidateSet('users', 'conns', 'connections', 'bookmarks', IgnoreCase = $true)]
        [string]$List
    )

    # Storage paths
    $configDir = Join-Path $env:APPDATA "GabeSSH"
    $usersFile = Join-Path $configDir "users.txt"
    $bookmarksFile = Join-Path $configDir "bookmarks.json"

    # Initialize configuration directory and files securely
    if (-not (Test-Path $configDir)) { New-Item -ItemType Directory -Path $configDir -Force | Out-Null }
    if (-not (Test-Path $usersFile)) { Set-Content -Path $usersFile -Value "" }
    if (-not (Test-Path $bookmarksFile)) { Set-Content -Path $bookmarksFile -Value "{}" }

    # Helper: Get Users Hashmap
    $getUsers = {
        $map = @{}
        Get-Content $usersFile | ForEach-Object {
            if ($_ -match "^(.+?)=(.*)$") { $map[$matches[1]] = $matches[2] }
        }
        return $map
    }

    # Helper: Save Users Hashmap
    $saveUsers = {
        param($map)
        $lines = @()
        foreach ($k in $map.Keys) { $lines += "$k=$($map[$k])" }
        Set-Content -Path $usersFile -Value $lines
    }

    # Helper: Extract plain text, encrypt using DPAPI
    $encryptPass = {
        param($rawPass)
        $secureStr = $null
        if ($rawPass -is [System.Security.SecureString]) {
            $secureStr = $rawPass
        } else {
            $secureStr = ConvertTo-SecureString -String $rawPass -AsPlainText -Force
        }
        return ConvertFrom-SecureString -SecureString $secureStr
    }

    # Helper: Decrypt DPAPI string to plain text
    $decryptPass = {
        param($encrypted)
        $secureStr = ConvertTo-SecureString -String $encrypted
        $ptr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secureStr)
        $plain = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($ptr)
        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
        return $plain
    }

    # Action Router
    switch ($PSCmdlet.ParameterSetName) {
        "List" {
            if ($list -eq 'users') {
                $map = & $getUsers
                if ($map.Keys.Count -eq 0) {
                    Write-Warning "No stored users found."
                } else {
                    $map.Keys | Sort-Object
                }
            } else {
                # conns, connections, bookmarks
                $bmarks = @{}
                $jsonContent = Get-Content $bookmarksFile | Out-String | ConvertFrom-Json
                if ($jsonContent) {
                    $jsonContent.psobject.properties | ForEach-Object { $bmarks[$_.Name] = $_.Value }
                }
                
                if ($bmarks.Keys.Count -eq 0) {
                    Write-Warning "No bookmarks found."
                } else {
                    $map = & $getUsers
                    $results = foreach ($k in $bmarks.Keys | Sort-Object) {
                        $b = $bmarks[$k]
                        $methods = @()
                        if ($map.ContainsKey($b.user)) { $methods += "userstore" }
                        if ($b.sshKey) { $methods += "sshkey" }
                        if ($methods.Count -eq 0) { $methods += "manual" }
                        
                        [PSCustomObject]@{
                            Bookmark = $k
                            Server   = $b.serv
                            User     = $b.user
                            Logon    = ($methods -join ", ")
                        }
                    }
                    $results | Format-Table -AutoSize
                }
            }
            return
        }
        "AddUser" {
            $map = & $getUsers
            if ($map.ContainsKey($addUser)) { Write-Warning "User '$addUser' already exists. Use -updateUser to change it."; return }
            $map[$addUser] = & $encryptPass $pass
            & $saveUsers $map
            Write-Host "Success: Stored encrypted credentials for user '$addUser'." -ForegroundColor Green
            return
        }
        "UpdateUser" {
            $map = & $getUsers
            if (-not $map.ContainsKey($updateUser)) { Write-Warning "User '$updateUser' not found."; return }
            $map[$updateUser] = & $encryptPass $pass
            & $saveUsers $map
            Write-Host "Success: Updated encrypted credentials for user '$updateUser'." -ForegroundColor Green
            return
        }
        "RemoveUser" {
            $map = & $getUsers
            if (-not $map.ContainsKey($removeUser)) { Write-Warning "User '$removeUser' not found."; return }
            $map.Remove($removeUser)
            & $saveUsers $map
            Write-Host "Success: Removed credentials for user '$removeUser'." -ForegroundColor Green
            return
        }
        "NewConn" {
            $bmarks = @{}
            $jsonContent = Get-Content $bookmarksFile | Out-String | ConvertFrom-Json
            if ($jsonContent) {
                $jsonContent.psobject.properties | ForEach-Object { $bmarks[$_.Name] = $_.Value }
            }
            
            $bmarks[$name] = @{
                serv = $serv
                user = $user
                sshKey = $sshKey
            }
            $bmarks | ConvertTo-Json -Depth 5 | Set-Content $bookmarksFile
            Write-Host "Success: Bookmark '$name' created." -ForegroundColor Green
            return
        }
        "RemoveConn" {
            $bmarks = @{}
            $jsonContent = Get-Content $bookmarksFile | Out-String | ConvertFrom-Json
            if ($jsonContent) {
                $jsonContent.psobject.properties | ForEach-Object { $bmarks[$_.Name] = $_.Value }
            }
            
            if (-not $bmarks.ContainsKey($name)) { 
                Write-Warning "Bookmark '$name' not found."
                return 
            }
            
            $bmarks.Remove($name)
            
            # Save it back (handle empty JSON object edge case)
            if ($bmarks.Keys.Count -eq 0) {
                Set-Content -Path $bookmarksFile -Value "{}"
            } else {
                $bmarks | ConvertTo-Json -Depth 5 | Set-Content $bookmarksFile
            }
            Write-Host "Success: Bookmark '$name' removed." -ForegroundColor Green
            return
        }
        "DirectConnect" {
            $parts = $Target -split "@"
            if ($parts.Length -ne 2) { Write-Error "Target must be in format user@server"; return }
            $tgtUser = $parts[0]
            $tgtServ = $parts[1]
            $tgtKey = $null
        }
        "BookmarkConnect" {
            $bmarks = @{}
            $jsonContent = Get-Content $bookmarksFile | Out-String | ConvertFrom-Json
            if ($jsonContent) {
                $jsonContent.psobject.properties | ForEach-Object { $bmarks[$_.Name] = $_.Value }
            }
            
            if (-not $bmarks.ContainsKey($conn)) { Write-Error "Bookmark '$conn' not found."; return }
            $tgtUser = $bmarks[$conn].user
            $tgtServ = $bmarks[$conn].serv
            $tgtKey = $bmarks[$conn].sshKey
        }
    }

    # SSH Execution Context
    if ($PSCmdlet.ParameterSetName -in @('DirectConnect', 'BookmarkConnect')) {
        $map = & $getUsers
        $plainPass = $null
        
        if ($map.ContainsKey($tgtUser)) {
            $plainPass = & $decryptPass $map[$tgtUser]
        }

        $exitCode = 0
        $output = $null

        try {
            if ($plainPass -and -not $tgtKey) {
                $env:SSHPASS = $plainPass
                
                if ($cmd) {
                    $output = sshpass -e ssh "$tgtUser@$tgtServ" $cmd 2>&1
                } else {
                    sshpass -e ssh "$tgtUser@$tgtServ"
                }
            } else {
                $argsList = @()
                if ($tgtKey) { $argsList += "-i"; $argsList += $tgtKey }
                $argsList += "$tgtUser@$tgtServ"
                
                if ($cmd) {
                    $argsList += $cmd
                    $output = & ssh $argsList 2>&1
                } else {
                    & ssh $argsList
                }
            }
        } finally {
            $env:SSHPASS = $null
        }

        $exitCode = $LASTEXITCODE

        if ($cmd) {
            return [PSCustomObject]@{
                exitCode = $exitCode
                response = ($output -join "`n")
            }
        }
    }
}

Export-ModuleMember -Function GabeSSH
'@

# install/update the module
Set-Content -Path $psm1Path -Value $moduleCode
Import-Module GabeSSH -Force
Write-Host "GabeSSH Module Installed/Updated Successfully!" -ForegroundColor Cyan

# run dependencies check
if ($checkDependencies -eq $true) {
    . $dependenciesScriptPath 
}

# copy MD documentation file (if any)
Write-Host "Run 'Get-Help GabeSSH' for Documentation and Usage samples." -f 6
if ($hasMDfile) {
    copy-item -Path $mdFilePath -Destination $gabeSshPath
    Write-Host "Review MD Documentation file for detailed usage: `n> $gabeSshPath\$(Split-Path $mdFilePath -Leaf)" -f 6
}
