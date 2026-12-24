using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using System.Runtime.CompilerServices;
using System.Text;
using System.Text.RegularExpressions;
using BepInEx;
using BepInEx.Configuration;
using BepInEx.Logging;
using HarmonyLib;
using Newtonsoft.Json;
using TMPro;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TextCore.LowLevel;
using UnityEngine.UI;

namespace ReXiuxianKoreanPatch
{
    public sealed class PatternRule
    {
        public string Pattern { get; set; }
        public string Replacement { get; set; }
        [JsonIgnore] public Regex Compiled { get; set; }
    }

    public sealed class InlineRule
    {
        public string Find { get; set; }
        public string Replace { get; set; }
    }

    [BepInPlugin(PluginGuid, PluginName, PluginVersion)]
    public class KoreanPatchPlugin : BaseUnityPlugin
    {
        public const string PluginGuid = "com.hyupwiki.rexiuxian.koreanpatch";
        public const string PluginName = "Re-xiuxian Legend Korean Patch";
        public const string PluginVersion = "1.1.3";
        internal const int ChoiceLabelMinFontSize = 13;

        internal static ManualLogSource Log;
        internal static string PluginDir;
        internal static bool DumpUntranslated;
        internal static bool ForceJsonMerge;

        internal static readonly Dictionary<string, string> JsonOverrides =
            new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
        internal static readonly Dictionary<string, string> ExactMap =
            new Dictionary<string, string>(StringComparer.Ordinal);
        internal static readonly List<PatternRule> PatternRules = new List<PatternRule>();
        internal static readonly List<InlineRule> InlineRules = new List<InlineRule>();
        internal static readonly Dictionary<string, Texture2D> TextureOverrides =
            new Dictionary<string, Texture2D>(StringComparer.OrdinalIgnoreCase);
        internal static readonly Dictionary<string, Sprite> SpriteCache =
            new Dictionary<string, Sprite>(StringComparer.Ordinal);

        internal static Font KoreanSansFont;
        internal static Font KoreanSerifFont;
        internal static Font KoreanLegacyFont;
        internal static TMP_FontAsset KoreanSansTmp;
        internal static TMP_FontAsset KoreanSerifTmp;

        private static readonly HashSet<string> LoggedUntranslated = new HashSet<string>(StringComparer.Ordinal);
        private static readonly object LogLock = new object();
        private static string _untranslatedLogPath;
        private static bool _fontsInitialized;
        private static KoreanPatchPlugin _instance;

        private sealed class ChoiceLabelState
        {
            public int OriginalFontSize;
        }

        private static readonly ConditionalWeakTable<Text, ChoiceLabelState> ChoiceLabelStates =
            new ConditionalWeakTable<Text, ChoiceLabelState>();
        private static readonly HashSet<Text> PendingChoiceLabelFits = new HashSet<Text>();

        [ThreadStatic]
        internal static bool InTranslate;

        [ThreadStatic]
        internal static bool InSpriteSwap;

        private Harmony _harmony;

        private void Awake()
        {
            _instance = this;
            Log = Logger;
            PluginDir = Path.GetDirectoryName(Info.Location) ?? ".";
            _untranslatedLogPath = Path.Combine(PluginDir, "untranslated.log");

            var cfgDump = Config.Bind("Debug", "DumpUntranslated", false,
                "Log untranslated Chinese UI strings to untranslated.log for QA verification.");
            DumpUntranslated = cfgDump.Value;

            var cfgForceMerge = Config.Bind("Debug", "ForceJsonMerge", false,
                "Merge the game JSON field by field even when it matches the translation source (QA verification).");
            ForceJsonMerge = cfgForceMerge.Value;

            LoadJsonOverrides();
            JsonMerge.Load(Path.Combine(PluginDir, "merge", "index.json"));
            if (JsonMerge.LoadError != null)
                Log.LogWarning($"JSON merge disabled, game JSON kept: {JsonMerge.LoadError}");
            LoadStringTables();
            LoadTextureOverrides();
            TryInitFonts();

            SceneManager.sceneLoaded += OnSceneLoaded;

            _harmony = new Harmony(PluginGuid);
            PatchRegistration.RegisterAll(
                Assembly.GetExecutingAssembly().GetTypes(),
                t => _harmony.CreateClassProcessor(t).Patch(),
                (t, ex) => Log.LogWarning($"Harmony patch skipped for {t.Name}: {ex.Message}"));

            StartCoroutine(DelayedInitialSweep());

            Log.LogInfo(
                $"Korean Patch v{PluginVersion} ready | JSON={JsonOverrides.Count}, Merge={JsonMerge.Count}, " +
                $"Exact={ExactMap.Count}, Patterns={PatternRules.Count}, Inline={InlineRules.Count}, " +
                $"Textures={TextureOverrides.Count}, Fonts={(KoreanSansTmp != null ? "OK" : "DEFERRED")}");
        }

