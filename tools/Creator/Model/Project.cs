using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Text.RegularExpressions;

namespace IlManiero.Creator.Model
{
    /// <summary>
    /// Il progetto THE MANOR (MSX2+, assembly): cartella che contiene src/editor.asm e assets/tileset.inc
    /// (prima della rinomina: editor/editor.asm e dist/maniero.rom, ancora accettati).
    /// Livelli = assets/levels/*.lvl, campagna = assets/campaign.bin (segmento 6 della ROM).
    /// </summary>
    public class Project
    {
        public string Root;
        public TileSet Tiles;
        public List<Level> Levels = new List<Level>();
        public Campaign Campaign;
        public FontSet Fonts;
        public SwSpriteSet Sprites;
        public Bitmap[] EnemySprites = new Bitmap[4];   // 0 = segnaposto, 1 soldato, 2 medico, 3 poliziotto
        public Bitmap HeroSprite;

        public string LevelsDir { get { return Path.Combine(Root, "assets", "levels"); } }

        public static bool LooksLikeProject(string dir)
        {
            return dir != null && File.Exists(Path.Combine(dir, "assets", "tileset.inc")) && File.Exists(Path.Combine(SrcDir(dir), "editor.asm"));
        }

        /// <summary>Cartella dei sorgenti Z80: src/ (editor/ nella struttura vecchia).</summary>
        public static string SrcDir(string root)
        {
            string s = Path.Combine(root, "src");
            return File.Exists(Path.Combine(s, "editor.asm")) ? s : Path.Combine(root, "editor");
        }

        /// <summary>ROM del gioco pronta da giocare: dist/manor.rom (dist/maniero.rom nella struttura vecchia).</summary>
        public static string GameRom(string root)
        {
            string r = Path.Combine(root, "dist", "manor.rom");
            return File.Exists(r) || !File.Exists(Path.Combine(root, "dist", "maniero.rom")) ? r : Path.Combine(root, "dist", "maniero.rom");
        }

        public static string FindRoot(string start)
        {
            try
            {
                for (var d = new DirectoryInfo(start); d != null; d = d.Parent)
                    if (LooksLikeProject(d.FullName)) return d.FullName;
            }
            catch { }
            return null;
        }

        public static Project Open(string root)
        {
            var p = new Project { Root = Path.GetFullPath(root) };
            p.Tiles = TileSet.Load(p.Root);
            Directory.CreateDirectory(p.LevelsDir);
            foreach (var f in Directory.GetFiles(p.LevelsDir, "*.lvl").OrderBy(f => f, StringComparer.OrdinalIgnoreCase))
            {
                try { p.Levels.Add(Level.Load(f)); }
                catch (Exception ex) { p.LoadErrors.Add(Path.GetFileName(f) + ": " + ex.Message); }
            }
            p.Campaign = Campaign.Load(p);
            p.Fonts = FontSet.Load(p.Root);
            p.Sprites = SwSpriteSet.Load(p.Root);
            p.LoadSprites();
            p.RefreshSprites();
            return p;
        }

        public List<string> LoadErrors = new List<string>();

        /// <summary>Frame del Maniero (assets/maniero/src/sprite.png, 16 per riga, magenta = trasparente):
        /// soldato 26, medico 64, poliziotto 80, eroe 0 (tools/gen_swsprites.py).</summary>
        void LoadSprites()
        {
            string f = Path.Combine(Root, "assets", "maniero", "src", "sprite.png");
            if (!File.Exists(f)) return;
            using (var src = new Bitmap(f))
            {
                Func<int, Bitmap> cut = n =>
                {
                    var b = new Bitmap(16, 16, PixelFormat.Format32bppArgb);
                    for (int y = 0; y < 16; y++)
                        for (int x = 0; x < 16; x++)
                        {
                            int sx = (n % 16) * 16 + x, sy = (n / 16) * 16 + y;
                            if (sx >= src.Width || sy >= src.Height) continue;
                            var c = src.GetPixel(sx, sy);
                            if (c.A < 128 || (c.R == 255 && c.G == 0 && c.B == 255)) continue;
                            b.SetPixel(x, y, c);
                        }
                    return b;
                };
                EnemySprites[1] = cut(26);
                EnemySprites[2] = cut(64);
                EnemySprites[3] = cut(80);
                HeroSprite = cut(0);
            }
        }

