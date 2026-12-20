using System.Diagnostics;
using System.Text;

namespace MatriKavach.Api.Helpers;

// One log line per API call: method, path, status, milliseconds. Bodies (mothers' details) are added only when running in Development.
public static class RequestLogging
{
    const int MaxBody = 1500;

    public static void UseRequestLogging(this WebApplication app)
    {
        var log = app.Services.GetRequiredService<ILoggerFactory>().CreateLogger("Api");
        bool bodies = app.Environment.IsDevelopment();
        app.Use(async (ctx, next) =>
        {
            var path = ctx.Request.Path.Value ?? "";
            if (!path.StartsWith("/api", StringComparison.OrdinalIgnoreCase)) { await next(); return; }

            var watch = Stopwatch.StartNew();
            var reqBody = await ReadRequest(ctx.Request);
            // sign-in requests and replies carry passwords and tokens: never log them
            bool secret = !bodies || path.StartsWith("/api/auth", StringComparison.OrdinalIgnoreCase);
            if (secret) reqBody = "(hidden)";
            var original = ctx.Response.Body;
            using var buffer = new MemoryStream();
            ctx.Response.Body = buffer;
            try
            {
                await next();
            }
            catch (Exception e)
            {
                watch.Stop();
                log.LogError(e, "{Method} {Path}{Query} threw after {Ms} ms | request: {Req}", ctx.Request.Method, path, ctx.Request.QueryString, watch.ElapsedMilliseconds, reqBody);
                ctx.Response.Body = original;
                throw;
            }
            watch.Stop();
            buffer.Position = 0;
            var resBody = await new StreamReader(buffer, Encoding.UTF8, leaveOpen: true).ReadToEndAsync();
            buffer.Position = 0;
            await buffer.CopyToAsync(original);
            ctx.Response.Body = original;

            var level = ctx.Response.StatusCode >= 500 ? LogLevel.Error : ctx.Response.StatusCode >= 400 ? LogLevel.Warning : LogLevel.Information;
            log.Log(level, "{Method} {Path}{Query} -> {Status} in {Ms} ms | request: {Req} | response: {Res}",
                ctx.Request.Method, path, ctx.Request.QueryString, ctx.Response.StatusCode, watch.ElapsedMilliseconds, reqBody, secret ? "(hidden)" : Cut(resBody));
        });
    }

    static async Task<string> ReadRequest(HttpRequest req)
    {
        if (req.ContentLength is null or 0) return "-";
        req.EnableBuffering();
        var text = await new StreamReader(req.Body, Encoding.UTF8, leaveOpen: true).ReadToEndAsync();
        req.Body.Position = 0;
        return Cut(text);
    }

    static string Cut(string s)
    {
        if (string.IsNullOrWhiteSpace(s)) return "-";
        s = s.Replace("\r", " ").Replace("\n", " ");
        return s.Length <= MaxBody ? s : s[..MaxBody] + $"... ({s.Length} chars)";
    }
}