        private System.Collections.IEnumerator DelayedInitialSweep()
        {
            yield return null;
            TryInitFonts();
            InjectIntoAllLoadedTmpFonts();
            SwapAllLoadedImages();
        }

        private void OnSceneLoaded(Scene scene, LoadSceneMode mode)
        {
            TryInitFonts();
            InjectIntoAllLoadedTmpFonts();
            SwapAllLoadedImages();
        }

        private static void LoadJsonOverrides()
        {
            string dir = Path.Combine(PluginDir, "json");
            if (!Directory.Exists(dir)) return;
            foreach (string file in Directory.GetFiles(dir, "*.json"))
            {
                try
                {
                    string key = Path.GetFileNameWithoutExtension(file);
                    string content = File.ReadAllText(file, Encoding.UTF8);
                    JsonOverrides[key] = content;
                }
                catch (Exception ex)
                {
                    Log.LogError($"Failed to load JSON override {file}: {ex.Message}");
                }
            }
        }

        private static void LoadStringTables()
        {
            string dir = Path.Combine(PluginDir, "strings");
            if (!Directory.Exists(dir)) return;

            string exactPath = Path.Combine(dir, "exact.json");
            if (File.Exists(exactPath))
            {
                try
                {
                    var dict = JsonConvert.DeserializeObject<Dictionary<string, string>>(
                        File.ReadAllText(exactPath, Encoding.UTF8));
                    if (dict != null)
                    {
                        foreach (var kv in dict)
                        {
                            if (!string.IsNullOrEmpty(kv.Key) && !string.IsNullOrEmpty(kv.Value))
                                ExactMap[kv.Key] = kv.Value;
                        }
                    }
                }
                catch (Exception ex)
                {
                    Log.LogError($"Failed to load exact.json: {ex.Message}");
                }
            }

            string patPath = Path.Combine(dir, "patterns.json");
            if (File.Exists(patPath))
            {
                try
                {
                    var list = JsonConvert.DeserializeObject<List<PatternRule>>(
                        File.ReadAllText(patPath, Encoding.UTF8));
                    if (list != null)
                    {
                        foreach (var r in list)
                        {
                            if (string.IsNullOrEmpty(r?.Pattern) || r.Replacement == null) continue;
                            r.Compiled = new Regex(r.Pattern, RegexOptions.Compiled | RegexOptions.Singleline);
                            PatternRules.Add(r);
                        }
                    }
                }
                catch (Exception ex)
                {
                    Log.LogError($"Failed to load patterns.json: {ex.Message}");
                }
            }

            string inlinePath = Path.Combine(dir, "inline.json");
            if (File.Exists(inlinePath))
            {
                try
                {
                    var list = JsonConvert.DeserializeObject<List<InlineRule>>(
                        File.ReadAllText(inlinePath, Encoding.UTF8));
                    if (list != null)
                    {
                        foreach (var r in list)
                        {
                            if (!string.IsNullOrEmpty(r?.Find) && r.Replace != null)
                                InlineRules.Add(r);
                        }
                    }
                }
                catch (Exception ex)
                {
                    Log.LogError($"Failed to load inline.json: {ex.Message}");
                }
            }
        }

        private static void LoadTextureFile(string key, string filePath)
        {
            if (string.IsNullOrEmpty(key) || !File.Exists(filePath)) return;
            try
            {
                byte[] bytes = File.ReadAllBytes(filePath);
                var tex = new Texture2D(2, 2, TextureFormat.RGBA32, false);
                tex.name = key;
                tex.hideFlags = HideFlags.HideAndDontSave;
                if (ImageConversion.LoadImage(tex, bytes, false))
                {
                    tex.filterMode = FilterMode.Bilinear;
                    tex.wrapMode = TextureWrapMode.Clamp;
                    TextureOverrides[key] = tex;
                }
            }
            catch (Exception ex)
            {
                Log.LogError($"Failed to load texture {filePath}: {ex.Message}");
            }
        }

