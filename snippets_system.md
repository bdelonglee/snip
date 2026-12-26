#### SYSTEM Echo my Public IP
curl http://ipecho.net/plain; echo


#### SYSTEM Linux Distro Infos
cat /etc/*-release


#### SYSTEM BASH CUT string length from left side
### echo "Hello World" | cut -c -4
## Hello World --> Hell
cut -c -4


#### SYSTEM BASH check if a file exists
if [[ -f /etc/resolv.conf ]]; then
    echo "/etc/resolv.conf exist"
fi


#### SYSTEM macOS Flush DNS cache
sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder


#### SYSTEM macOS Remove quarantine from an app
## "App is damaged / can't be opened" after download
xattr -dr com.apple.quarantine "/Applications/App Name.app"


#### SYSTEM macOS Get bundle id of an app
osascript -e 'id of app "Rex"'


#### SYSTEM macOS Reset a privacy permission
## after an app update breaks Accessibility; get the id with the snippet above
tccutil reset Accessibility com.example.app


#### SYSTEM macOS Show hidden files in Finder
## or just press cmd-shift-dot in a Finder window
defaults write com.apple.finder AppleShowAllFiles -bool true; killall Finder


#### SYSTEM macOS Local IP address
ipconfig getifaddr en0


#### SYSTEM macOS Hardware and serial number
system_profiler SPHardwareDataType


#### SYSTEM macOS List and eject disks
diskutil list
diskutil eject /dev/disk4


#### SYSTEM macOS Rebuild Spotlight index
sudo mdutil -E /


#### SYSTEM Which process uses a port
lsof -nP -iTCP:8080 -sTCP:LISTEN


#### SYSTEM Kill the process on a port
kill $(lsof -t -iTCP:8080 -sTCP:LISTEN)


#### SYSTEM Kill a process by name
pkill -f "process name"


#### SYSTEM Folder sizes sorted
du -sh * | sort -h


#### SYSTEM Twenty biggest files under here
find . -type f -exec du -h {} + | sort -h | tail -20


#### SYSTEM Free disk space
df -h


#### SYSTEM rsync copy with progress
## trailing slash on src = copy its CONTENT, without = copy the folder itself
## add -n for a dry run, --delete to mirror
rsync -avh --progress src/ dst/


#### SYSTEM tar create and extract
tar -czf archive.tar.gz folder
tar -xzf archive.tar.gz


#### SYSTEM Checksum of a file
shasum -a 256 file.exr


#### SYSTEM Run a command detached with a log
nohup command > ~/cmd.log 2>&1 &


#### SYSTEM Repeat a command every 2 seconds
## macOS has no watch by default
while sleep 2; do clear; df -h; done


#### SYSTEM SSH new key and copy to server
ssh-keygen -t ed25519 -C "me@mac"
ssh-copy-id user@host


#### SYSTEM SSH tunnel a remote port
## then open http://localhost:8080
ssh -N -L 8080:localhost:80 user@host


#### SYSTEM chmod numbers reminder
## 7=rwx 6=rw- 5=r-x 4=r-- ; order = owner group others
chmod 755 script.sh
chmod 644 file.txt


#### SYSTEM Exit code of the last command
echo $?


#### SYSTEM Brewfile check drift
## missing or outdated packages, then unlisted ones
brew bundle check --global --verbose
brew bundle cleanup --global


#### SYSTEM chezmoi status and diff
## empty status = in sync
chezmoi status
chezmoi diff


#### SYSTEM chezmoi save a live file
## existing file / new file
chezmoi re-add ~/.zshrc
chezmoi add ~/.config/app/config


#### SYSTEM Restart a brew service
brew services list
brew services restart borders
