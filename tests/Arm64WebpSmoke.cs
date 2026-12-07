using System;
using System.Drawing;
using System.Runtime.InteropServices;
using Imazen.WebP;

internal static class Arm64WebpSmoke {
    [DllImport("libwebp", CallingConvention=CallingConvention.Cdecl)]
    private static extern UIntPtr WebPEncodeRGBA(byte[] rgba, int width, int height, int stride, float quality, out IntPtr output);
    [DllImport("libwebp", CallingConvention=CallingConvention.Cdecl)]
    private static extern void WebPFree(IntPtr pointer);

    private static int Main() {
        if (RuntimeInformation.ProcessArchitecture != Architecture.Arm64)
            throw new InvalidOperationException("Smoke test did not run in a native ARM64 process: " + RuntimeInformation.ProcessArchitecture);
        byte[] pixels = { 255,0,0,255, 0,255,0,255, 0,0,255,255, 255,255,0,255 };
        IntPtr encodedPointer;
        UIntPtr encodedSize = WebPEncodeRGBA(pixels, 2, 2, 8, 75f, out encodedPointer);
        if (encodedSize == UIntPtr.Zero || encodedPointer == IntPtr.Zero) throw new InvalidOperationException("ARM64 libwebp encode failed.");
        byte[] encoded = new byte[checked((int)encodedSize.ToUInt64())];
        Marshal.Copy(encodedPointer, encoded, 0, encoded.Length);
        WebPFree(encodedPointer);
        using (Bitmap decoded = new SimpleDecoder().DecodeFromBytes(encoded, encoded.Length)) {
            if (decoded.Width != 2 || decoded.Height != 2) throw new InvalidOperationException("Imazen.WebP returned unexpected dimensions.");
        }
        Console.WriteLine("Native ARM64 WebP encode and Imazen.WebP decode passed.");
        return 0;
    }
}