        private static void LoadTextureOverrides()
        {
            string dir = Path.Combine(PluginDir, "textures");
            if (!Directory.Exists(dir)) return;

            var loadedFiles = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            string manifestPath = Path.Combine(dir, "manifest.json");
            if (File.Exists(manifestPath))
            {
                try
                {
                    var map = JsonConvert.DeserializeObject<Dictionary<string, string>>(
                        File.ReadAllText(manifestPath, Encoding.UTF8));
                    if (map != null)
                    {
                        foreach (var kv in map)
                        {
                            if (string.IsNullOrEmpty(kv.Key) || string.IsNullOrEmpty(kv.Value)) continue;
                            string full = Path.Combine(dir, kv.Value);
                            if (File.Exists(full))
                            {
                                LoadTextureFile(kv.Key, full);
                                loadedFiles.Add(Path.GetFullPath(full));
                            }
                        }
                    }
                }
                catch (Exception ex)
                {
                    Log.LogError($"Failed to load textures/manifest.json: {ex.Message}");
                }
            }

            foreach (string file in Directory.GetFiles(dir, "*.png"))
            {
                if (loadedFiles.Contains(Path.GetFullPath(file))) continue;
                string key = Path.GetFileNameWithoutExtension(file);
                if (!TextureOverrides.ContainsKey(key))
                    LoadTextureFile(key, file);
            }
        }

        internal static void TryInitFonts()
        {
            if (_fontsInitialized) return;
            try
            {
                string fontsDir = Path.Combine(PluginDir, "fonts");
                string sansPath = Path.Combine(fontsDir, "NotoSansKR-Medium.ttf");
                string serifPath = Path.Combine(fontsDir, "SongMyung-Regular.ttf");

                if (File.Exists(sansPath))
                {
                    KoreanSansFont = new Font(sansPath);
                    KoreanSansFont.hideFlags = HideFlags.HideAndDontSave;
                    KoreanSansTmp = TMP_FontAsset.CreateFontAsset(
                        KoreanSansFont, 90, 9, GlyphRenderMode.SDFAA, 2048, 2048,
                        AtlasPopulationMode.Dynamic, true);
                    if (KoreanSansTmp != null)
                    {
                        KoreanSansTmp.name = "KoreanPatch_NotoSansKR_SDF";
                        KoreanSansTmp.hideFlags = HideFlags.HideAndDontSave;
                        if (KoreanSansTmp.material != null)
                            KoreanSansTmp.material.hideFlags = HideFlags.HideAndDontSave;
                    }
                }

                if (File.Exists(serifPath))
                {
                    KoreanSerifFont = new Font(serifPath);
                    KoreanSerifFont.hideFlags = HideFlags.HideAndDontSave;
                    KoreanSerifTmp = TMP_FontAsset.CreateFontAsset(
                        KoreanSerifFont, 90, 9, GlyphRenderMode.SDFAA, 2048, 2048,
                        AtlasPopulationMode.Dynamic, true);
                    if (KoreanSerifTmp != null)
                    {
                        KoreanSerifTmp.name = "KoreanPatch_SongMyung_SDF";
                        KoreanSerifTmp.hideFlags = HideFlags.HideAndDontSave;
                        if (KoreanSerifTmp.material != null)
                            KoreanSerifTmp.material.hideFlags = HideFlags.HideAndDontSave;
                    }
                }

                if (KoreanLegacyFont == null)
                {
                    KoreanLegacyFont = Font.CreateDynamicFontFromOSFont(
                        new[] { "Malgun Gothic", "맑은 고딕", "NanumGothic", "Gulim", "Arial" }, 24);
                    if (KoreanLegacyFont != null)
                    {
                        KoreanLegacyFont.name = "KoreanPatch_LegacyOSFont";
                        KoreanLegacyFont.hideFlags = HideFlags.HideAndDontSave;
                    }
                }

                if (KoreanSansTmp != null)
                {
                    _fontsInitialized = true;
                    AddToGlobalTmpFallbacks(KoreanSansTmp);
                    if (KoreanSerifTmp != null) AddToGlobalTmpFallbacks(KoreanSerifTmp);
                    InjectIntoAllLoadedTmpFonts();
                }
            }
            catch (Exception ex)
            {
                Log.LogWarning($"Deferred font init exception: {ex.Message}");
            }
        }

