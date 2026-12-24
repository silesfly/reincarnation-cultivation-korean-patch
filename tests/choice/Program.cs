// Pure unit tests for ChoiceLabelFit: the caller supplies glyph widths, so no
// Unity runtime is needed.
using System;
using ReXiuxianKoreanPatch;

internal static class ChoiceFitTest
{
    private static int _failures;

    private static void Check(bool condition, string what)
    {
        Console.WriteLine((condition ? "PASS " : "FAIL ") + what);
        if (!condition) _failures++;
    }

    private static int Main()
    {
        Console.WriteLine("[1] long label shrinks");
        int shrunk = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, size => size * 10f);
        Check(shrunk == 20, "linear long label picks 20 (got " + shrunk + ")");

        // The proportional estimate lands on 20, but the real width measured at 20
        // is 201, so the re-measure loop must step down to 19.
        Func<int, float> hinted = size => size == 36 ? 360f : (size == 20 ? 201f : size * 10f);
        int stepped = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, hinted);
        Check(stepped == 19, "re-measured overflow steps down from 20 to 19 (got " + stepped + ")");

        // Proportional scaling rounds down here (candidate 20), while sizes up to 28
        // still fit, so the result is the largest fitting size.
        Func<int, float> roomy = size => size == 36 ? 360f : size * 7f;
        int raised = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, roomy);
        Check(raised == 28, "largest fitting size is chosen after proportional floor (got " + raised + ")");

        Console.WriteLine("[2] short label returns to the remembered original");
        int shortFitted = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, size => size * 5f);
        Check(shortFitted == 36, "short label keeps original size 36 (got " + shortFitted + ")");
        int longAgain = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, size => size * 10f);
        int shortAgain = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, size => size * 2f);
        Check(longAgain == 20 && shortAgain == 36,
            "same remembered original shrinks then returns (got " + longAgain + " then " + shortAgain + ")");

        Console.WriteLine("[3] minimum size 13");
        int minSize = int.MaxValue;
        int minimum = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, size =>
        {
            if (size < minSize) minSize = size;
            return size * 100f;
        });
        Check(minimum == 13, "very long label stops at minimum 13 (got " + minimum + ")");
        Check(minSize == 13, "measurement never requests a size below 13 (got " + minSize + ")");
        int belowMinOriginal = ChoiceLabelFit.ComputeFontSize(10, 13, 5f, size => size * 10f);
        Check(belowMinOriginal == 10, "original below minimum stays at original (got " + belowMinOriginal + ")");

        Console.WriteLine("[4] zero and invalid width");
        bool measured = false;
        int zeroWidth = ChoiceLabelFit.ComputeFontSize(36, 13, 0f, size =>
        {
            measured = true;
            return size * 10f;
        });
        Check(zeroWidth == 36, "zero width keeps original size (got " + zeroWidth + ")");
        Check(!measured, "zero width does not measure any size");
        int negativeWidth = ChoiceLabelFit.ComputeFontSize(36, 13, -1f, size => size * 10f);
        Check(negativeWidth == 36, "negative width keeps original size (got " + negativeWidth + ")");
        int zeroText = ChoiceLabelFit.ComputeFontSize(36, 13, 200f, size => 0f);
        Check(zeroText == 36, "zero measured text keeps original size (got " + zeroText + ")");

        Console.WriteLine(_failures == 0 ? "RESULT PASS" : "RESULT FAIL (" + _failures + ")");
        return _failures == 0 ? 0 : 1;
    }
}
