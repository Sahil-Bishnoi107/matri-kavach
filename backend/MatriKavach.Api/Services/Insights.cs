namespace MatriKavach.Api.Services;

// Plain inputs for the district report, so the same numbers come out of live data and the sample month
public record InsightCase(int Id, string Status, DateTime? SentAt, DateTime? ConfirmedAt, bool Rerouted, string? ReadyOnArrival, List<InsightEvent> Events);
public record InsightEvent(string Type, string? FacilityId, int? Reply, DateTime Time);
public record InsightCheckin(string FacilityId, DateTime Time, Dictionary<string, bool?> Items);
public record InsightFull(string FacilityId, bool IsFull, DateTime At);
public record InsightFacility(string Id, string Name);

public record TimingDto(int N, double? Median, double? Mean, double? P90);
public record ImpactDto(
    string Source, DateTime From, DateTime To, DateTime AsOf, DateTime? TrackingStarts,
    int Sent, int Confirmed, double? ConfirmedRate, TimingDto ConfirmSec, int InvalidPairs, int Unconfirmed,
    int Rerouted, int ConfirmedAfterReroute,
    int Asks, int Answered, int Declined, double? DeclineRate, int Unanswered,
    int Closed, int Discharged, int Transferred, int NotArrived, int CancelledAfterSend, int StillOpen,
    int ReadyYes, int ReadyNo, int ReadyUnknown, double? MismatchRate,
    int ExpectedShifts, int UpdatedShifts, double? ShiftCompliance);

public record GapItemDto(string Item, string Label, int Expected, int Known, int Unavailable, int Unknown, int Missing, double? Rate, string Flag);
public record GapFacilityDto(string FacilityId, string Name, int Expected, int Updated, double? Compliance, int FullCount, int FullMinutes, string Flag, List<GapItemDto> Items);
public record GapsDto(string Source, DateTime From, DateTime To, DateTime AsOf, DateTime? TrackingStarts, string RuleVersion, List<GapFacilityDto> Facilities);

public static class Insights
{
    public const string RuleVersion = "gaps-1";
    public static readonly TimeSpan Ist = TimeSpan.FromHours(5.5);
    // roster: three 8-hour shifts a day, 06:00, 14:00 and 22:00 district time
    static readonly int[] ShiftStartHours = [6, 14, 22];
    static readonly TimeSpan ShiftLength = TimeSpan.FromHours(8);

    // district-local midnight of a date, as UTC
    public static DateTime LocalMidnight(DateOnly day) => DateTime.SpecifyKind(day.ToDateTime(TimeOnly.MinValue) - Ist, DateTimeKind.Utc);

    // shifts fully inside [from, to), already over at asOf, and not before tracking started
    public static List<(DateTime Start, DateTime End)> Shifts(DateTime from, DateTime to, DateTime asOf, DateTime? trackingStarts)
    {
        var res = new List<(DateTime, DateTime)>();
        if (trackingStarts == null) return res;
        var day = DateOnly.FromDateTime(from + Ist).AddDays(-1);
        var last = DateOnly.FromDateTime(to + Ist);
        for (; day <= last; day = day.AddDays(1))
        {
            foreach (var h in ShiftStartHours)
            {
                var start = LocalMidnight(day).AddHours(h);
                var end = start + ShiftLength;
                if (start >= from && end <= to && end <= asOf && start >= trackingStarts) res.Add((start, end));
            }
        }
        return res;
    }

    // continuous interpolation between ranks, like a spreadsheet's PERCENTILE.INC
    public static double? Percentile(List<double> sorted, double p)
    {
        if (sorted.Count == 0) return null;
        double pos = (sorted.Count - 1) * p;
        int lo = (int)Math.Floor(pos);
        int hi = Math.Min(lo + 1, sorted.Count - 1);
        return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
    }

    static double? Rate(int part, int whole) => whole == 0 ? null : (double)part / whole;