        private static void AddToGlobalTmpFallbacks(TMP_FontAsset koFont)
        {
            try
            {
                var list = TMP_Settings.fallbackFontAssets;
                if (list != null && !list.Contains(koFont))
                    list.Add(koFont);
            }
            catch { }
        }

        private static bool IsCalligraphyFont(string fontName)
        {
            if (string.IsNullOrEmpty(fontName)) return false;
            return fontName.IndexOf("楷", StringComparison.Ordinal) >= 0 ||
                   fontName.IndexOf("书", StringComparison.Ordinal) >= 0 ||
                   fontName.IndexOf("标题", StringComparison.Ordinal) >= 0 ||
                   fontName.IndexOf("YingXiong", StringComparison.OrdinalIgnoreCase) >= 0 ||
                   fontName.IndexOf("JianHao", StringComparison.OrdinalIgnoreCase) >= 0;
        }

        internal static void EnsureTmpFallback(TMP_FontAsset fontAsset)
        {
            if (fontAsset == null) return;
            if (!_fontsInitialized) TryInitFonts();
            if (KoreanSansTmp == null) return;
            if (fontAsset == KoreanSansTmp || fontAsset == KoreanSerifTmp) return;

            var preferred = (KoreanSerifTmp != null && IsCalligraphyFont(fontAsset.name))
                ? KoreanSerifTmp
                : KoreanSansTmp;

            if (fontAsset.fallbackFontAssetTable == null)
                fontAsset.fallbackFontAssetTable = new List<TMP_FontAsset>();

            if (!fontAsset.fallbackFontAssetTable.Contains(preferred))
                fontAsset.fallbackFontAssetTable.Insert(0, preferred);

            if (preferred != KoreanSansTmp && !fontAsset.fallbackFontAssetTable.Contains(KoreanSansTmp))
                fontAsset.fallbackFontAssetTable.Add(KoreanSansTmp);
        }

        internal static void InjectIntoAllLoadedTmpFonts()
        {
            if (KoreanSansTmp == null) return;
            try
            {
                var all = Resources.FindObjectsOfTypeAll<TMP_FontAsset>();
                foreach (var fa in all)
                    EnsureTmpFallback(fa);
            }
            catch { }
        }

        internal static bool ContainsCjk(string s)
        {
            if (string.IsNullOrEmpty(s)) return false;
            for (int i = 0; i < s.Length; i++)
            {
                char c = s[i];
                if (c >= '\u4E00' && c <= '\u9FFF') return true;
            }
            return false;
        }

        internal static string TranslateText(string input)
        {
            if (string.IsNullOrEmpty(input) || !ContainsCjk(input))
                return input;

            bool hadTrailingZwsp = input.EndsWith("\u200b", StringComparison.Ordinal);
            string work = input.IndexOf('\u200b') >= 0 ? input.Replace("\u200b", string.Empty) : input;
            string translated = TranslateCore(work);
            if (hadTrailingZwsp && !translated.EndsWith("\u200b", StringComparison.Ordinal))
                return translated + "\u200b";
            return translated;
        }

        private static string TranslateCore(string input)
        {
            if (string.IsNullOrEmpty(input) || !ContainsCjk(input))
                return input;

            // 1. Exact full match
            if (ExactMap.TryGetValue(input, out string exact))
                return exact;

            // 2. Trimmed exact match preserving outer whitespace
            string trimmed = input.Trim();
            if (trimmed.Length != input.Length && ExactMap.TryGetValue(trimmed, out string exactTrimmed))
            {
                int lead = input.IndexOf(trimmed, StringComparison.Ordinal);
                string prefix = lead > 0 ? input.Substring(0, lead) : string.Empty;
                string suffix = (lead + trimmed.Length < input.Length) ? input.Substring(lead + trimmed.Length) : string.Empty;
                return prefix + exactTrimmed + suffix;
            }

            string current = input;

            // 3. Compiled regex rules (combat logs, formatted tooltips, settlement lines)
            for (int i = 0; i < PatternRules.Count; i++)
            {
                var rule = PatternRules[i];
                if (rule.Compiled.IsMatch(current))
                    current = rule.Compiled.Replace(current, rule.Replacement);
                if (!ContainsCjk(current))
                    return current;
            }

            // 4. Inline replacement rules for compound labels/fragments
            for (int i = 0; i < InlineRules.Count; i++)
            {
                var ir = InlineRules[i];
                if (current.IndexOf(ir.Find, StringComparison.Ordinal) >= 0)
                    current = current.Replace(ir.Find, ir.Replace);
                if (!ContainsCjk(current))
                    return current;
            }

            // 5. Re-check exact after partial cleanup
            if (ExactMap.TryGetValue(current, out string postExact))
                return postExact;

            if (DumpUntranslated && ContainsCjk(current))
                RecordUntranslated(input, current);

            return current;
        }

