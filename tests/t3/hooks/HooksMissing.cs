using HarmonyLib;

// A hook class pointing at a type the game no longer has (T3).
[HarmonyPatch(typeof(MissingTargets.MissingType), nameof(MissingTargets.MissingType.Gone))]
internal static class HookGone { private static void Postfix() { } }
