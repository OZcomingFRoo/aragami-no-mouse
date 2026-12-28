param([string]$Action, [string]$GameDir = '')
# No Mouse for Aragami (2016). Edits your own copy of Assembly-CSharp.dll; contains no game files.
$ErrorActionPreference = 'Stop'

$source = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text.RegularExpressions;

public static class AragamiPatcher
{
    // SHA-256 of Assembly-CSharp.dll in every supported state.
    // Index: 0 = original, 1 = controller fix, 2 = no mouse, 3 = both.
    static readonly string[] Hashes = {
        "c1391aa8f1898211fdbc91d9bd9adc656434840fadee9012ed5625a14f2469f6",
        "235449e71f9ca3c39879df50a1fbc40c86541a9a8e4c00109776e25399a7644a",
        "a7e6d0e6cc9c6c677b4ad757690b8bd397b1dc50aa4b25501ad89594dd539d17",
        "3c450b84ccf8023625fa3b726a28417182eef9460f3dc3b60e0bfe17f324b8ae"
    };

    static string Hash(byte[] data)
    {
        using (SHA256 sha = SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(data)).Replace("-", "").ToLowerInvariant();
    }

    static string FindDll(string dir)
    {
        if (String.IsNullOrEmpty(dir)) return null;
        dir = dir.Trim().Trim('"');
        if (dir.Length == 0) return null;
        try
        {
            string p = Path.Combine(Path.Combine(Path.Combine(dir, "Aragami_Data"), "Managed"), "Assembly-CSharp.dll");
            return File.Exists(p) ? p : null;
        }
        catch (ArgumentException) { return null; }
    }

    static string FindInSteam(string steam)
    {
        if (String.IsNullOrEmpty(steam)) return null;
        List<string> roots = new List<string>();
        roots.Add(steam);
        string vdf = Path.Combine(Path.Combine(steam, "steamapps"), "libraryfolders.vdf");
        if (File.Exists(vdf))
            foreach (Match m in Regex.Matches(File.ReadAllText(vdf), "\"path\"\\s+\"([^\"]+)\""))
                roots.Add(m.Groups[1].Value.Replace("\\\\", "\\"));
        foreach (string r in roots)
        {
            string dll = FindDll(Path.Combine(Path.Combine(Path.Combine(r, "steamapps"), "common"), "Aragami"));
            if (dll != null) return dll;
        }
        return null;
    }

    // Each patch is "offset:hexbytes" or "offset:zeroN" (N zero bytes).
    static List<KeyValuePair<int, byte[]>> Parse(string[] patches)
    {
        List<KeyValuePair<int, byte[]>> list = new List<KeyValuePair<int, byte[]>>();
        foreach (string s in patches)
        {
            string[] p = s.Split(':');
            byte[] b;
            if (p[1].StartsWith("zero")) b = new byte[Int32.Parse(p[1].Substring(4))];
            else
            {
                b = new byte[p[1].Length / 2];
                for (int i = 0; i < b.Length; i++) b[i] = Convert.ToByte(p[1].Substring(i * 2, 2), 16);
            }
            list.Add(new KeyValuePair<int, byte[]>(Convert.ToInt32(p[0], 16), b));
        }
        return list;
    }

    public static int Run(string action, string name, int bit, string[] patches, string gameDir, string steamDir)
    {
        try { return RunInner(action, name, bit, Parse(patches), gameDir, steamDir); }
        catch (UnauthorizedAccessException) { Console.WriteLine("Windows blocked the change. Close Aragami, or run this as administrator."); return 1; }
        catch (IOException e) { Console.WriteLine("Could not read or write the game file. Close Aragami and try again.\n" + e.Message); return 1; }
    }

    static int RunInner(string action, string name, int bit, List<KeyValuePair<int, byte[]>> patches, string gameDir, string steamDir)
    {
        string dll = FindDll(gameDir);
        if (dll == null && String.IsNullOrEmpty(gameDir)) dll = FindInSteam(steamDir);
        if (dll == null)
        {
            Console.WriteLine("Aragami was not found automatically.");
            Console.Write("Paste the folder that contains Aragami.exe, then press Enter: ");
            dll = FindDll(Console.ReadLine());
            if (dll == null) { Console.WriteLine("No Aragami installation there. Nothing was changed."); return 1; }
        }
        Console.WriteLine("Game file: " + dll);
        string backup = dll + ".aragami-mods-backup";
        byte[] data = File.ReadAllBytes(dll);
        int state = Array.IndexOf(Hashes, Hash(data));
        if (state < 0)
        {
            Console.WriteLine("This is a different game version, or another mod changed this file.");
            Console.WriteLine("Nothing was changed.");
            return 1;
        }

        bool install = action == "install";
        if (install == ((state & bit) != 0))
        {
            Console.WriteLine(name + (install ? " is already installed." : " is not installed.") + " Nothing was changed.");
            return 0;
        }

        int target = state ^ bit;
        if (install)
        {
            if (state == 0) File.WriteAllBytes(backup, data);
            foreach (KeyValuePair<int, byte[]> p in patches) Array.Copy(p.Value, 0, data, p.Key, p.Value.Length);
        }
        else
        {
            byte[] orig = File.Exists(backup) ? File.ReadAllBytes(backup) : null;
            if (orig == null || Hash(orig) != Hashes[0])
            {
                Console.WriteLine("The backup is missing. To remove the mod, use Steam:");
                Console.WriteLine("Aragami > Properties > Installed Files > Verify integrity of game files.");
                Console.WriteLine("Nothing was changed.");
                return 1;
            }
            foreach (KeyValuePair<int, byte[]> p in patches) Array.Copy(orig, p.Key, data, p.Key, p.Value.Length);
        }

        if (Hash(data) != Hashes[target]) { Console.WriteLine("Safety check failed. Nothing was changed."); return 1; }
        string tmp = dll + ".tmp";
        try { File.WriteAllBytes(tmp, data); File.Copy(tmp, dll, true); }
        finally { if (File.Exists(tmp)) File.Delete(tmp); }
        if (target == 0 && File.Exists(backup)) File.Delete(backup);
        Console.WriteLine(name + (install ? " installed." : " removed."));
        return 0;
    }
}
'@

# offset:bytes, or offset:zeroN for N zero bytes (IL "nop")
$patches = [string[]]@(
    '0x99e00:zero22',
    '0x99e24:zero31',
    '0x99e43:16',
    '0x99e54:zero30',
    '0x99e72:16',
    '0x99e80:zero244',
    '0x9d6d4:160000000000',
    '0x9d79d:160000000000',
    '0x1da6e4:17',
    '0x1da6ea:16',
    '0x1f219d:17000000000000000000',
    '0x1f2254:17000000000000000000',
    '0x1f22f8:17000000000000000000'
)

try {
    Add-Type -TypeDefinition $source
    $steam = ''
    $key = Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
    if ($key -and $key.SteamPath) { $steam = [string]$key.SteamPath }
    $code = [AragamiPatcher]::Run($Action, 'No Mouse', 2, $patches, $GameDir, $steam)
} catch {
    Write-Host $_.Exception.Message
    $code = 1
}
exit $code