        internal static void FixTightHudLabel(TMP_Text tmp, string text)
        {
            if (tmp == null || string.IsNullOrEmpty(text)) return;
            if (text == "치명타" || text == "치명피해")
            {
                tmp.enableWordWrapping = false;
                tmp.overflowMode = TextOverflowModes.Overflow;
            }
        }

        private static bool IsChoiceButtonLabel(Text text)
        {
            if (text == null) return false;
            if (!string.Equals(text.gameObject.name, "txt_ChoiceDec", StringComparison.Ordinal)) return false;
            Transform parent = text.transform.parent;
            return parent != null && string.Equals(parent.name, "btn_Choice", StringComparison.Ordinal);
        }

        private static float MeasureChoiceLabelWidth(Text text, string value, int size)
        {
            if (text == null || text.font == null || string.IsNullOrEmpty(value)) return 0f;
            TextGenerationSettings settings = text.GetGenerationSettings(Vector2.zero);
            settings.fontSize = size;
            settings.resizeTextForBestFit = false;
            settings.resizeTextMinSize = size;
            settings.resizeTextMaxSize = size;
            settings.horizontalOverflow = HorizontalWrapMode.Overflow;
            settings.verticalOverflow = VerticalWrapMode.Overflow;
            settings.generationExtents = Vector2.zero;
            float width = text.cachedTextGeneratorForLayout.GetPreferredWidth(value, settings);
            float ppu = text.pixelsPerUnit;
            if (ppu <= 0f || float.IsNaN(ppu) || float.IsInfinity(ppu)) ppu = 1f;
            return width / ppu;
        }

        private static void ScheduleChoiceLabelFit(Text text)
        {
            if (text == null || _instance == null || !_instance.isActiveAndEnabled) return;
            if (!PendingChoiceLabelFits.Add(text)) return;
            _instance.StartCoroutine(DeferredChoiceLabelFit(text));
        }

        private static System.Collections.IEnumerator DeferredChoiceLabelFit(Text text)
        {
            yield return new WaitForEndOfFrame();
            PendingChoiceLabelFits.Remove(text);
            if (text == null) yield break;
            FitChoiceButtonLabel(text, false);
        }

        // The event choice label is a legacy UGUI Text (GameEventChoice/btn_Choice/
        // txt_ChoiceDec). Its prefab enables Best Fit, but with Overflow Best Fit does
        // not shrink to the button width. Remember the prefab's own size, turn Best Fit
        // off, keep one line, and pick the largest font size whose measured width fits
        // the fixed text rectangle (down to ChoiceLabelMinFontSize).
        internal static void FitChoiceButtonLabel(Text text)
        {
            FitChoiceButtonLabel(text, true);
        }

        private static void FitChoiceButtonLabel(Text text, bool allowDeferredRetry)
        {
            if (!IsChoiceButtonLabel(text)) return;
            if (CanvasUpdateRegistry.IsRebuildingGraphics() || CanvasUpdateRegistry.IsRebuildingLayout())
            {
                if (allowDeferredRetry) ScheduleChoiceLabelFit(text);
                return;
            }

            if (!ChoiceLabelStates.TryGetValue(text, out ChoiceLabelState state))
            {
                int originalSize = text.resizeTextForBestFit ? text.resizeTextMaxSize : text.fontSize;
                if (originalSize <= 0)
                    originalSize = text.fontSize > 0 ? text.fontSize : ChoiceLabelMinFontSize;
                state = new ChoiceLabelState { OriginalFontSize = originalSize };
                ChoiceLabelStates.Add(text, state);
            }

            if (text.resizeTextForBestFit)
                text.resizeTextForBestFit = false;
            if (text.horizontalOverflow != HorizontalWrapMode.Overflow)
                text.horizontalOverflow = HorizontalWrapMode.Overflow;

            RectTransform rect = text.rectTransform;
            float availableWidth = rect != null ? rect.rect.width : 0f;
            if (availableWidth <= 0f || float.IsNaN(availableWidth) || float.IsInfinity(availableWidth))
            {
                if (allowDeferredRetry) ScheduleChoiceLabelFit(text);
                return;
            }

            string value = text.text ?? string.Empty;
            int fittedSize = ChoiceLabelFit.ComputeFontSize(
                state.OriginalFontSize, ChoiceLabelMinFontSize, availableWidth,
                candidate => MeasureChoiceLabelWidth(text, value, candidate));
            if (text.fontSize != fittedSize)
                text.fontSize = fittedSize;
        }