    public static ImpactDto Impact(string source, List<InsightCase> cases, DateTime from, DateTime to, DateTime asOf, DateTime? trackingStarts, int expectedShifts, int updatedShifts)
    {
        var sent = cases.Where(c => c.SentAt != null && c.SentAt >= from && c.SentAt < to).GroupBy(c => c.Id).Select(g => g.First()).ToList();
        var valid = sent.Where(c => c.ConfirmedAt != null && c.ConfirmedAt >= c.SentAt).ToList();
        int invalid = sent.Count(c => c.ConfirmedAt != null && c.ConfirmedAt < c.SentAt);
        var secs = valid.Select(c => (c.ConfirmedAt!.Value - c.SentAt!.Value).TotalSeconds).OrderBy(s => s).ToList();
        var timing = new TimingDto(secs.Count, Percentile(secs, 0.5), secs.Count == 0 ? null : secs.Average(), Percentile(secs, 0.9));

        // one ask per case and hospital; its first reply is the one that counts, later time changes are not new replies
        int asks = 0, answered = 0, declined = 0;
        foreach (var c in sent)
        {
            var asked = c.Events.Where(e => (e.Type == "INCOMING" || e.Type == "ESCALATED") && e.FacilityId != null).GroupBy(e => e.FacilityId!).Select(g => (Facility: g.Key, At: g.Min(e => e.Time)));
            foreach (var a in asked)
            {
                asks++;
                var first = c.Events.Where(e => e.Type == "REPLY" && e.FacilityId == a.Facility && e.Reply != null && e.Time >= a.At).OrderBy(e => e.Time).FirstOrDefault();
                if (first == null) continue;
                answered++;
                if (first.Reply == 3) declined++;
            }
        }

        int Count(string s) => sent.Count(c => c.Status == s);
        int yes = sent.Count(c => c.ReadyOnArrival == "yes");
        int no = sent.Count(c => c.ReadyOnArrival == "no");
        int done = Count("CLOSED") + Count("DISCHARGED") + Count("TRANSFERRED") + Count("NOT_ARRIVED") + Count("CANCELLED");
        return new ImpactDto(source, from, to, asOf, trackingStarts,
            sent.Count, valid.Count, Rate(valid.Count, sent.Count), timing, invalid, sent.Count - valid.Count,
            sent.Count(c => c.Rerouted), sent.Count(c => c.Rerouted && valid.Contains(c)),
            asks, answered, declined, Rate(declined, answered), asks - answered,
            Count("CLOSED"), Count("DISCHARGED"), Count("TRANSFERRED"), Count("NOT_ARRIVED"), Count("CANCELLED"), sent.Count - done,
            yes, no, sent.Count(c => c.ReadyOnArrival == "unknown"), Rate(no, yes + no),
            expectedShifts, updatedShifts, Rate(updatedShifts, expectedShifts));
    }

    public static GapsDto Gaps(string source, List<InsightFacility> facilities, List<InsightCheckin> checkins, List<InsightFull> fulls, DateTime from, DateTime to, DateTime asOf, DateTime? trackingStarts)
    {
        var shifts = Shifts(from, to, asOf, trackingStarts);
        var list = new List<GapFacilityDto>();
        foreach (var f in facilities)
        {
            var mine = checkins.Where(c => c.FacilityId == f.Id).ToList();
            // the latest check-in saved inside each shift; none means the shift was silent
            var perShift = shifts.Select(s => mine.Where(c => c.Time >= s.Start && c.Time < s.End).OrderBy(c => c.Time).LastOrDefault()).ToList();
            int updated = perShift.Count(c => c != null);
            var items = new List<GapItemDto>();
            foreach (var id in Checklists.ItemIds)
            {
                int unavailable = 0, known = 0, unknown = 0, missing = 0;
                foreach (var c in perShift)
                {
                    if (c == null) { missing++; continue; }
                    c.Items.TryGetValue(id, out var v);
                    if (v == null) unknown++;
                    else { known++; if (v == false) unavailable++; }
                }
                items.Add(new GapItemDto(id, Checklists.Short[id], shifts.Count, known, unavailable, unknown, missing, Rate(unavailable, known), ItemFlag(shifts.Count, known, unavailable)));
            }
            var (count, minutes) = FullTime(fulls.Where(x => x.FacilityId == f.Id).ToList(), from, to < asOf ? to : asOf);
            string flag = shifts.Count == 0 ? "schedule"
                : updated < 8 || updated < 0.7 * shifts.Count ? "insufficient"
                : items.Any(i => i.Flag == "review") ? "review" : "ok";
            list.Add(new GapFacilityDto(f.Id, f.Name, shifts.Count, updated, Rate(updated, shifts.Count), count, minutes, flag, items));
        }
        return new GapsDto(source, from, to, asOf, trackingStarts, RuleVersion, list);
    }

