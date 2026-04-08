# Easy mac zip

Wraps 7zz (7zip) and zip on macos and gives you simple easy to remember commands. For password protected zips just pass --enc and it'll prompt for a password. To zip something as small as possible pass --max. If you pass --max and --7zip it'll use LZMA2 (7z format) and really compress it (although you'll be left with the less compatible 7z format).

Unzipping is easy just:

`emz unzip <some file>`

And you're done. If it's password protected emz will figure it out and prompt you. Why is this so hard?

Zipping formats supported:

`.zip`, `.7z`

Unzipping formats supported:

`.zip`, `.7z`, `.rar`, `.tar`, `.tar.gz`, `.tgz`, `.tar.bz2`, `.tbz2`, `.tar.xz`, `.txz`, `.tar.zst`, `.tzst`, `.gz`, `.bz2`, `.xz`, `.zst`, `.lzma`, `.z`, `.iso`, `.dmg`, `.cab`, `.msi`, `.rpm`, `.deb`, `.wim`, `.xar`, `.pkg`, `.xip`, `.cpio`, `.arj`, `.lzh`, `.lha`, `.ar`, `.vhd`, `.vhdx`, `.vdi`, `.vmdk`, `.qcow2`, `.apfs`, `.hfs`, `.ntfs`, `.ext`, `.ext2`, `.ext3`, `.ext4`, `.fat`, `.squashfs`, `.udf`, `.cramfs`