        private static void RecordUntranslated(string original, string after)
        {
            lock (LogLock)
            {
                if (!LoggedUntranslated.Add(original)) return;
                try
                {
                    string safeOrig = original.Replace("\r", "\\r").Replace("\n", "\\n");
                    string safeAfter = after.Replace("\r", "\\r").Replace("\n", "\\n");
                    File.AppendAllText(_untranslatedLogPath, $"{safeOrig}\t=>\t{safeAfter}{Environment.NewLine}", Encoding.UTF8);
                }
                catch { }
            }
        }

        // A Korean image only applies while the game image still has the size it
        // was painted for; a resized original would be squashed or cropped.
        private static bool TryFindOverrideTexture(string name, int width, int height, out Texture2D tex)
        {
            tex = null;
            if (string.IsNullOrEmpty(name)) return false;
            if (name.EndsWith("_KO", StringComparison.Ordinal)) return false;
            if (TryTakeSized(name, width, height, out tex)) return true;

            int paren = name.IndexOf(" (", StringComparison.Ordinal);
            if (paren > 0 && TryTakeSized(name.Substring(0, paren), width, height, out tex))
                return true;

            return false;
        }

        private static bool TryTakeSized(string key, int width, int height, out Texture2D tex)
        {
            if (TextureOverrides.TryGetValue(key, out tex) && tex != null &&
                tex.width == width && tex.height == height)
                return true;
            tex = null;
            return false;
        }

        internal static Texture2D TryGetReplacementTexture(Texture original)
        {
            if (original == null) return null;
            return TryFindOverrideTexture(original.name, original.width, original.height, out var tex) ? tex : null;
        }

        internal static Sprite TryGetReplacementSprite(Sprite original)
        {
            if (original == null) return null;
            var source = original.texture;
            if (source == null) return null;
            int width = source.width;
            int height = source.height;
            if (!TryFindOverrideTexture(original.name, width, height, out var tex))
            {
                if (original.rect.width < width - 2f ||
                    original.rect.height < height - 2f ||
                    !TryFindOverrideTexture(source.name, width, height, out tex))
                {
                    return null;
                }
            }

            string cacheKey = $"{tex.name}|{original.pixelsPerUnit:F1}|{original.border.x:F1},{original.border.y:F1},{original.border.z:F1},{original.border.w:F1}";
            if (SpriteCache.TryGetValue(cacheKey, out var cached) && cached != null)
                return cached;

            Vector2 pivotNorm = new Vector2(0.5f, 0.5f);
            if (original.rect.width > 0f && original.rect.height > 0f)
                pivotNorm = new Vector2(original.pivot.x / original.rect.width, original.pivot.y / original.rect.height);

            var sp = Sprite.Create(
                tex,
                new Rect(0f, 0f, tex.width, tex.height),
                pivotNorm,
                original.pixelsPerUnit > 0f ? original.pixelsPerUnit : 100f,
                0,
                SpriteMeshType.FullRect,
                original.border);
            sp.name = tex.name + "_KO";
            sp.hideFlags = HideFlags.HideAndDontSave;
            SpriteCache[cacheKey] = sp;
            return sp;
        }

        internal static void SwapImageSprite(Image img)
        {
            if (img == null || InSpriteSwap) return;
            try
            {
                InSpriteSwap = true;
                var sp = img.sprite;
                if (sp != null)
                {
                    var rep = TryGetReplacementSprite(sp);
                    if (rep != null) img.sprite = rep;
                }
                var ov = img.overrideSprite;
                if (ov != null && ov != img.sprite)
                {
                    var repOv = TryGetReplacementSprite(ov);
                    if (repOv != null) img.overrideSprite = repOv;
                }
            }
            finally
            {
                InSpriteSwap = false;
            }
        }

