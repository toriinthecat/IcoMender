<#
.SYNOPSIS
    Brings back missing desktop and Start menu icons of Steam games.

.DESCRIPTION
    Looks at your Steam game shortcuts, finds the ones whose icon file is
    missing or broken, and puts the original icon back. The icon comes from
    Steam or from the installed game itself. Nothing is upscaled or redrawn,
    and the shortcuts themselves are never changed.

.PARAMETER ShortcutFolder
    Folders or shortcut files to check. Default: desktop, Start menu, taskbar.

.PARAMETER MinimumIconSize
    Icons at least this large (in pixels) count as high resolution.

.PARAMETER All
    Also fetch icons again that are fine. The old files are backed up first.

.PARAMETER CheckOnly
    Only report. Nothing is downloaded or written.

.PARAMETER Language
    en, ja, zh-Hans, zh-Hant, ko, es, pt, fr, de or ru. Default: language of Windows.

.PARAMETER SteamFolder
    Where Steam is installed, if it is not found by itself.

.PARAMETER Pause
    Wait for Enter at the end. IcoMender.cmd uses this.

.EXAMPLE
    .\IcoMender.ps1

.EXAMPLE
    .\IcoMender.ps1 -ShortcutFolder "D:\My shortcuts" -CheckOnly

.NOTES
    Exit codes: 0 = all fine, 10 = some icons are still missing, 11 = could not run.
    Copyright (c) 2026 Toriinthecat. MIT License.
    Not affiliated with Valve. Steam is a trademark of Valve Corporation.
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)]
    [string[]]$ShortcutFolder,

    [ValidateRange(16, 256)]
    [int]$MinimumIconSize = 128,

    [switch]$All,
    [switch]$CheckOnly,

    [ValidateSet('en', 'ja', 'zh-Hans', 'zh-Hant', 'ko', 'es', 'pt', 'fr', 'de', 'ru')]
    [string]$Language,

    [string]$SteamFolder,
    [switch]$Pause
)

$ErrorActionPreference = 'Stop'
$IcoMenderVersion = '1.0.0'

# ============================================================
# Texts
# ============================================================

