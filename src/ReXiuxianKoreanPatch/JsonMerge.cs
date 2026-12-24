using System;
using System.Collections.Generic;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using Newtonsoft.Json;
using Newtonsoft.Json.Linq;

namespace ReXiuxianKoreanPatch
{
    internal sealed class JsonMergeTable
    {
        [JsonProperty("sha256")] public string Sha256 { get; set; }
        [JsonProperty("length")] public int Length { get; set; }
        [JsonProperty("props")] public string[] Props { get; set; }
        [JsonProperty("texts")] public Dictionary<string, string> Texts { get; set; }
    }

    internal sealed class JsonMergeIndex
    {
        [JsonProperty("format")] public string Format { get; set; }
        [JsonProperty("files")] public Dictionary<string, JsonMergeTable> Files { get; set; }
    }

    /// <summary>
    /// Per-field JSON merge for the 18 game data tables.
    /// The game's own JSON is always the base; a string is only replaced when
    /// both the table entry lists its property name as translated and its text
    /// is the text the Korean translation was made from. Identifiers, fields,
    /// items and keys the game added later stay untouched.
    /// </summary>
    internal static class JsonMerge
    {
        internal const string IndexFormat = "rexiuxian-json-merge/2";

        private static readonly Dictionary<string, JsonMergeTable> Tables =
            new Dictionary<string, JsonMergeTable>(StringComparer.OrdinalIgnoreCase);
        private static readonly Dictionary<string, HashSet<string>> TableProps =
            new Dictionary<string, HashSet<string>>(StringComparer.OrdinalIgnoreCase);
        private static readonly HashSet<string> WarnedNames = new HashSet<string>(StringComparer.Ordinal);

        internal static string LoadError { get; private set; }
        internal static int Count => Tables.Count;

        internal static void Load(string path)
        {
            Tables.Clear();
            TableProps.Clear();
            WarnedNames.Clear();
            LoadError = null;
            try
            {
                if (!File.Exists(path))
                    throw new FileNotFoundException("merge index not found: " + path);
                string text = File.ReadAllText(path, Encoding.UTF8);
                var index = JsonConvert.DeserializeObject<JsonMergeIndex>(text);
                if (index == null || index.Files == null)
                    throw new InvalidDataException("merge index is empty");
                if (!string.Equals(index.Format, IndexFormat, StringComparison.Ordinal))
                    throw new InvalidDataException("merge index format is " + index.Format);
                foreach (var kv in index.Files)
                {
                    var table = kv.Value;
                    if (string.IsNullOrEmpty(kv.Key) || table == null || string.IsNullOrEmpty(table.Sha256) ||
                        table.Texts == null || table.Texts.Count == 0 || table.Props == null ||
                        table.Props.Length == 0)
                        continue;
                    // Property names are compared with StringComparer.Ordinal like the
                    // generator (tools/build_merge_index.py) and the oracle
                    // (tests/t7/verify_merge.py): a field that only differs in case is
                    // a different field and keeps the game text.
                    var props = new HashSet<string>(StringComparer.Ordinal);
                    foreach (var prop in table.Props)
                    {
                        if (!string.IsNullOrEmpty(prop))
                            props.Add(prop);
                    }
                    if (props.Count == 0)
                        continue;
                    table.Props = new string[0];
                    TableProps[kv.Key] = props;
                    Tables[kv.Key] = table;
                }
                if (Tables.Count == 0)
                    throw new InvalidDataException("merge index has no usable table");
            }
            catch (Exception ex)
            {
                Tables.Clear();
                TableProps.Clear();
                LoadError = ex.Message;
            }
        }