        internal static void SwapRawImageTexture(RawImage raw)
        {
            if (raw == null || InSpriteSwap || raw.texture == null) return;
            var rep = TryGetReplacementTexture(raw.texture);
            if (rep == null) return;
            try
            {
                InSpriteSwap = true;
                raw.texture = rep;
            }
            finally
            {
                InSpriteSwap = false;
            }
        }

        internal static void SwapAllLoadedImages()
        {
            if (TextureOverrides.Count == 0) return;
            try
            {
                foreach (var img in Resources.FindObjectsOfTypeAll<Image>())
                    SwapImageSprite(img);
                foreach (var raw in Resources.FindObjectsOfTypeAll<RawImage>())
                    SwapRawImageTexture(raw);
            }
            catch { }
        }
    }

    // 1. Intercept all 18 JSON config TextAssets cleanly in memory
    [HarmonyPatch(typeof(TextAsset), nameof(TextAsset.text), MethodType.Getter)]
    internal static class Patch_TextAsset_Text
    {
        private static void Postfix(TextAsset __instance, ref string __result)
        {
            if (__instance == null || string.IsNullOrEmpty(__result)) return;
            string name = __instance.name;
            if (string.IsNullOrEmpty(name)) return;
            if (!KoreanPatchPlugin.JsonOverrides.TryGetValue(name, out string koJson)) return;
            __result = JsonMerge.Apply(name, __result, koJson, KoreanPatchPlugin.ForceJsonMerge,
                msg => KoreanPatchPlugin.Log.LogWarning(msg));
        }
    }

    // 2. TMP_Text runtime set_text + prefab OnEnable + font fallback injection + TMP_InputField
    [HarmonyPatch(typeof(TMP_Text), nameof(TMP_Text.text), MethodType.Setter)]
    internal static class Patch_TMP_Text_SetText
    {
        private static void Prefix(TMP_Text __instance, ref string value)
        {
            if (KoreanPatchPlugin.InTranslate || string.IsNullOrEmpty(value)) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                if (__instance != null && __instance.font != null)
                    KoreanPatchPlugin.EnsureTmpFallback(__instance.font);
                value = KoreanPatchPlugin.TranslateText(value);
                KoreanPatchPlugin.FixTightHudLabel(__instance, value);
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }
    }

    [HarmonyPatch(typeof(TMP_Text), nameof(TMP_Text.font), MethodType.Setter)]
    internal static class Patch_TMP_Text_SetFont
    {
        private static void Prefix(TMP_FontAsset value)
        {
            if (value != null)
                KoreanPatchPlugin.EnsureTmpFallback(value);
        }
    }

    [HarmonyPatch(typeof(TextMeshProUGUI), "OnEnable")]
    internal static class Patch_TMPUGUI_OnEnable
    {
        private static void Postfix(TextMeshProUGUI __instance)
        {
            if (__instance == null || KoreanPatchPlugin.InTranslate) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                if (__instance.font != null)
                    KoreanPatchPlugin.EnsureTmpFallback(__instance.font);
                string cur = __instance.text;
                if (KoreanPatchPlugin.ContainsCjk(cur))
                {
                    string tr = KoreanPatchPlugin.TranslateText(cur);
                    if (tr != cur) __instance.text = tr;
                    KoreanPatchPlugin.FixTightHudLabel(__instance, tr);
                }
                else
                {
                    KoreanPatchPlugin.FixTightHudLabel(__instance, cur);
                }
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }
    }

    [HarmonyPatch(typeof(TMP_InputField), nameof(TMP_InputField.text), MethodType.Setter)]
    internal static class Patch_TMP_InputField_SetText
    {
        private static void Prefix(ref string value)
        {
            if (KoreanPatchPlugin.InTranslate || string.IsNullOrEmpty(value)) return;
            if (!KoreanPatchPlugin.ContainsCjk(value)) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                value = KoreanPatchPlugin.TranslateText(value);
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }
    }

    [HarmonyPatch(typeof(TMP_InputField), "OnEnable")]
    internal static class Patch_TMP_InputField_OnEnable
    {
        private static void Postfix(TMP_InputField __instance)
        {
            if (__instance == null || KoreanPatchPlugin.InTranslate) return;
            string cur = __instance.text;
            if (!KoreanPatchPlugin.ContainsCjk(cur)) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                string tr = KoreanPatchPlugin.TranslateText(cur);
                if (tr != cur) __instance.text = tr;
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }
    }