$Texts = @{
    'en'      = @{
        Scanning = 'Checking your Steam game shortcuts...'
        Found = 'Steam shortcuts: {0}'
        Ok = 'OK'; Left = '(left as they are)'
        Missing = 'Missing icon'; Other = 'Not supported'
        OtherNote = '(no Steam icon is set in the shortcut)'
        Fixed = 'Fixed'; FixedSmall = 'Fixed (only a small icon exists)'
        Failed = 'Not fixed'
        NoIcon = 'no icon found. Install the game, then run this again'
        Network = 'could not connect. Check your internet connection'
        Write = 'could not write the icon file: {0}'
        Done = 'Done. Icons fixed: {0}'
        DonePartly = 'Icons fixed: {0}. Not fixed: {1}'
        Nothing = 'All icons are fine. There is nothing to fix.'
        CheckOnly = 'Check only. Nothing was changed.'
        Blank = 'If an icon is still blank, restart your PC.'
        None = 'No Steam game shortcuts were found.'
        Drop = 'Are they in another folder? Drag that folder onto IcoMender.cmd.'
        NoFolder = 'Not found: {0}'
        Backup = 'The old icons were saved here: {0}'
        Close = 'Press Enter to close'
        Error = 'Something went wrong: {0}'
    }
    'ja'      = @{
        Scanning = 'Steam のショートカットを調べています...'
        Found = 'Steam のショートカット：{0} 個'
        Ok = '問題なし'; Left = '（そのままにします）'
        Missing = 'アイコンなし'; Other = '対象外'
        OtherNote = '（Steam のアイコンが設定されていません）'
        Fixed = '直しました'; FixedSmall = '直しました（小さいアイコンしかありません）'
        Failed = '直せませんでした'
        NoIcon = 'アイコンが見つかりません。ゲームをインストールしてから、もう一度実行してください'
        Network = '接続できません。インターネットの接続を確かめてください'
        Write = 'アイコンのファイルに書き込めません：{0}'
        Done = '終わりました。{0} 個直しました。'
        DonePartly = '{0} 個直しました。{1} 個は直せませんでした。'
        Nothing = 'アイコンはすべて無事です。直すものはありません。'
        CheckOnly = '調べただけです。何も変えていません。'
        Blank = 'アイコンが白いままなら、PC を再起動してください。'
        None = 'Steam のショートカットが見つかりませんでした。'
        Drop = '別のフォルダにあるときは、そのフォルダを IcoMender.cmd の上へドラッグしてください。'
        NoFolder = '見つかりません：{0}'
        Backup = '前のアイコンはここに残しました：{0}'
        Close = 'Enter キーで閉じます'
        Error = '問題が起きました：{0}'
    }
    'zh-Hans' = @{
        Scanning = '正在检查 Steam 游戏快捷方式...'
        Found = 'Steam 快捷方式：{0} 个'
        Ok = '正常'; Left = '（保持不变）'
        Missing = '图标缺失'; Other = '不支持'
        OtherNote = '（快捷方式中未设置 Steam 图标）'
        Fixed = '已修复'; FixedSmall = '已修复（只有小尺寸图标）'
        Failed = '未能修复'
        NoIcon = '找不到图标。请先安装该游戏，然后重新运行'
        Network = '无法连接。请检查网络连接'
        Write = '无法写入图标文件：{0}'
        Done = '完成。已修复 {0} 个图标。'
        DonePartly = '已修复 {0} 个，未能修复 {1} 个。'
        Nothing = '所有图标都正常，无需修复。'
        CheckOnly = '仅检查，未做任何更改。'
        Blank = '如果图标仍为空白，请重启电脑。'
        None = '未找到 Steam 游戏快捷方式。'
        Drop = '如果它们在其他文件夹中，请将该文件夹拖到 IcoMender.cmd 上。'
        NoFolder = '找不到：{0}'
        Backup = '原来的图标已保存到：{0}'
        Close = '按 Enter 键关闭'
        Error = '出现问题：{0}'
    }
    'zh-Hant' = @{
        Scanning = '正在檢查 Steam 遊戲捷徑...'
        Found = 'Steam 捷徑：{0} 個'
        Ok = '正常'; Left = '（維持不變）'
        Missing = '圖示遺失'; Other = '不支援'
        OtherNote = '（捷徑中未設定 Steam 圖示）'
        Fixed = '已修復'; FixedSmall = '已修復（只有小尺寸圖示）'
        Failed = '無法修復'
        NoIcon = '找不到圖示。請先安裝該遊戲，然後重新執行'
        Network = '無法連線。請檢查網路連線'
        Write = '無法寫入圖示檔案：{0}'
        Done = '完成。已修復 {0} 個圖示。'
        DonePartly = '已修復 {0} 個，無法修復 {1} 個。'
        Nothing = '所有圖示都正常，不需要修復。'
        CheckOnly = '僅檢查，未做任何變更。'
        Blank = '如果圖示仍為空白，請重新啟動電腦。'
        None = '找不到 Steam 遊戲捷徑。'
        Drop = '如果它們在其他資料夾中，請將該資料夾拖曳到 IcoMender.cmd 上。'
        NoFolder = '找不到：{0}'
        Backup = '原本的圖示已儲存到：{0}'
        Close = '按 Enter 鍵關閉'
        Error = '發生問題：{0}'
    }
    'ko'      = @{
        Scanning = 'Steam 게임 바로 가기를 확인하고 있습니다...'
        Found = 'Steam 바로 가기: {0}개'
        Ok = '정상'; Left = '(그대로 둡니다)'
        Missing = '아이콘 없음'; Other = '지원 안 함'
        OtherNote = '(바로 가기에 Steam 아이콘이 설정되어 있지 않습니다)'
        Fixed = '복구했습니다'; FixedSmall = '복구했습니다(작은 아이콘만 있습니다)'
        Failed = '복구하지 못했습니다'
        NoIcon = '아이콘을 찾을 수 없습니다. 게임을 설치한 뒤 다시 실행하세요'
        Network = '연결할 수 없습니다. 인터넷 연결을 확인하세요'
        Write = '아이콘 파일에 쓸 수 없습니다: {0}'
        Done = '완료했습니다. 복구한 아이콘: {0}개'
        DonePartly = '복구: {0}개, 실패: {1}개'
        Nothing = '모든 아이콘이 정상입니다. 복구할 것이 없습니다.'
        CheckOnly = '확인만 했습니다. 변경한 것은 없습니다.'
        Blank = '아이콘이 계속 비어 있으면 PC를 다시 시작하세요.'
        None = 'Steam 게임 바로 가기를 찾지 못했습니다.'
        Drop = '다른 폴더에 있다면 그 폴더를 IcoMender.cmd 위로 끌어다 놓으세요.'
        NoFolder = '찾을 수 없음: {0}'
        Backup = '이전 아이콘을 저장한 곳: {0}'
        Close = 'Enter 키를 누르면 닫힙니다'
        Error = '문제가 발생했습니다: {0}'
    }
    'es'      = @{
        Scanning = 'Comprobando los accesos directos de Steam...'
        Found = 'Accesos directos de Steam: {0}'
        Ok = 'Correctos'; Left = '(se dejan como están)'
        Missing = 'Sin icono'; Other = 'No compatibles'
        OtherNote = '(el acceso directo no tiene un icono de Steam)'
        Fixed = 'Reparado'; FixedSmall = 'Reparado (solo existe un icono pequeño)'
        Failed = 'No reparado'
        NoIcon = 'no se encontró el icono. Instala el juego y vuelve a ejecutar esto'
        Network = 'no se pudo conectar. Comprueba tu conexión a Internet'
        Write = 'no se pudo escribir el archivo del icono: {0}'
        Done = 'Listo. Iconos reparados: {0}'
        DonePartly = 'Iconos reparados: {0}. Sin reparar: {1}'
        Nothing = 'Todos los iconos están bien. No hay nada que reparar.'
        CheckOnly = 'Solo comprobación. No se ha cambiado nada.'
        Blank = 'Si algún icono sigue en blanco, reinicia el PC.'
        None = 'No se encontraron accesos directos de juegos de Steam.'
        Drop = '¿Están en otra carpeta? Arrástrala sobre IcoMender.cmd.'
        NoFolder = 'No se encontró: {0}'
        Backup = 'Los iconos anteriores se guardaron aquí: {0}'
        Close = 'Pulsa Intro para cerrar'
        Error = 'Algo ha fallado: {0}'
    }
    'pt'      = @{
        Scanning = 'Verificando os atalhos de jogos da Steam...'
        Found = 'Atalhos da Steam: {0}'
        Ok = 'Em ordem'; Left = '(não serão alterados)'
        Missing = 'Sem ícone'; Other = 'Não compatíveis'
        OtherNote = '(o atalho não tem um ícone da Steam)'
        Fixed = 'Corrigido'; FixedSmall = 'Corrigido (só existe um ícone pequeno)'
        Failed = 'Não corrigido'
        NoIcon = 'ícone não encontrado. Instale o jogo e execute de novo'
        Network = 'não foi possível conectar. Verifique sua conexão com a internet'
        Write = 'não foi possível gravar o arquivo do ícone: {0}'
        Done = 'Pronto. Ícones corrigidos: {0}'
        DonePartly = 'Ícones corrigidos: {0}. Não corrigidos: {1}'
        Nothing = 'Todos os ícones estão em ordem. Não há nada para corrigir.'
        CheckOnly = 'Apenas verificação. Nada foi alterado.'
        Blank = 'Se algum ícone continuar em branco, reinicie o PC.'
        None = 'Nenhum atalho de jogo da Steam foi encontrado.'
        Drop = 'Estão em outra pasta? Arraste-a para cima do IcoMender.cmd.'
        NoFolder = 'Não encontrado: {0}'
        Backup = 'Os ícones anteriores foram salvos aqui: {0}'
        Close = 'Pressione Enter para fechar'
        Error = 'Algo deu errado: {0}'
    }
    'fr'      = @{
        Scanning = 'Vérification des raccourcis de jeux Steam...'
        Found = 'Raccourcis Steam : {0}'
        Ok = 'Corrects'; Left = '(laissés tels quels)'
        Missing = 'Icône absente'; Other = 'Non pris en charge'
        OtherNote = '(aucune icône Steam dans le raccourci)'
        Fixed = 'Réparé'; FixedSmall = 'Réparé (seule une petite icône existe)'
        Failed = 'Non réparé'
        NoIcon = 'icône introuvable. Installez le jeu, puis relancez'
        Network = 'connexion impossible. Vérifiez votre connexion Internet'
        Write = 'impossible d''écrire le fichier de l''icône : {0}'
        Done = 'Terminé. Icônes réparées : {0}'
        DonePartly = 'Icônes réparées : {0}. Non réparées : {1}'
        Nothing = 'Toutes les icônes sont correctes. Rien à réparer.'
        CheckOnly = 'Vérification seule. Rien n''a été modifié.'
        Blank = 'Si une icône reste vide, redémarrez le PC.'
        None = 'Aucun raccourci de jeu Steam trouvé.'
        Drop = 'Ils sont dans un autre dossier ? Faites-le glisser sur IcoMender.cmd.'
        NoFolder = 'Introuvable : {0}'
        Backup = 'Les anciennes icônes sont enregistrées ici : {0}'
        Close = 'Appuyez sur Entrée pour fermer'
        Error = 'Un problème est survenu : {0}'
    }
    'de'      = @{
        Scanning = 'Steam-Verknüpfungen werden geprüft...'
        Found = 'Steam-Verknüpfungen: {0}'
        Ok = 'In Ordnung'; Left = '(bleiben unverändert)'
        Missing = 'Symbol fehlt'; Other = 'Nicht unterstützt'
        OtherNote = '(in der Verknüpfung ist kein Steam-Symbol eingetragen)'
        Fixed = 'Repariert'; FixedSmall = 'Repariert (es gibt nur ein kleines Symbol)'
        Failed = 'Nicht repariert'
        NoIcon = 'kein Symbol gefunden. Installiere das Spiel und starte dies erneut'
        Network = 'keine Verbindung. Prüfe deine Internetverbindung'
        Write = 'die Symboldatei konnte nicht geschrieben werden: {0}'
        Done = 'Fertig. Reparierte Symbole: {0}'
        DonePartly = 'Reparierte Symbole: {0}. Nicht repariert: {1}'
        Nothing = 'Alle Symbole sind in Ordnung. Es gibt nichts zu reparieren.'
        CheckOnly = 'Nur geprüft. Es wurde nichts geändert.'
        Blank = 'Falls ein Symbol leer bleibt, starte den PC neu.'
        None = 'Keine Verknüpfungen zu Steam-Spielen gefunden.'
        Drop = 'Liegen sie in einem anderen Ordner? Ziehe ihn auf IcoMender.cmd.'
        NoFolder = 'Nicht gefunden: {0}'
        Backup = 'Die alten Symbole wurden hier gesichert: {0}'
        Close = 'Zum Schließen die Eingabetaste drücken'
        Error = 'Etwas ist schiefgelaufen: {0}'
    }
    'ru'      = @{
        Scanning = 'Проверка ярлыков игр Steam...'
        Found = 'Ярлыков Steam: {0}'
        Ok = 'В порядке'; Left = '(не изменяются)'
        Missing = 'Нет значка'; Other = 'Не поддерживается'
        OtherNote = '(в ярлыке не указан значок Steam)'
        Fixed = 'Исправлено'; FixedSmall = 'Исправлено (есть только маленький значок)'
        Failed = 'Не исправлено'
        NoIcon = 'значок не найден. Установите игру и запустите снова'
        Network = 'нет соединения. Проверьте подключение к интернету'
        Write = 'не удалось записать файл значка: {0}'
        Done = 'Готово. Исправлено значков: {0}'
        DonePartly = 'Исправлено значков: {0}. Не исправлено: {1}'
        Nothing = 'Все значки в порядке. Исправлять нечего.'
        CheckOnly = 'Только проверка. Ничего не изменено.'
        Blank = 'Если значок всё ещё пустой, перезагрузите компьютер.'
        None = 'Ярлыки игр Steam не найдены.'
        Drop = 'Они в другой папке? Перетащите её на IcoMender.cmd.'
        NoFolder = 'Не найдено: {0}'
        Backup = 'Прежние значки сохранены здесь: {0}'
        Close = 'Нажмите Enter, чтобы закрыть'
        Error = 'Произошла ошибка: {0}'
    }
}

