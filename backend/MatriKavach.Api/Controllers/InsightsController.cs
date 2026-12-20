using MatriKavach.Api.Services;
using Microsoft.AspNetCore.Mvc;

namespace MatriKavach.Api.Controllers;

// Read-only reports for the district officer. Only a signed-in district account gets an answer; no patient details are ever returned.
[ApiController]
[Route("api/insights")]
public class InsightsController(AuthService auth, InsightsService insights) : ControllerBase
{
    const int MaxDays = 92;

    // from and to are district-local dates, to not included (November = 2026-11-01 to 2026-12-01). source is live or sample.
    [HttpGet("impact")]
    public async Task<IActionResult> Impact(string? from, string? to, string? source)
    {
        var (denied, range, src) = await Check(from, to, source);
        return denied ?? Ok(await insights.Impact(src, range.From, range.To));
    }

    [HttpGet("gaps")]
    public async Task<IActionResult> Gaps(string? from, string? to, string? source)
    {
        var (denied, range, src) = await Check(from, to, source);
        return denied ?? Ok(await insights.Gaps(src, range.From, range.To));
    }

    [HttpGet("gaps.csv")]
    public async Task<IActionResult> GapsCsv(string? from, string? to, string? source)
    {
        var (denied, range, src) = await Check(from, to, source);
        if (denied != null) return denied;
        var g = await insights.Gaps(src, range.From, range.To);
        return File(System.Text.Encoding.UTF8.GetBytes(Insights.Csv(g)), "text/csv; charset=utf-8", $"resource-gaps-{src}-{(g.From + Insights.Ist):yyyy-MM}.csv");
    }

    async Task<(IActionResult? Denied, (DateTime From, DateTime To) Range, string Source)> Check(string? from, string? to, string? source)
    {
        string header = Request.Headers.Authorization.ToString();
        string? token = header.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase) ? header[7..].Trim() : null;
        var me = await auth.Me(token);
        if (me == null) return (Unauthorized(new { error = "Signed out" }), default, "");
        if (me.Role != AuthService.District) return (StatusCode(403, new { error = "Only the district officer can see reports" }), default, "");
        string src = source == InsightsService.Sample ? InsightsService.Sample : InsightsService.Live;
        if (src == InsightsService.Sample) return (null, (SampleMonth.From, SampleMonth.To), src);
        // default: this month so far
        var today = DateOnly.FromDateTime(DateTime.UtcNow + Insights.Ist);
        var monthStart = new DateOnly(today.Year, today.Month, 1);
        if (!TryDay(from, monthStart, out var f) || !TryDay(to, monthStart.AddMonths(1), out var t))
            return (BadRequest(new { code = "BAD_DATE", error = "Dates must look like 2026-11-01" }), default, "");
        if (t <= f || t.DayNumber - f.DayNumber > MaxDays)
            return (BadRequest(new { code = "BAD_RANGE", error = $"to must be after from, and at most {MaxDays} days later" }), default, "");
        return (null, (Insights.LocalMidnight(f), Insights.LocalMidnight(t)), src);
    }

    static bool TryDay(string? s, DateOnly fallback, out DateOnly day)
    {
        if (string.IsNullOrWhiteSpace(s)) { day = fallback; return true; }
        return DateOnly.TryParseExact(s, "yyyy-MM-dd", out day);
    }
}