    // proposed review rules from the business guide, adjustable after a pilot
    static string ItemFlag(int expected, int known, int unavailable)
    {
        if (expected == 0) return "schedule";
        if (known < 8 || known < 0.7 * expected) return "insufficient";
        if (unavailable >= 2 && unavailable >= 0.2 * known) return "review";
        return "ok";
    }

    // FULL lasts until it is cleared or runs out (two hours); overlaps merge, and time outside the window is cut off
    public static (int Count, int Minutes) FullTime(List<InsightFull> events, DateTime from, DateTime to)
    {
        var sorted = events.OrderBy(e => e.At).ToList();
        var spans = new List<(DateTime S, DateTime E)>();
        for (int i = 0; i < sorted.Count; i++)
        {
            if (!sorted[i].IsFull) continue;
            var end = sorted[i].At + RoutingEngine.FullLength;
            var clear = sorted.Skip(i + 1).FirstOrDefault(e => !e.IsFull);
            if (clear != null && clear.At < end) end = clear.At;
            var s = sorted[i].At < from ? from : sorted[i].At;
            var e = end > to ? to : end;
            if (e > s) spans.Add((s, e));
        }
        var merged = new List<(DateTime S, DateTime E)>();
        foreach (var sp in spans.OrderBy(x => x.S))
        {
            if (merged.Count > 0 && sp.S <= merged[^1].E) merged[^1] = (merged[^1].S, sp.E > merged[^1].E ? sp.E : merged[^1].E);
            else merged.Add(sp);
        }
        return (merged.Count, (int)Math.Round(merged.Sum(m => (m.E - m.S).TotalMinutes)));
    }

    // one row per hospital and item; cells that start like a formula are made plain text for spreadsheets
    public static string Csv(GapsDto g)
    {
        static string Cell(string s)
        {
            if (s.Length > 0 && "=+-@".Contains(s[0])) s = "'" + s;
            return s.Contains(',') || s.Contains('"') ? $"\"{s.Replace("\"", "\"\"")}\"" : s;
        }
        var sb = new System.Text.StringBuilder();
        sb.AppendLine($"# Kavach for mothers resource gaps,source={g.Source},from={(g.From + Ist):yyyy-MM-dd},to={(g.To + Ist):yyyy-MM-dd},timezone=Asia/Kolkata,generated={(g.AsOf + Ist):yyyy-MM-dd HH:mm},rules={g.RuleVersion}");
        sb.AppendLine("facility,name,item,expected,known,unavailable,unknown,missing,unavailable_rate,flag");
        foreach (var f in g.Facilities)
            foreach (var i in f.Items)
                sb.AppendLine(string.Join(",", Cell(f.FacilityId), Cell(f.Name), Cell(i.Label), i.Expected, i.Known, i.Unavailable, i.Unknown, i.Missing, i.Rate == null ? "" : i.Rate.Value.ToString("0.000", System.Globalization.CultureInfo.InvariantCulture), i.Flag));
        return sb.ToString();
    }
}