function Resolve-Language {
    param([string]$CultureName)

    if ($CultureName -match '^zh') {
        if ($CultureName -match 'Hant|TW|HK|MO') { return 'zh-Hant' }
        return 'zh-Hans'
    }
    $two = ($CultureName -split '-')[0].ToLowerInvariant()
    if ($Texts.ContainsKey($two)) { return $two }
    return 'en'
}

# Get-UICulture is no use here: in a UTF-8 console, 5.1 says English everywhere.
function Get-WindowsLanguage {
    try { Resolve-Language ([Globalization.CultureInfo]::GetCultureInfo([int][IcoMender.Windows]::GetUserDefaultUILanguage()).Name) }
    catch { Resolve-Language (Get-UICulture).Name }
}

# ============================================================
# Native helpers (C# 5, so that Windows PowerShell 5.1 can compile it)
# ============================================================

$NativeSource = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
using System.Text;

namespace IcoMender
{
    public class IconData
    {
        public byte[] Data;
        public int MaxSize;
        public int ImageCount;
    }

    public static class Windows
    {
        [DllImport("kernel32.dll")]
        public static extern ushort GetUserDefaultUILanguage();
    }

    public static class Ico
    {
        // Largest size in an .ico file, or 0 if the file is broken.
        public static int MaxSize(byte[] d)
        {
            if (d == null || d.Length < 22) return 0;
            if (BitConverter.ToUInt16(d, 0) != 0 || BitConverter.ToUInt16(d, 2) != 1) return 0;
            int count = BitConverter.ToUInt16(d, 4);
            if (count == 0 || 6 + 16L * count > d.Length) return 0;

            int max = 0;
            for (int i = 0; i < count; i++)
            {
                int p = 6 + 16 * i;
                long len = BitConverter.ToUInt32(d, p + 8);
                long off = BitConverter.ToUInt32(d, p + 12);
                if (off + len > d.Length) return 0;      // cut off
                if (len < 40) continue;
                uint head = BitConverter.ToUInt32(d, (int)off);
                bool png = head == 0x474E5089;
                bool bmp = head >= 40 && head <= 124;
                if (!png && !bmp) continue;
                int w = d[p] == 0 ? 256 : d[p];
                int h = d[p + 1] == 0 ? 256 : d[p + 1];
                max = Math.Max(max, Math.Max(w, h));
            }
            return max;
        }
    }

