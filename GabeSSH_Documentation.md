# GabeSSH PowerShell Module

`GabeSSH` is a native PowerShell module that provides a secure, streamlined wrapper for SSH and `sshpass`. It allows you to securely store credentials, create connection bookmarks, and execute remote SSH commands non-interactively without leaving plaintext passwords in your scripts.

## Features
- **Direct Execution:** Run SSH commands and capture the output and exit codes as native PowerShell objects.
- **Secure Storage:** Store and update encrypted passwords using Windows DPAPI (Data Protection API) for automated login.
- **Bookmarks:** Save frequently used server details (with or without SSH keys) as quick-access bookmarks.
- **Easy Listing:** View stored users and configured bookmarks at a glance.

---

## Installation 

The module is designed to be installed in your local PowerShell module path so it can be called seamlessly from any terminal window. 

Run the provided installation script in your PowerShell console. Once executed, the module will be available via the `GabeSSH` command.

*(Note: Ensure you have installed the `xhcoding.sshpass-win32` package via `winget` if you are relying on stored passwords for automated logins).*

---

## Usage Guide

### 1. Managing Users and Passwords

Add users by passing a secure string or a plain text password (which the module will immediately encrypt):

```powershell
# Using plain text (will be encrypted on disk)
GabeSSH -addUser "admin" -pass "MySecretPassword123!"

# Using a secure variable prompt
$securePass = Read-Host "Enter Password" -AsSecureString
GabeSSH -addUser "admin" -pass $securePass
```

Update or remove existing users:

```powershell
# Update an existing user's password
GabeSSH -updateUser "admin" -pass "NewSecretPassword456!"

# Remove a user's stored credentials
GabeSSH -removeUser "admin"
```

### 2. Connection Bookmarks

Save server details for quick access later.

```powershell
# Create a bookmark relying on the password stored in userstore
GabeSSH -newConn -name "pi-local" -serv "192.168.1.50" -user "gabe"

# Create a bookmark utilizing an SSH private key
GabeSSH -newConn -name "aws-prod" -serv "ec2.aws.com" -user "ubuntu" -sshKey "C:\keys\prod.pem"
```

### 3. Listing Data

You can list stored data to see available targets and authentication methods.

```powershell
# View saved user credentials
GabeSSH -list users

# View connection bookmarks (displays target info and logon methods)
GabeSSH -list conns
# Aliases: -list connections or -list bookmarks
```

### 4. Connecting and Running Commands

When using the module, you can either jump into an interactive session or run a specific command. If a command is passed via `-cmd`, it returns an object formatted as `@{ exitCode=0; response="output" }`.

**Direct Connections (No Bookmark):**

```powershell
# Interactive Session
GabeSSH gabe@192.168.1.50

# Run a command and capture output
$result = GabeSSH gabe@192.168.1.50 -cmd "uptime"
Write-Host "Exit Code: $($result.exitCode)"
Write-Host "Data: $($result.response)"
```

**Bookmark Connections:**

```powershell
# Interactive Session via bookmark
GabeSSH -conn "pi-local"

# Run a command via bookmark
$result = GabeSSH -conn "pi-local" -cmd "ls -la /var/log"
```

---

## Technical Details
- Password files (`users.txt`) and configuration (`bookmarks.json`) are stored locally in the `$env:APPDATA\GabeSSH` directory.
- Stored credentials are encrypted directly via `.NET SecureString` and DPAPI, binding them to your specific Windows user profile.
- Passwords are provided to `sshpass` using temporary environment variables that are wiped immediately after the execution completes.
