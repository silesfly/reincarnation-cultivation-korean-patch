using System;

namespace ReXiuxianKoreanPatch
{
    // Picks the largest font size that fits the available width. The width
    // measurement is passed in so the decision itself has no Unity dependency
    // and can be tested directly.
    internal static class ChoiceLabelFit
    {
        internal static int ComputeFontSize(int originalSize, int minSize, float availableWidth, Func<int, float> measureWidth)
        {
            if (originalSize < 1) originalSize = 1;
            if (minSize < 1) minSize = 1;
            if (minSize > originalSize) minSize = originalSize;

            if (measureWidth == null ||
                availableWidth <= 0f || float.IsNaN(availableWidth) || float.IsInfinity(availableWidth))
                return originalSize;

            float originalWidth = measureWidth(originalSize);
            if (originalWidth <= 0f || float.IsNaN(originalWidth) || float.IsInfinity(originalWidth))
                return originalSize;
            if (originalWidth <= availableWidth)
                return originalSize;

            int size = (int)Math.Floor(originalSize * (double)availableWidth / originalWidth);
            if (size > originalSize) size = originalSize;
            if (size < minSize) size = minSize;

            float width = measureWidth(size);
            while (size > minSize &&
                   (width > availableWidth || float.IsNaN(width) || float.IsInfinity(width)))
            {
                size--;
                width = measureWidth(size);
            }

            // Proportional scaling can round down more than the real glyph widths
            // need, so raise the size again while the next one still fits.
            while (size < originalSize && width <= availableWidth)
            {
                float nextWidth = measureWidth(size + 1);
                if (nextWidth > availableWidth || float.IsNaN(nextWidth) || float.IsInfinity(nextWidth))
                    break;
                size++;
                width = nextWidth;
            }

            return size;
        }
    }
}
