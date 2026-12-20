# IcoMender

**Brings back the missing icons of your Steam game shortcuts on Windows. One double-click, nothing to install.**

[Download IcoMender.zip](https://github.com/toriinthecat/IcoMender/releases/latest/download/IcoMender.zip) · [日本語の説明](README.ja.md)

Cleanup tools such as BleachBit sometimes delete the icon files of Steam games. The shortcuts on your desktop then turn into blank white pages. IcoMender finds those shortcuts and puts the original icons back.

## How to use

1. Download the ZIP, right-click it and choose **Extract All**.
2. Double-click **IcoMender.cmd**.

```text
Checking your Steam game shortcuts...
Steam shortcuts: 15

  OK              14  (left as they are)
  Missing icon     1

  PlateUp!   Fixed

Done. Icons fixed: 1
If an icon is still blank, restart your PC.
```

It checks your desktop, Start menu and taskbar. If your shortcuts are in another folder, drag that folder onto `IcoMender.cmd`.

The text appears in the language of your Windows: English, 日本語, 简体中文, 繁體中文, 한국어, Español, Português, Français, Deutsch or Русский. Other languages show English.

**Windows shows a warning?** Windows does this for scripts from the internet. The whole program is readable text, so you can open `IcoMender.ps1` in Notepad and look before you run it. If Windows blocks it, right-click the ZIP, choose **Properties**, tick **Unblock**, and extract it again.

## What it does and does not do

- It only repairs icons that are missing or broken. Icons that are fine stay as they are.
- It never changes the shortcuts. It only writes `.ico` files in Steam's own icon folder (`Steam\steam\games`).
- It uses original icons only. Nothing is upscaled, redrawn or generated.
- It needs no administrator rights and no Steam login.
- It contacts Steam's image servers (`*.steamstatic.com`) and nothing else. It sends no information about you. As with any download, the server sees your IP address and which icon is requested.

## Where the icons come from

For each missing icon, IcoMender tries these in order:

1. The icon on Steam's image servers: first the one the shortcut asks for, then the game's current one.
2. The icon inside the installed game's own program file, if Steam only has a small one.
3. The small icon from Steam, at its original size.

If a game only gets a small icon, install the game and run `IcoMender.cmd -All`.

## Options

You need Windows 10 or 11. Windows PowerShell 5.1, which is part of Windows, is enough. PowerShell 7 works too.

```powershell
.\IcoMender.cmd -CheckOnly                       # only report, change nothing
.\IcoMender.cmd -All                             # also renew icons that are fine
.\IcoMender.cmd -ShortcutFolder "D:\Shortcuts"   # check this folder instead
```

| Option | Meaning |
|---|---|
| `-ShortcutFolder <path>` | Folder or shortcut to check, instead of the usual places |
| `-CheckOnly` | Report only. Downloads and writes nothing |
| `-All` | Renew every icon. Old ones are saved in `%LOCALAPPDATA%\IcoMender\backup` |
| `-MinimumIconSize <16-256>` | Size in pixels that counts as high resolution (default 128) |
| `-Language <code>` | `en` `ja` `zh-Hans` `zh-Hant` `ko` `es` `pt` `fr` `de` `ru` |
| `-SteamFolder <path>` | Where Steam is, if it is not found by itself |
| `-Verbose` | Show details |

For use in other scripts, call `IcoMender.ps1` directly. Exit codes: `0` all fine, `10` some icons are still missing, `11` could not run.

## Questions

**An icon is still blank.** Windows remembers old icons. Restart your PC.

**"Not fixed: no icon found".** Steam no longer has that icon. Install the game and run IcoMender again, so it can use the icon inside the game.

**"Not supported".** The shortcut has no Steam icon set, or it is a game you added to Steam by hand. Create the shortcut again in Steam.

**How do I prevent this?** In your cleanup tool, exclude the folder `C:\Program Files (x86)\Steam\steam\games`.

Found a bug? [Open an issue](https://github.com/toriinthecat/IcoMender/issues) or write to support@toriinthecat.com.

## Tests

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tests\run-tests.ps1
```

The tests need no network and no Steam, and they only touch a temporary folder.

## License and trademarks

The code is under the [MIT License](LICENSE). It uses no third-party code.

The license covers the code only. Game icons belong to their owners. None are included here: IcoMender only restores them on your own PC.

IcoMender is an unofficial tool. It is not affiliated with, sponsored by or endorsed by Valve. Steam is a trademark and/or registered trademark of Valve Corporation in the U.S. and/or other countries. All other trademarks are property of their respective owners. Your use of Steam is subject to the [Steam Subscriber Agreement](https://store.steampowered.com/subscriber_agreement/).
