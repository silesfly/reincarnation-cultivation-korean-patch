using System;
using System.Collections.Generic;
using System.Reflection;
using HarmonyLib;

namespace ReXiuxianKoreanPatch
{
    /// <summary>
    /// Registers Harmony patch classes one by one. The Harmony attribute lookup
    /// itself is inside the per-class try: materializing a [HarmonyPatch(typeof(X))]
    /// attribute throws when that type no longer exists in the game, and that must
    /// only drop the hooks of that one class, never the rest.
    /// </summary>
    internal static class PatchRegistration
    {
        internal static void RegisterAll(IEnumerable<Type> types, Action<Type> register, Action<Type, Exception> skip)
        {
            if (types == null || register == null)
                return;
            foreach (var type in types)
            {
                if (type == null)
                    continue;
                try
                {
                    if (type.GetCustomAttributes(typeof(HarmonyPatch), false).Length == 0)
                        continue;
                    register(type);
                }
                catch (Exception ex)
                {
                    if (skip != null)
                        skip(type, ex);
                }
            }
        }
    }
}
