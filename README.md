# macOS rffmpeg Service Account Setup

A Bash script that creates a dedicated, least-privilege `rffmpeg` service account on macOS for running FFmpeg remotely (using the Mac's processing power).

## Why is this required?

Application servers such as **Jellyfin** running on low-end hardware (or in Docker/OrbStack) can use your Mac's raw processing power for performing FFmpeg tasks remotely over the network such as video transcoding, remuxing, and hardware-accelerated media processing.

Instead of allowing a remote application or service to access your Mac using a personal or administrator account, this script creates a dedicated `rffmpeg` account with minimal privileges.

Link to [rffmpeg](https://github.com/joshuaboniface/rffmpeg)

## Features

- Creates the `rffmpeg` account with non-admin, non-sudo privileges.
- Automatically selects an available UID starting at `2000`.
- Supports specifying a custom UID.
- Uses `/var/empty` as the account home directory.
- Prompts for the account password.
- Checks whether FFmpeg is installed.
- Removes accidental `admin` or `wheel` group membership.
- Provides instructions for restricting SSH access to the account.

## Usage

Run the script as `root` or with `sudo`:

```bash
sudo ./rffmpeg-setup.sh --create
```

### Options

```text
-c, --create       Create the rffmpeg service account
-u, --uid <UID>    Specify a custom UID
-h, --help         Show the help message
```

Example with a custom UID:

```bash
sudo ./rffmpeg-setup.sh --create --uid 450
```

> **Note:** The script creates a standard local macOS user rather than a native macOS service account. Use a UID below `500` when a system-style UID is required.

## SSH Configuration

After running the script:

1. Open **System Settings → General → Sharing**.
2. Enable **Remote Login**.
3. Click the **Info (i)** button.
4. Select **Only these users** under **Allow access for**.
5. Add `rffmpeg` and any required administrative account.

## Requirements

- macOS
- Bash
- `sudo` / root privileges
- FFmpeg

## Security

The `rffmpeg` account is created without `admin` or `wheel` membership and does not receive `sudo` privileges.

Review your SSH configuration and FFmpeg execution environment before exposing the account to remote clients.


## Future Updates

- Automatic creation of an SSH key pair for the `rffmpeg` account.
- Automatic configuration of SSH key-based authentication.
- Streamline the setup for remote FFmpeg clients such as Jellyfin.