        /// <summary>
        /// Returns the text the game should see for the named table.
        /// Unchanged game JSON uses the Korean file as is; anything else is merged
        /// field by field. Any failure returns the game's own text.
        /// </summary>
        internal static string Apply(string name, string gameText, string koreanText, bool forceMerge,
            Action<string> warn)
        {
            if (string.IsNullOrEmpty(gameText) || string.IsNullOrEmpty(koreanText) || string.IsNullOrEmpty(name))
                return gameText;

            JsonMergeTable table;
            if (!Tables.TryGetValue(name, out table))
                return gameText;

            if (!forceMerge && MatchesSource(table, gameText))
                return koreanText;

            try
            {
                var reader = new JsonTextReader(new StringReader(gameText))
                {
                    DateParseHandling = DateParseHandling.None,
                    FloatParseHandling = FloatParseHandling.Decimal,
                    MaxDepth = 64,
                };
                var root = JToken.ReadFrom(reader);
                if (root == null)
                    return gameText;
                HashSet<string> props;
                if (!TableProps.TryGetValue(name, out props))
                    return gameText;
                string merged = Merge(root, table, props);
                if (merged == null)
                    return gameText;
                return merged;
            }
            catch (Exception ex)
            {
                if (warn != null)
                {
                    lock (WarnedNames)
                    {
                        if (WarnedNames.Add(name))
                            warn($"JSON merge failed for {name}, game text kept: {ex.Message}");
                    }
                }
                return gameText;
            }
        }

        private static string Merge(JToken root, JsonMergeTable table, HashSet<string> props)
        {
            int replaced = 0;
            if (root.Type == JTokenType.Object)
                replaced = WalkObject((JObject)root, table, props);
            else if (root.Type == JTokenType.Array)
                replaced = WalkArray((JArray)root, table, props, null);
            else if (root.Type == JTokenType.String)
                replaced = ReplaceString((JValue)root, table);
            if (replaced == 0)
                return null;
            return root.ToString(Formatting.None);
        }

        private static int WalkObject(JObject obj, JsonMergeTable table, HashSet<string> props)
        {
            int count = 0;
            foreach (var prop in obj.Properties())
            {
                var value = prop.Value;
                if (value == null)
                    continue;
                // A property the translation touched owns everything below it:
                // the field itself, or every string of the array it holds.
                // `props` is an Ordinal set, so a field name that differs only in
                // case (Name vs name) does not count as the translated field.
                var owner = props.Contains(prop.Name) ? prop.Name : null;
                switch (value.Type)
                {
                    case JTokenType.Object:
                        count += WalkObject((JObject)value, table, props);
                        break;
                    case JTokenType.Array:
                        count += WalkArray((JArray)value, table, props, owner);
                        break;
                    case JTokenType.String:
                        if (owner != null)
                            count += ReplaceString((JValue)value, table);
                        break;
                }
            }
            return count;
        }

        private static int WalkArray(JArray arr, JsonMergeTable table, HashSet<string> props, string owner)
        {
            int count = 0;
            for (int i = 0; i < arr.Count; i++)
            {
                var value = arr[i];
                if (value == null)
                    continue;
                switch (value.Type)
                {
                    case JTokenType.Object:
                        count += WalkObject((JObject)value, table, props);
                        break;
                    case JTokenType.Array:
                        count += WalkArray((JArray)value, table, props, owner);
                        break;
                    case JTokenType.String:
                        if (owner != null)
                            count += ReplaceString((JValue)value, table);
                        break;
                }
            }
            return count;
        }

        private static int ReplaceString(JValue value, JsonMergeTable table)
        {
            var source = value.Value as string;
            if (string.IsNullOrEmpty(source))
                return 0;
            string korean;
            if (!table.Texts.TryGetValue(HashHex(source, 8), out korean) || korean == null)
                return 0;
            if (string.Equals(korean, source, StringComparison.Ordinal))
                return 0;
            value.Value = korean;
            return 1;
        }

        private static bool MatchesSource(JsonMergeTable table, string gameText)
        {
            if (table.Length > 0 && gameText.Length != table.Length)
                return false;
            return string.Equals(HashHex(gameText, 32), table.Sha256, StringComparison.OrdinalIgnoreCase);
        }

        private static string HashHex(string text, int bytes)
        {
            using (var sha = SHA256.Create())
            {
                byte[] digest = sha.ComputeHash(Encoding.UTF8.GetBytes(text));
                var sb = new StringBuilder(bytes * 2);
                for (int i = 0; i < bytes; i++)
                    sb.Append(digest[i].ToString("x2"));
                return sb.ToString();
            }
        }
    }
}