        /// <summary>Sprite della mappa presi dagli sprite software (scheda Sprite), cosi' le modifiche si vedono subito:
        /// primo frame a destra di soldato, medico, poliziotto ed eroe. Senza sprite software restano quelli di sprite.png.</summary>
        public void RefreshSprites()
        {
            if (Sprites == null || !Sprites.Loaded || Tiles == null) return;
            Func<string, Bitmap> img = n => Sprites[n] != null ? Sprites.Image(Sprites[n], Tiles.Pal) : null;
            EnemySprites[1] = img("gob_r0") ?? EnemySprites[1];
            EnemySprites[2] = img("bat_r0") ?? EnemySprites[2];
            EnemySprites[3] = img("pol_r0") ?? EnemySprites[3];
            HeroSprite = img("h1r_idle") ?? HeroSprite;
        }

        /// <summary>Sprite con cui il gioco disegna un nemico (sprite 0 = quello del tipo: goblin = soldato, pipistrello = medico).</summary>
        public Bitmap SpriteFor(int markerTile, int sprite)
        {
            int s = sprite >= 1 && sprite <= 3 ? sprite : markerTile == Tiles.Bat ? 2 : 1;
            return EnemySprites[s];
        }

        public bool AnyDirty { get { return Levels.Any(l => l.Dirty) || (Campaign != null && Campaign.Dirty) || (Tiles != null && Tiles.Dirty) || (Fonts != null && Fonts.Dirty) || (Sprites != null && Sprites.Dirty); } }

        public string NextFreeName(string prefix)
        {
            for (int i = 1; ; i++)
            {
                string n = prefix + i.ToString("00");
                if (!File.Exists(Path.Combine(LevelsDir, n + ".lvl"))) return n;
            }
        }

        public static bool ValidFileName(string n)
        {
            return !string.IsNullOrWhiteSpace(n) && Regex.IsMatch(n, @"^[A-Za-z0-9_\-]{1,40}$");
        }

        /// <summary>Salva il livello e la sua anteprima PNG (come tools/make_levels.py) e aggiorna la campagna se lo contiene.</summary>
        public void SaveLevel(Level l)
        {
            l.SyncStart(Tiles);
            l.Save();
            try { SavePreview(l, Path.ChangeExtension(l.FilePath, ".png")); } catch { }
            if (Campaign != null) Campaign.LevelSaved(l);
        }

        public void SavePreview(Level l, string path)
        {
            int w = Math.Max(16, l.Tall ? Math.Max(32, l.UsedWidth()) : l.UsedWidth());
            w = Math.Min(w, l.W);
            using (var bmp = RenderLevel(l, w, 1, false))
                bmp.Save(path, ImageFormat.Png);
        }

        /// <summary>Immagine del livello (colonne 0..cols-1) con i tile del gioco; con sprites = true i nemici e la partenza
        /// si disegnano con il loro sprite invece del tile marcatore.</summary>
        public Bitmap RenderLevel(Level l, int cols, int zoom, bool sprites)
        {
            var bmp = new Bitmap(cols * 16 * zoom, l.H * 16 * zoom, PixelFormat.Format32bppArgb);
            using (var g = Graphics.FromImage(bmp))
            {
                g.InterpolationMode = System.Drawing.Drawing2D.InterpolationMode.NearestNeighbor;
                g.PixelOffsetMode = System.Drawing.Drawing2D.PixelOffsetMode.Half;
                g.Clear(Tiles.Sky);
                for (int r = 0; r < l.H; r++)
                    for (int c = 0; c < cols; c++)
                    {
                        int t = l[c, r];
                        var rc = new Rectangle(c * 16 * zoom, r * 16 * zoom, 16 * zoom, 16 * zoom);
                        if (sprites && (Tiles.IsEnemy(t) || (t == Tiles.Start && l.EngineStart(Tiles) == new Point(c, r))))
                        {
                            var e = l.EnemyAt(c, r);
                            var img = t == Tiles.Start ? HeroSprite : SpriteFor(t, e != null ? e.Sprite : 0);
                            if (img != null) { g.DrawImage(img, rc); continue; }
                        }
                        if (t != 0 && t < TileSet.MaxIds) g.DrawImage(Tiles.Images[t], rc);
                    }
            }
            return bmp;
        }

        // ------------------------------------------------------------------ impostazioni locali (openMSX)
        public static string SettingsDir
        {
            get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "IlManieroCreator"); }
        }

        public static string GetSetting(string name, string def)
        {
            try
            {
                string f = Path.Combine(SettingsDir, name + ".txt");
                if (File.Exists(f)) { var v = File.ReadAllText(f).Trim(); if (v.Length > 0) return v; }
            }
            catch { }
            return def;
        }

        public static void SetSetting(string name, string value)
        {
            Directory.CreateDirectory(SettingsDir);
            File.WriteAllText(Path.Combine(SettingsDir, name + ".txt"), value ?? "");
        }
    }
}