    [HarmonyPatch(typeof(TMP_Dropdown), "RefreshShownValue")]
    internal static class Patch_TMP_Dropdown_Refresh
    {
        private static void Prefix(TMP_Dropdown __instance)
        {
            if (__instance == null || __instance.options == null || KoreanPatchPlugin.InTranslate) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                for (int i = 0; i < __instance.options.Count; i++)
                {
                    var opt = __instance.options[i];
                    if (opt != null && KoreanPatchPlugin.ContainsCjk(opt.text))
                        opt.text = KoreanPatchPlugin.TranslateText(opt.text);
                }
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }
    }

    // 3. Legacy UnityEngine.UI.Text support + dynamic OS font swap
    [HarmonyPatch(typeof(Text), nameof(Text.text), MethodType.Setter)]
    internal static class Patch_UGUI_Text_SetText
    {
        private static void Prefix(Text __instance, ref string value)
        {
            if (KoreanPatchPlugin.InTranslate || string.IsNullOrEmpty(value)) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                if (__instance != null && KoreanPatchPlugin.KoreanLegacyFont != null && __instance.font != KoreanPatchPlugin.KoreanLegacyFont)
                    __instance.font = KoreanPatchPlugin.KoreanLegacyFont;
                value = KoreanPatchPlugin.TranslateText(value);
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }

        private static void Postfix(Text __instance)
        {
            if (__instance == null || KoreanPatchPlugin.InTranslate) return;
            KoreanPatchPlugin.FitChoiceButtonLabel(__instance);
        }
    }

    [HarmonyPatch(typeof(Text), "OnEnable")]
    internal static class Patch_UGUI_Text_OnEnable
    {
        private static void Postfix(Text __instance)
        {
            if (__instance == null || KoreanPatchPlugin.InTranslate) return;
            try
            {
                KoreanPatchPlugin.InTranslate = true;
                if (KoreanPatchPlugin.KoreanLegacyFont != null && __instance.font != KoreanPatchPlugin.KoreanLegacyFont)
                    __instance.font = KoreanPatchPlugin.KoreanLegacyFont;
                string cur = __instance.text;
                if (KoreanPatchPlugin.ContainsCjk(cur))
                {
                    string tr = KoreanPatchPlugin.TranslateText(cur);
                    if (tr != cur) __instance.text = tr;
                }
                KoreanPatchPlugin.FitChoiceButtonLabel(__instance);
            }
            finally
            {
                KoreanPatchPlugin.InTranslate = false;
            }
        }
    }

    // 4. Localized UI Sprite / Texture replacement
    [HarmonyPatch(typeof(Image), nameof(Image.sprite), MethodType.Setter)]
    internal static class Patch_Image_SetSprite
    {
        private static void Prefix(ref Sprite value)
        {
            if (KoreanPatchPlugin.InSpriteSwap || value == null) return;
            var rep = KoreanPatchPlugin.TryGetReplacementSprite(value);
            if (rep != null) value = rep;
        }
    }

    [HarmonyPatch(typeof(Image), nameof(Image.overrideSprite), MethodType.Setter)]
    internal static class Patch_Image_SetOverrideSprite
    {
        private static void Prefix(ref Sprite value)
        {
            if (KoreanPatchPlugin.InSpriteSwap || value == null) return;
            var rep = KoreanPatchPlugin.TryGetReplacementSprite(value);
            if (rep != null) value = rep;
        }
    }

    [HarmonyPatch(typeof(Image), "OnEnable")]
    internal static class Patch_Image_OnEnable
    {
        private static void Postfix(Image __instance)
        {
            KoreanPatchPlugin.SwapImageSprite(__instance);
        }
    }

    [HarmonyPatch(typeof(RawImage), nameof(RawImage.texture), MethodType.Setter)]
    internal static class Patch_RawImage_SetTexture
    {
        private static void Prefix(ref Texture value)
        {
            if (KoreanPatchPlugin.InSpriteSwap || value == null) return;
            var rep = KoreanPatchPlugin.TryGetReplacementTexture(value);
            if (rep != null) value = rep;
        }
    }

    [HarmonyPatch(typeof(SpriteRenderer), nameof(SpriteRenderer.sprite), MethodType.Setter)]
    internal static class Patch_SpriteRenderer_SetSprite
    {
        private static void Prefix(ref Sprite value)
        {
            if (KoreanPatchPlugin.InSpriteSwap || value == null) return;
            var rep = KoreanPatchPlugin.TryGetReplacementSprite(value);
            if (rep != null) value = rep;
        }
    }
}
