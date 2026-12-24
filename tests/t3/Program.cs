// T3 unit test: a hook class whose target type no longer exists must only drop
// that class, not every hook after it.
//
// Build: see tests/run-tests.ps1 (compiles this together with src/*.cs so the
// internal PluginRegistration helper is reachable).
using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using HarmonyLib;
using ReXiuxianKoreanPatch;

internal static class T3Program
{
    private static int _failures;

    private static void Check(bool condition, string what)
    {
        Console.WriteLine((condition ? "PASS " : "FAIL ") + what);
        if (!condition) _failures++;
    }

    private static int Main()
    {
        string dir = AppDomain.CurrentDomain.BaseDirectory;

        var hooksOk = Assembly.LoadFrom(Path.Combine(dir, "HooksOk.dll"));
        // HooksMissing's [HarmonyPatch(typeof(MissingType))] target assembly is
        // deliberately not shipped: materializing that attribute is exactly what
        // a game update does when it removes a patched type.
        Assembly hooksMissing;
        try
        {
            hooksMissing = Assembly.LoadFrom(Path.Combine(dir, "HooksMissing.dll"));
        }
        catch (Exception ex)
        {
            Console.WriteLine("FAIL cannot load HooksMissing.dll: " + ex.Message);
            return 1;
        }

        var types = new List<Type>();
        Type[] missingTypes;
        try
        {
            missingTypes = hooksMissing.GetTypes();
        }
        catch (Exception ex)
        {
            Console.WriteLine("note: GetTypes() failed on HooksMissing: " + ex.Message);
            missingTypes = new Type[0];
        }
        // The broken class first, so a failure there really kills everything after it.
        types.AddRange(missingTypes);
        types.AddRange(hooksOk.GetTypes());

        Console.WriteLine("[1] old loop (Plugin.cs 1c8fd64 :92-101): attribute lookup outside try");
        int legacyRegistered = 0;
        Exception legacyError = null;
        try
        {
            LegacyRegister(types, t => legacyRegistered++);
        }
        catch (Exception ex)
        {
            legacyError = ex;
        }
        Check(legacyError != null, "old loop throws on the hook whose target type is gone");
        Check(legacyRegistered == 0, "old loop registers nothing after the broken hook (got " + legacyRegistered + ")");

        Console.WriteLine("[2] PatchRegistration.RegisterAll: attribute lookup inside the per-class try");
        var registered = new List<string>();
        var skipped = new List<string>();
        PatchRegistration.RegisterAll(
            types,
            t => registered.Add(t.Name),
            (t, ex) => skipped.Add(t.Name + ": " + ex.Message));
        Check(skipped.Count == 1, "exactly one hook class skipped (got " + skipped.Count + ")");
        // Only the two hand-written hook classes carry [HarmonyPatch]; the
        // compiler adds EmbeddedAttribute/RefSafetyRulesAttribute to every assembly.
        var expected = new List<string> { "HookOne", "HookTwo" };
        Check(registered.Count == expected.Count,
            "all hooks of the intact assembly registered (" + registered.Count + "/" + expected.Count + ")");
        foreach (var name in expected)
            Check(registered.Contains(name), "registered " + name);

        Console.WriteLine(_failures == 0 ? "RESULT PASS" : "RESULT FAIL (" + _failures + ")");
        return _failures == 0 ? 0 : 1;
    }

    // Verbatim shape of the removed Awake loop (git 1c8fd64, Plugin.cs:92-101);
    // only the logging line is dropped. The point is where the attribute lookup sits.
    private static void LegacyRegister(IEnumerable<Type> types, Action<Type> register)
    {
        foreach (var t in types)
        {
            if (t.GetCustomAttributes(typeof(HarmonyPatch), false).Length == 0) continue;
            try
            {
                register(t);
            }
            catch (Exception)
            {
            }
        }
    }
}