    public static class ExeIcon
    {
        static readonly IntPtr RT_ICON = (IntPtr)3;
        static readonly IntPtr RT_GROUP_ICON = (IntPtr)14;

        delegate bool EnumProc(IntPtr module, IntPtr type, IntPtr name, IntPtr param);

        [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
        static extern IntPtr LoadLibraryExW(string file, IntPtr reserved, uint flags);
        [DllImport("kernel32.dll")]
        static extern bool FreeLibrary(IntPtr module);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        static extern bool EnumResourceNamesW(IntPtr module, IntPtr type, EnumProc proc, IntPtr param);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        static extern IntPtr FindResourceW(IntPtr module, IntPtr name, IntPtr type);
        [DllImport("kernel32.dll")]
        static extern IntPtr LoadResource(IntPtr module, IntPtr info);
        [DllImport("kernel32.dll")]
        static extern IntPtr LockResource(IntPtr data);
        [DllImport("kernel32.dll")]
        static extern uint SizeofResource(IntPtr module, IntPtr info);

        static byte[] Read(IntPtr module, IntPtr name, IntPtr type)
        {
            IntPtr info = FindResourceW(module, name, type);
            if (info == IntPtr.Zero) return null;
            uint size = SizeofResource(module, info);
            IntPtr ptr = LockResource(LoadResource(module, info));
            if (size == 0 || ptr == IntPtr.Zero) return null;
            byte[] data = new byte[size];
            Marshal.Copy(ptr, data, 0, (int)size);
            return data;
        }

        static IconData Build(IntPtr module, byte[] group)
        {
            if (group == null || group.Length < 6) return null;
            int count = BitConverter.ToUInt16(group, 4);
            if (BitConverter.ToUInt16(group, 2) != 1 || count == 0 || group.Length < 6 + 14 * count) return null;

            MemoryStream ms = new MemoryStream();
            BinaryWriter bw = new BinaryWriter(ms);
            bw.Write((ushort)0);
            bw.Write((ushort)1);
            bw.Write((ushort)count);
            List<byte[]> images = new List<byte[]>();
            int offset = 6 + 16 * count;
            for (int i = 0; i < count; i++)
            {
                int p = 6 + 14 * i;
                byte[] image = Read(module, (IntPtr)BitConverter.ToUInt16(group, p + 12), RT_ICON);
                if (image == null) return null;
                images.Add(image);
                bw.Write(group, p, 8);                   // size, colours, planes, bits
                bw.Write((uint)image.Length);
                bw.Write((uint)offset);
                offset += image.Length;
            }
            foreach (byte[] image in images) bw.Write(image);
            bw.Flush();

            IconData r = new IconData();
            r.Data = ms.ToArray();
            r.MaxSize = Ico.MaxSize(r.Data);
            r.ImageCount = count;
            return r.MaxSize == 0 ? null : r;
        }

        // The first icon group is the one Explorer shows. It wins if it is
        // large enough. Otherwise the largest group wins.
        public static IconData Extract(string path, int minimumSize)
        {
            // AS_DATAFILE | AS_IMAGE_RESOURCE: nothing in the file is executed.
            IntPtr module = LoadLibraryExW(path, IntPtr.Zero, 0x22);
            if (module == IntPtr.Zero) return null;
            try
            {
                IconData best = null;
                // Names are only valid inside the callback, so read them there.
                EnumProc proc = delegate(IntPtr m, IntPtr type, IntPtr name, IntPtr param)
                {
                    try
                    {
                        IconData icon = Build(m, Read(m, name, RT_GROUP_ICON));
                        if (icon != null && (best == null || icon.MaxSize > best.MaxSize)) best = icon;
                    }
                    catch (Exception) { }
                    return best == null || best.MaxSize < minimumSize;
                };
                EnumResourceNamesW(module, RT_GROUP_ICON, proc, IntPtr.Zero);
                GC.KeepAlive(proc);
                return best;
            }
            finally { FreeLibrary(module); }
        }
    }

