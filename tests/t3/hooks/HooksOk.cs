using HarmonyLib;

// Two hooks of a normal, still valid assembly (T3).
[HarmonyPatch(typeof(GameTarget), nameof(GameTarget.A))]
internal static class HookOne { private static void Postfix() { } }

[HarmonyPatch(typeof(GameTarget), nameof(GameTarget.B))]
internal static class HookTwo { private static void Postfix() { } }
