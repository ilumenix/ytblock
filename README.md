# ytblock

A simple command-line tool to toggle blocking of distracting websites (e.g. YouTube) by editing /etc/hosts.

It’s designed to be safe, idempotent, and easy to extend.

It's free to use and curbs the temptation to interrupt reading or study time with mindless entertainment. 

Also potentially usable as a "childlock" (unless your children are tech-savvy)

## Features

* Block/unblock with a single command (ytblock on / ytblock off)

* Uses bracketed sections in /etc/hosts so removal is surgical

* Makes timestamped backups before every change

* Idempotent (safe to run repeatedly)

* Domains managed in one place (default list in script or ~/.config/ytblock/domains.txt)

* Optional IPv6 blocking (::1) 

* Status check (ytblock status)

* Aliases for quick toggling (ytoff / yton)

## Installation

Copy the script to /usr/local/bin and make it executable

(Optional) Add quick aliases to your shell:

echo "alias ytoff='ytblock on'"  >> ~/.zshrc
echo "alias yton='ytblock off'"  >> ~/.zshrc
exec zsh -l

## Usage

ytblock on        # add block entries (requires sudo)
ytblock off       # remove block entries (requires sudo)
ytblock status    # show current status
ytblock list      # list domains that would be blocked
ytblock help      # show usage


## Example:

$ ytblock status
Status: UNBLOCKED (no ytblock section found in /etc/hosts)

$ ytblock on
Backup: /etc/hosts.backup.20251009112045
Blocked 7 domain(s) in /etc/hosts.

$ ytblock status
Status: BLOCKED (entries: 7; file: /etc/hosts)

$ ytblock off
Backup: /etc/hosts.backup.20251009112102
YouTube block removed from /etc/hosts.

### Domains

By default, the script blocks:

youtube.com
www.youtube.com
m.youtube.com
youtu.be
i.ytimg.com
s.ytimg.com
yt3.ggpht.com

### Adding custom domains

Create a config file at:

~/.config/ytblock/domains.txt

Add one domain per line. Comments (# ...) and blank lines are ignored.

### Example:

YouTube
youtube.com
www.youtube.com
m.youtube.com
youtu.be

### Social media
twitter.com
x.com
instagram.com

## Backups

Every time ytblock modifies /etc/hosts, it creates a backup:

/etc/hosts.backup.YYYYMMDDHHMMSS

If you ever need to restore:

sudo cp /etc/hosts.backup.20251009112045 /etc/hosts

#### IPv6 blocking

By default, only IPv4 (0.0.0.0) entries are added.

If you also want to block via IPv6 (::1), open the script and set:

IPV6=1

# Security note

Requires sudo because /etc/hosts is root-owned.

Do not add NOPASSWD rules in sudoers for this unless you fully understand the implications! 

# License

MIT — do whatever you want with it.