    public class LinkInfo
    {
        public string Target;
        public string Arguments;
        public string Icon;
    }

    public static class Shortcut
    {
        [ComImport, Guid("00021401-0000-0000-C000-000000000046")]
        class ShellLink { }

        [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
        interface IShellLinkW
        {
            void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n, IntPtr fd, uint flags);
            void GetIDList(out IntPtr p);
            void SetIDList(IntPtr p);
            void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n);
            void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string s);
            void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n);
            void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string s);
            void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n);
            void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string s);
            void GetHotkey(out short k);
            void SetHotkey(short k);
            void GetShowCmd(out int c);
            void SetShowCmd(int c);
            void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder s, int n, out int index);
        }

        // WScript.Shell cannot open names outside the system code page. This can.
        public static LinkInfo ReadLnk(string path)
        {
            object o = new ShellLink();
            try
            {
                ((IPersistFile)o).Load(path, 0);
                IShellLinkW link = (IShellLinkW)o;
                LinkInfo r = new LinkInfo();
                StringBuilder s = new StringBuilder(2048);
                link.GetPath(s, s.Capacity, IntPtr.Zero, 4);
                r.Target = s.ToString();
                s = new StringBuilder(4096);
                link.GetArguments(s, s.Capacity);
                r.Arguments = s.ToString();
                s = new StringBuilder(2048);
                int index;
                link.GetIconLocation(s, s.Capacity, out index);
                r.Icon = s.ToString();
                return r;
            }
            finally { Marshal.ReleaseComObject(o); }
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        static extern uint GetPrivateProfileStringW(string section, string key, string def, StringBuilder s, uint n, string file);

        // Reads a .url file the way Explorer does, so the encoding always matches.
        public static string ReadUrl(string path, string key)
        {
            StringBuilder s = new StringBuilder(4096);
            GetPrivateProfileStringW("InternetShortcut", key, "", s, (uint)s.Capacity, path);
            return s.ToString();
        }

        [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
        static extern void SHChangeNotify(int e, uint flags, string a, IntPtr b);
        [DllImport("shell32.dll", EntryPoint = "SHChangeNotify")]
        static extern void SHChangeNotifyAll(int e, uint flags, IntPtr a, IntPtr b);

        public static void RefreshItem(string path) { SHChangeNotify(0x2000, 5, path, IntPtr.Zero); }
        public static void RefreshAll() { SHChangeNotifyAll(0x08000000, 0, IntPtr.Zero, IntPtr.Zero); }
    }

    // Steam\appcache\appinfo.vdf: the local list of games. Only "clienticon" is read.
    public static class AppInfo
    {
        public static Dictionary<uint, string> ReadClientIcons(string path)
        {
            Dictionary<uint, string> result = new Dictionary<uint, string>();
            using (FileStream fs = new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            using (BinaryReader r = new BinaryReader(fs))
            {
                uint magic = r.ReadUInt32();
                int version = (int)(magic & 0xFF);
                if (magic >> 8 != 0x075644 || version < 0x27 || version > 0x29) return result;
                r.ReadUInt32();

                string[] keys = null;
                if (version == 0x29)
                {
                    long table = r.ReadInt64();
                    long back = fs.Position;
                    fs.Position = table;
                    keys = new string[r.ReadInt32()];
                    for (int i = 0; i < keys.Length; i++) keys[i] = Text(r);
                    fs.Position = back;
                }

                int header = version == 0x27 ? 40 : 60;
                while (true)
                {
                    uint app = r.ReadUInt32();
                    if (app == 0) break;
                    uint size = r.ReadUInt32();
                    long next = fs.Position + size;
                    byte[] body = r.ReadBytes((int)size);
                    if (body.Length < header) break;
                    try
                    {
                        using (BinaryReader b = new BinaryReader(new MemoryStream(body, header, body.Length - header)))
                        {
                            string icon = null;
                            Walk(b, keys, 0, false, ref icon);
                            if (icon != null) result[app] = icon;
                        }
                    }
                    catch (Exception) { }                // one odd entry must not stop the rest
                    fs.Position = next;
                }
            }
            return result;
        }

        static string Text(BinaryReader r)
        {
            List<byte> b = new List<byte>();
            byte c;
            while ((c = r.ReadByte()) != 0) b.Add(c);
            return Encoding.UTF8.GetString(b.ToArray());
        }

        static void Walk(BinaryReader r, string[] keys, int depth, bool common, ref string icon)
        {
            while (r.BaseStream.Position < r.BaseStream.Length)
            {
                byte type = r.ReadByte();
                if (type == 8) return;
                string key = keys == null ? Text(r) : keys[r.ReadInt32()];
                if (type == 0) Walk(r, keys, depth + 1, depth == 1 && key == "common", ref icon);
                else if (type == 1)
                {
                    string value = Text(r);
                    if (common && key == "clienticon") icon = value;
                }
                else if (type == 2 || type == 3 || type == 4 || type == 6) r.ReadInt32();
                else if (type == 7 || type == 10) r.ReadInt64();
                else throw new InvalidDataException();
            }
        }
    }
}
'@

# ============================================================
# Steam and its games
# ============================================================

function Get-SteamRoot {
    $candidates = @($SteamFolder)
    foreach ($entry in @(
            @('HKCU:\Software\Valve\Steam', 'SteamPath'),
            @('HKLM:\SOFTWARE\WOW6432Node\Valve\Steam', 'InstallPath'),
            @('HKLM:\SOFTWARE\Valve\Steam', 'InstallPath'))) {
        try { $candidates += (Get-ItemProperty $entry[0] -ErrorAction Stop).($entry[1]) } catch { Write-Verbose "No $($entry[0])" }
    }
    $candidates += "${env:ProgramFiles(x86)}\Steam", "$env:ProgramFiles\Steam"

    foreach ($c in $candidates) {
        if ($c -and (Test-Path -LiteralPath (Join-Path $c 'steamapps'))) {
            return [IO.Path]::GetFullPath($c).TrimEnd('\')
        }
    }
}

function Get-SteamLibraries {
    param([string]$SteamRoot)

    $list = @(Join-Path $SteamRoot 'steamapps')
    $vdf = Join-Path $SteamRoot 'steamapps\libraryfolders.vdf'
    if (Test-Path -LiteralPath $vdf) {
        # Steam writes UTF-8. ReadAllText expects that, Get-Content in 5.1 does not.
        foreach ($m in [regex]::Matches([IO.File]::ReadAllText($vdf), '"path"\s+"([^"]+)"')) {
            $list += [IO.Path]::Combine($m.Groups[1].Value.Replace('\\', '\'), 'steamapps')
        }
    }
    $list | Where-Object { [IO.Directory]::Exists($_) } | Sort-Object -Unique
}

function Get-GamePath {
    param([string]$AppId, [string[]]$Libraries)

    foreach ($lib in $Libraries) {
        $manifest = Join-Path $lib "appmanifest_$AppId.acf"
        if (-not (Test-Path -LiteralPath $manifest)) { continue }
        $m = [regex]::Match([IO.File]::ReadAllText($manifest), '"installdir"\s+"([^"]+)"')
        if ($m.Success) {
            $path = Join-Path $lib ('common\' + $m.Groups[1].Value)
            if (Test-Path -LiteralPath $path) { return $path }
        }
    }
}

# Helper programs whose icon is not the icon of the game.
$HelperExe = '(?i)(unins|crash|report(er)?\b|^eac|_eac|easyanticheat|battleye|^beservice|redist|dxsetup|setup|steamservice|cefprocess|subprocess|prereq|dotnet|launchhelper)'

function Get-GameExeIcon {
    param([string]$GamePath, [int]$MinimumSize)

    $best = $null
    foreach ($exe in Get-ChildItem -LiteralPath $GamePath -Filter *.exe -File -Recurse -ErrorAction SilentlyContinue) {
        if ($exe.Name -match $HelperExe) { continue }
        $icon = [IcoMender.ExeIcon]::Extract($exe.FullName, $MinimumSize)
        if (-not $icon) { continue }
        # Larger icon, then nearer to the top folder, then more sizes, then larger program.
        $depth = $exe.FullName.Substring($GamePath.Length).Trim('\').Split('\').Count
        $score = $icon.MaxSize * 1e6 - $depth * 1e4 + [Math]::Min($icon.ImageCount, 30) * 1e3 + [Math]::Min($exe.Length / 1MB, 999)
        if (-not $best -or $score -gt $best.Score) {
            $best = [pscustomobject]@{ Data = $icon.Data; Size = $icon.MaxSize; Score = $score; Source = $exe.FullName }
        }
    }
    $best
}

# ============================================================
# Download (image servers of Steam only)
# ============================================================

$IconServers = @(
    'https://shared.fastly.steamstatic.com/community_assets/images/apps'
    'https://shared.akamai.steamstatic.com/community_assets/images/apps'
    'https://cdn.cloudflare.steamstatic.com/steamcommunity/public/images/apps'
)
$script:Offline = $false

# Returns the bytes, or nothing. Sets $script:Offline if no server answered at all.
function Get-SteamIcon {
    param([string]$AppId, [string]$Hash)

    if ($script:Offline) { return }
    $answered = $false
    foreach ($server in $IconServers) {
        $url = "$server/$AppId/$Hash.ico"
        $response = $null
        try {
            $request = [Net.WebRequest]::Create($url)
            $request.Timeout = 15000
            $request.ReadWriteTimeout = 15000
            $request.UserAgent = "IcoMender/$IcoMenderVersion"
            $response = $request.GetResponse()
            $answered = $true
            $memory = New-Object IO.MemoryStream
            $stream = $response.GetResponseStream()
            $buffer = New-Object byte[] 65536
            while (($n = $stream.Read($buffer, 0, $buffer.Length)) -gt 0) {
                $memory.Write($buffer, 0, $n)
                if ($memory.Length -gt 16MB) { throw 'Too large' }
            }
            $bytes = $memory.ToArray()
            if ([IcoMender.Ico]::MaxSize($bytes) -gt 0) {
                Write-Verbose "Got $url"
                return , $bytes
            }
        }
        catch {
            $e = $_.Exception
            while ($e -and $e -isnot [Net.WebException]) { $e = $e.InnerException }
            if ($e -and $e.Response) { $answered = $true }
            Write-Verbose "$url : $($_.Exception.Message)"
        }
        finally { if ($response) { $response.Dispose() } }
    }
    if (-not $answered) { $script:Offline = $true }
}

# ============================================================
# Shortcuts
# ============================================================

function Get-DefaultFolders {
    foreach ($name in 'DesktopDirectory', 'CommonDesktopDirectory', 'Programs', 'CommonPrograms') {
        [Environment]::GetFolderPath($name)
    }
    Join-Path $env:APPDATA 'Microsoft\Internet Explorer\Quick Launch\User Pinned'
}

# Reads one shortcut. Returns nothing if it does not start a Steam game.
function Read-Shortcut {
    param([IO.FileInfo]$File)

    if ($File.Extension -ieq '.url') {
        $command = [IcoMender.Shortcut]::ReadUrl($File.FullName, 'URL')
        $icon = [IcoMender.Shortcut]::ReadUrl($File.FullName, 'IconFile')
    }
    else {
        $link = [IcoMender.Shortcut]::ReadLnk($File.FullName)
        $command = $link.Target + ' ' + $link.Arguments
        $icon = $link.Icon
    }

    if ($command -notmatch '(?i)(?:steam://(?:rungameid|run|launch)/|steam\.exe"?\s.*-applaunch\s+)(\d+)') { return }
    $appId = $Matches[1]

    $icon = [Environment]::ExpandEnvironmentVariables($icon.Trim().Trim('"'))
    # Only ever touch Steam's own icon folder on a local drive. A prepared
    # shortcut must not be able to point the tool at any other file.
    $ok = $icon -match '(?i)^[a-z]:\\(?:.*\\)?steam\\games\\([0-9a-f]{40})\.ico$' -and $icon -notmatch '\\\.\.?\\'
    $hash = if ($ok) { $Matches[1].ToLowerInvariant() }
    # Ids above 32 bits are games the user added to Steam by hand.
    if ($appId.Length -gt 10 -or [uint64]$appId -gt [uint32]::MaxValue) { $ok = $false }

    [pscustomobject]@{
        Name = $File.BaseName; File = $File.FullName; AppId = $appId
        Icon = $icon; Hash = $hash; Supported = $ok
    }
}

function Get-IconFileSize {
    param([string]$Path)
    try { [IcoMender.Ico]::MaxSize([IO.File]::ReadAllBytes($Path)) } catch { 0 }
}

# ============================================================
# Repair
# ============================================================

# Finds the best original icon. Returns @{ Data; Size; Source } or nothing.
function Find-Icon {
    param($Item, $Context)

    $small = $null
    $hashes = @($Item.Hash)
    # The developer may have changed the icon since the shortcut was made.
    $current = $Context.ClientIcons[[uint32]$Item.AppId]
    if ($current -match '^[0-9a-fA-F]{40}$' -and $current -ne $Item.Hash) { $hashes += $current.ToLowerInvariant() }

    foreach ($hash in $hashes) {
        $bytes = $null
        if ($hash -ne $Item.Hash) {
            $local = Join-Path (Split-Path -Parent $Item.Icon) "$hash.ico"
            if ((Get-IconFileSize $local) -ge $MinimumIconSize) { $bytes = [IO.File]::ReadAllBytes($local) }
        }
        if (-not $bytes) { $bytes = Get-SteamIcon -AppId $Item.AppId -Hash $hash }
        if (-not $bytes) { continue }
        $found = [pscustomobject]@{ Data = $bytes; Size = [IcoMender.Ico]::MaxSize($bytes); Source = "Steam $hash" }
        if ($found.Size -ge $MinimumIconSize) { return $found }
        if (-not $small -or $found.Size -gt $small.Size) { $small = $found }
    }

    $game = Get-GamePath -AppId $Item.AppId -Libraries $Context.Libraries
    if ($game) {
        $exe = Get-GameExeIcon -GamePath $game -MinimumSize $MinimumIconSize
        if ($exe -and ($exe.Size -ge $MinimumIconSize -or -not $small)) { return $exe }
    }
    $small
}

function Save-Icon {
    param([string]$Path, [byte[]]$Data, [string]$BackupFolder)

    [void][IO.Directory]::CreateDirectory((Split-Path -Parent $Path))
    if (Test-Path -LiteralPath $Path) {
        [void][IO.Directory]::CreateDirectory($BackupFolder)
        Copy-Item -LiteralPath $Path -Destination $BackupFolder -Force
        $script:BackedUp = $true
    }
    # Write beside it first, so a stop half way never leaves a broken icon.
    $temp = "$Path.$PID.tmp"
    try {
        [IO.File]::WriteAllBytes($temp, $Data)
        Move-Item -LiteralPath $temp -Destination $Path -Force
    }
    finally { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
}

# ============================================================
# Screen
# ============================================================

function Get-TextWidth {
    param([string]$Text)
    $Text.Length + [regex]::Matches($Text, '[\u1100-\u115F\u2E80-\uA4CF\uAC00-\uD7A3\uF900-\uFAFF\uFE30-\uFE6F\uFF00-\uFF60\uFFE0-\uFFE6]').Count
}

function Write-Counts {
    param([object[]]$Rows)
    $Rows = @($Rows | Where-Object { $_.Count -gt 0 })
    $width = ($Rows | ForEach-Object { Get-TextWidth $_.Label } | Measure-Object -Maximum).Maximum
    foreach ($row in $Rows) {
        $pad = ' ' * ($width - (Get-TextWidth $row.Label))
        Write-Host ('  {0}{1}  {2,4}  {3}' -f $row.Label, $pad, $row.Count, $row.Note).TrimEnd() -ForegroundColor $row.Color
    }
}

# ============================================================
# Main
# ============================================================

function Invoke-IcoMender {
    $script:Offline = $false
    $script:BackedUp = $false
    if ($ExecutionContext.SessionState.LanguageMode -ne 'FullLanguage') { throw 'PowerShell is restricted on this PC (Constrained Language Mode).' }
    if (-not ('IcoMender.Ico' -as [type])) { Add-Type -TypeDefinition $NativeSource -Language CSharp }
    if (-not $Language) { $Language = Get-WindowsLanguage }
    $T = $Texts[$Language]

    Write-Host ''
    Write-Host "IcoMender $IcoMenderVersion" -ForegroundColor Cyan
    Write-Host ''
    Write-Host $T.Scanning

    # Windows PowerShell 5.1 may still start with old protocols only.
    if ($PSVersionTable.PSVersion.Major -lt 6) {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    }

    # --- Collect ---
    $files = @()
    $given = @($ShortcutFolder | ForEach-Object { "$_".Trim('"', ' ') } | Where-Object { $_ })
    $folders = if ($given) { $given } else { Get-DefaultFolders }
    foreach ($folder in $folders) {
        if (-not $folder) { continue }
        if (-not (Test-Path -LiteralPath $folder)) {
            if ($given) { Write-Host ($T.NoFolder -f $folder) -ForegroundColor Yellow }
            continue
        }
        $files += Get-ChildItem -LiteralPath $folder -File -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Extension -in '.url', '.lnk' }
    }
    $items = @(foreach ($file in $files | Sort-Object FullName -Unique) {
            try { Read-Shortcut $file } catch { Write-Verbose "$($file.Name): $($_.Exception.Message)" }
        })

    if (-not $items) {
        Write-Host ''
        Write-Host $T.None -ForegroundColor Yellow
        Write-Host $T.Drop
        return 0
    }

    # --- Check ---
    $other = @($items | Where-Object { -not $_.Supported })
    $known = @($items | Where-Object { $_.Supported })
    $broken = @($known | Where-Object { (Get-IconFileSize $_.Icon) -eq 0 })
    $fine = $known.Count - $broken.Count
    $todo = if ($All) { $known } else { $broken }

    Write-Host ($T.Found -f $items.Count)
    Write-Host ''
    Write-Counts @(
        @{ Label = $T.Ok; Count = $fine; Note = $(if (-not $All) { $T.Left }); Color = 'Gray' }
        @{ Label = $T.Missing; Count = $broken.Count; Color = 'Yellow' }
        @{ Label = $T.Other; Count = $other.Count; Note = $T.OtherNote; Color = 'DarkGray' }
    )
    Write-Host ''

    if ($CheckOnly) {
        foreach ($name in $broken.Name | Sort-Object -Unique) { Write-Host "  $name" }
        Write-Host $T.CheckOnly
        if ($broken) { return 10 }
        return 0
    }
    if (-not $todo) {
        Write-Host $T.Nothing -ForegroundColor Green
        Write-Host $T.Blank
        return 0
    }

    # --- Repair ---
    $steam = Get-SteamRoot
    $context = @{ Libraries = @(); ClientIcons = @{} }
    if ($steam) {
        Write-Verbose "Steam: $steam"
        $context.Libraries = @(Get-SteamLibraries $steam)
        try { $context.ClientIcons = [IcoMender.AppInfo]::ReadClientIcons((Join-Path $steam 'appcache\appinfo.vdf')) }
        catch { Write-Verbose "appinfo.vdf: $($_.Exception.Message)" }
    }
    $backup = Join-Path $env:LOCALAPPDATA ('IcoMender\backup\' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $fixed = 0
    $failed = 0

    # Several shortcuts can share one icon file. Fetch it once.
    foreach ($group in $todo | Group-Object Icon) {
        $item = $group.Group[0]
        Write-Host ('  ' + (($group.Group.Name | Sort-Object -Unique) -join ' / ') + '   ') -NoNewline
        try {
            $icon = Find-Icon -Item $item -Context $context
            if (-not $icon) {
                $failed += $group.Count
                $why = if ($script:Offline) { $T.Network } else { $T.NoIcon }
                Write-Host "$($T.Failed): $why" -ForegroundColor Red
                continue
            }
            Write-Verbose "$($icon.Source) ($($icon.Size)px)"
            Save-Icon -Path $item.Icon -Data $icon.Data -BackupFolder $backup
            $fixed += $group.Count
            if ($icon.Size -ge $MinimumIconSize) { Write-Host $T.Fixed -ForegroundColor Green }
            else { Write-Host $T.FixedSmall -ForegroundColor Green }
            foreach ($shortcut in $group.Group) { [IcoMender.Shortcut]::RefreshItem($shortcut.File) }
        }
        catch {
            $failed += $group.Count
            Write-Host "$($T.Failed): $($T.Write -f $_.Exception.Message)" -ForegroundColor Red
        }
    }

    Write-Host ''
    if ($failed) { Write-Host ($T.DonePartly -f $fixed, $failed) -ForegroundColor Yellow }
    else { Write-Host ($T.Done -f $fixed) -ForegroundColor Green }
    if ($script:BackedUp) { Write-Host ($T.Backup -f $backup) }
    if ($fixed) {
        [IcoMender.Shortcut]::RefreshAll()
        try { Start-Process "$env:SystemRoot\System32\ie4uinit.exe" -ArgumentList '-show' -WindowStyle Hidden } catch { Write-Verbose 'ie4uinit is not available' }
        Write-Host $T.Blank
    }
    if ($failed) { return 10 }
    return 0
}

# Dot-sourcing (". .\IcoMender.ps1") only loads the functions. The tests use that.
if ($MyInvocation.InvocationName -ne '.') {
    $code = 11
    try { $code = Invoke-IcoMender }
    catch { $failure = $_ }
    if (-not $Language) { $Language = Get-WindowsLanguage }
    if ($failure) { Write-Host ($Texts[$Language].Error -f $failure.Exception.Message) -ForegroundColor Red }
    if ($Pause) {
        Write-Host ''
        Write-Host $Texts[$Language].Close -NoNewline
        [void][Console]::ReadLine()
    }
    exit $code
}
