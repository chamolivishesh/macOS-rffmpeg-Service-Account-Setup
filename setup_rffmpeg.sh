#!/bin/bash

# Ensure script is run with sudo/root privileges
if [ "$EUID" -ne 0 ]; then
    echo "[-] Error: This script must be run with sudo or as root."
    echo "    Usage: sudo $0 --create [OPTIONS]"
    exit 1
fi

# Default values for least-privilege service account
USERNAME="rffmpeg"
USERCOMMENT="FFmpeg Remote Executor"
USERHOME="/var/empty"
USERSHELL="/bin/bash"
CUSTOM_UID=""
CREATE_USER=false

# Help Dialog Function
usage() {
    echo "=== macOS rffmpeg Service Account Setup ==="
    echo ""
    echo "This program doesn't create a macOS native service account by default"
    echo "since it is difficult to enable SSH on a specific service account. If"
    echo "you still want to create a native service account, specify 'uid' flag and"
    echo "provide a value less than 500 ('450' recommended)."
    echo ""
    echo "==========================================="
    echo ""
    echo "Usage: sudo $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -c, --create          Create user with default least-privilege settings"
    echo "  -u, --uid <UID>       Specify a custom system UID (default 2000)"
    echo "  -h, --help            Display this help dialog"
    echo ""
    echo "Examples:"
    echo "  sudo $0 --create"
    echo "  sudo $0 --create --uid 501"
}

# Check for no arguments (invalid option)
if [ "$#" -eq 0 ]; then
    usage
#    echo "[-] Error: Invalid option. No arguments provided."
#    echo "    Usage: sudo $0 --create [-u UID] [-h]"
#    echo "    Use --help for usage details."
    exit 1
fi

# Parse command line flags
while [[ "$#" -gt 0 ]]; do
    case $1 in
        -c|--create)
            CREATE_USER=true
            shift
            ;;
        -u|--uid)
            CUSTOM_UID="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "[-] Error: Invalid option '$1'."
            echo "    Use --help for usage details."
            exit 1
            ;;
    esac
done

# Ensure create action was specified
if [ "$CREATE_USER" = false ]; then
    echo "[-] Error: Action flag '--create' (-c) is required."
    echo "    Use --help for usage details."
    exit 1
fi

echo "=== macOS rffmpeg Service Account Setup ==="
echo ""

# 1. Check if user already exists
if id "$USERNAME" &>/dev/null; then
    echo "[!] User '$USERNAME' already exists on this system."
    read -p "Do you want to delete the existing '$USERNAME' user? (y/N): " DELETE_USER
    if [[ "$DELETE_USER" =~ ^[Yy]$ ]]; then
        echo "[+] Deleting existing user '$USERNAME'..."
        dscl . -delete /Users/$USERNAME
        # Also clean up any accidental group memberships if present
        dscl . -delete /Groups/admin GroupMembership $USERNAME &>/dev/null
        dscl . -delete /Groups/wheel GroupMembership $USERNAME &>/dev/null
        echo "[✔] User deleted successfully."
        echo "Exiting as requested. Please re-run the script if you want to create a new rffmpeg user."
        exit 0
    else
        echo "Aborting."
        exit 0
    fi
fi

# 2. Determine UID (Custom or Auto-assigned)
if [ -n "$CUSTOM_UID" ]; then
    USERID="$CUSTOM_UID"
    if dscl . -search /Users UniqueID "$USERID" | grep -q "$USERID"; then
        echo "[!] Warning: UID $USERID is already in use on this system."
    fi
    echo "[+] Using specified system UID: $USERID"
else
    USERID=2000
    while dscl . -search /Users UniqueID "$USERID" | grep -q "$USERID"; do
        USERID=$((USERID + 1))
    done
    echo "[+] Selected available system UID: $USERID"
fi

# 3. Create user via dscl with least privileges (No admin/wheel membership)
echo "[+] Creating user record with least privileges..."
dscl . -create /Users/$USERNAME
dscl . -create /Users/$USERNAME RealName "$USERCOMMENT"
dscl . -create /Users/$USERNAME UniqueID "$USERID"
dscl . -create /Users/$USERNAME PrimaryGroupID 20  # Staff group (gid 20)
dscl . -create /Users/$USERNAME UserShell "$USERSHELL"
dscl . -create /Users/$USERNAME NFSHomeDirectory "$USERHOME"

# Ensure explicit least privilege (remove from admin/wheel if ever accidentally placed)
dscl . -delete /Groups/admin GroupMembership $USERNAME &>/dev/null
dscl . -delete /Groups/wheel GroupMembership $USERNAME &>/dev/null
echo "[✔] User '$USERNAME' created with standard least privileges (non-admin, no sudo)."

# 4. Set password using standard passwd command
echo ""
echo "=== Password Configuration ==="
echo "Please set a secure password for the '$USERNAME' account:"
passwd "$USERNAME"

# 5. Check FFmpeg installation
echo ""
echo "=== FFmpeg Validation ==="
if command -v ffmpeg &>/dev/null; then
    FFMPEG_PATH=$(which ffmpeg)
    echo "[✔] FFmpeg is installed at: $FFMPEG_PATH"
else
    echo "[!] Warning: 'ffmpeg' was not found in the global PATH."
    echo "    Make sure FFmpeg is installed (e.g., via Homebrew: 'brew install ffmpeg')"
fi

echo ""
echo "=== Setup Complete! ==="
echo "Service account '$USERNAME' has been created successfully."
echo ""
echo "[!] NEXT STEPS - MANUAL SSH CONFIGURATION:"
echo "    To grant SSH access exclusively to '$USERNAME' (and remove all other unauthorized users):"
echo "    1. Open **System Settings** on your Mac."
echo "    2. Go to **General > Sharing** and turn on **Remote Login** (if not already enabled)."
echo "    3. Click the **Info (i)** button next to Remote Login."
echo "    4. Under **Allow access for**, select **Only these users**."
echo "    5. Click the **+** (plus) button and add only the '$USERNAME' account (and your admin account if needed), removing all other users to ensure strict least privilege."
