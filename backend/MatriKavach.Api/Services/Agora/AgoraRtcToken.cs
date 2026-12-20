using System.IO.Compression;
using System.Security.Cryptography;
using System.Text;

namespace MatriKavach.Api.Services.Agora;

// C# port of Agora's AccessToken2 ("007") RTC token builder (RtcTokenBuilder2.buildTokenWithUid, publisher role)
public static class AgoraRtcToken
{
    private const ushort ServiceRtc = 1;
    private static readonly ushort[] PublisherPrivileges = [1, 2, 3, 4]; // join, publish audio, publish video, publish data

    public static string Build(string appId, string appCertificate, string channelName, uint uid, uint expireSeconds)
    {
        uint issueTs = (uint)DateTimeOffset.UtcNow.ToUnixTimeSeconds();
        uint salt = (uint)Random.Shared.Next(1, 99999999);

        using var service = new MemoryStream();
        using (var w = new BinaryWriter(service, Encoding.UTF8, true))
        {
            w.Write(ServiceRtc);
            w.Write((ushort)PublisherPrivileges.Length);
            foreach (var p in PublisherPrivileges) { w.Write(p); w.Write(expireSeconds); }
            WriteBytes(w, Encoding.UTF8.GetBytes(channelName));
            WriteBytes(w, uid == 0 ? [] : Encoding.UTF8.GetBytes(uid.ToString()));
        }

        using var info = new MemoryStream();
        using (var w = new BinaryWriter(info, Encoding.UTF8, true))
        {
            WriteBytes(w, Encoding.UTF8.GetBytes(appId));
            w.Write(issueTs);
            w.Write(expireSeconds);
            w.Write(salt);
            w.Write((ushort)1); // service count
            w.Write(service.ToArray());
        }
        byte[] signingInfo = info.ToArray();

        byte[] signing = HMACSHA256.HashData(BitConverter.GetBytes(issueTs), Encoding.UTF8.GetBytes(appCertificate));
        signing = HMACSHA256.HashData(BitConverter.GetBytes(salt), signing);
        byte[] signature = HMACSHA256.HashData(signing, signingInfo);

        using var content = new MemoryStream();
        using (var w = new BinaryWriter(content, Encoding.UTF8, true))
        {
            WriteBytes(w, signature);
            w.Write(signingInfo);
        }

        using var compressed = new MemoryStream();
        using (var z = new ZLibStream(compressed, CompressionLevel.Optimal, true)) z.Write(content.ToArray());
        return "007" + Convert.ToBase64String(compressed.ToArray());
    }

    private static void WriteBytes(BinaryWriter w, byte[] bytes)
    {
        w.Write((ushort)bytes.Length);
        w.Write(bytes);
    }
}
