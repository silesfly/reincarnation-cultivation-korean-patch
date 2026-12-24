// T7 driver: runs the real per-field merge code over a folder of JSON tables.
// The comparison against the expected output is done outside (Python oracle),
// so this program stays a thin caller of JsonMerge.Apply.
//
//   T7Driver.exe --index <merge\index.json> --korean <korean json dir> --input <game json dir> --out <dir>
using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using ReXiuxianKoreanPatch;

internal static class T7Driver
{
    private static int Main(string[] args)
    {
        try
        {
            return Run(args);
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine("driver failed: " + ex.GetType().FullName + ": " + ex.Message);
            return 1;
        }
    }

    private static int Run(string[] args)
    {
        Console.WriteLine("driver start");
        string index = null, koreanDir = null, inputDir = null, outDir = null, failDir = null;
        for (int i = 0; i + 1 < args.Length; i += 2)
        {
            switch (args[i])
            {
                case "--index": index = args[i + 1]; break;
                case "--korean": koreanDir = args[i + 1]; break;
                case "--input": inputDir = args[i + 1]; break;
                case "--out": outDir = args[i + 1]; break;
                case "--fail-out": failDir = args[i + 1]; break;
                default: Console.Error.WriteLine("unknown argument " + args[i]); return 2;
            }
        }
        if (index == null || koreanDir == null || inputDir == null || outDir == null)
        {
            Console.Error.WriteLine("usage: --index --korean --input --out");
            return 2;
        }

        JsonMerge.Load(index);
        if (JsonMerge.LoadError != null)
        {
            Console.Error.WriteLine("merge index load failed: " + JsonMerge.LoadError);
            return 1;
        }
        Directory.CreateDirectory(outDir);
        if (failDir != null) Directory.CreateDirectory(failDir);

        var names = new List<string>();
        foreach (var file in Directory.GetFiles(koreanDir, "*.json"))
            names.Add(Path.GetFileNameWithoutExtension(file));
        names.Sort(StringComparer.Ordinal);

        int outputWritten = 0;
        foreach (var name in names)
        {
            string koreanPath = Path.Combine(koreanDir, name + ".json");
            string inputPath = Path.Combine(inputDir, name + ".json");
            if (!File.Exists(inputPath))
            {
                Console.Error.WriteLine("missing input " + inputPath);
                return 1;
            }
            string koreanText = File.ReadAllText(koreanPath, Encoding.UTF8);
            string gameText = File.ReadAllText(inputPath, Encoding.UTF8);

            string fast = JsonMerge.Apply(name, gameText, koreanText, false, msg => Console.Error.WriteLine(msg));
            string merged = JsonMerge.Apply(name, gameText, koreanText, true, msg => Console.Error.WriteLine(msg));

            File.WriteAllText(Path.Combine(outDir, name + ".fast.json"), fast, new UTF8Encoding(false));
            File.WriteAllText(Path.Combine(outDir, name + ".merge.json"), merged, new UTF8Encoding(false));
            outputWritten++;

            if (failDir != null)
            {
                // A broken table must come back untouched; truncation makes the
                // JSON unparsable, which is what a merge failure looks like.
                string broken = gameText.Substring(0, gameText.Length * 3 / 5);
                string kept = JsonMerge.Apply(name, broken, koreanText, true, msg => Console.Error.WriteLine(msg));
                File.WriteAllText(Path.Combine(failDir, name + ".fail.in.json"), broken, new UTF8Encoding(false));
                File.WriteAllText(Path.Combine(failDir, name + ".fail.json"), kept, new UTF8Encoding(false));
            }
        }

        Console.WriteLine("tables=" + outputWritten + " merge_index_entries=" + JsonMerge.Count);
        return outputWritten == names.Count ? 0 : 1;
    }
}
