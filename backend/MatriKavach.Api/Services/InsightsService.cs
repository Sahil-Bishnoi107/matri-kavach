using MatriKavach.Api.Data;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

// The district officer's report: live from the history tables, or the fixed sample month. The two are never mixed.
public class InsightsService(AppDbContext db)
{
    public const string Live = "live";
    public const string Sample = "sample";

    public async Task<ImpactDto> Impact(string source, DateTime from, DateTime to)
    {
        var gaps = await Gaps(source, from, to);
        int expected = gaps.Facilities.Sum(f => f.Expected);
        int updated = gaps.Facilities.Sum(f => f.Updated);
        if (source == Sample) return Insights.Impact(Sample, SampleMonth.Cases(), SampleMonth.From, SampleMonth.To, SampleMonth.To, SampleMonth.From, expected, updated);

        var rows = await db.Cases.AsNoTracking().Include(c => c.Events).Where(c => c.SentAt != null && c.SentAt >= from && c.SentAt < to).ToListAsync();
        var cases = rows.Select(c => new InsightCase(c.Id, c.Status, c.SentAt, c.ConfirmedAt, c.Rerouted, c.ReadyOnArrival,
            c.Events.Select(e => new InsightEvent(e.Type, e.FacilityId, e.Reply, e.Time)).ToList())).ToList();
        // asks and replies are only countable from the day they started being recorded
        var tracking = await db.CaseEvents.AsNoTracking().Where(e => e.FacilityId != null).OrderBy(e => e.Time).Select(e => (DateTime?)e.Time).FirstOrDefaultAsync();
        return Insights.Impact(Live, cases, from, to, DateTime.UtcNow, tracking, expected, updated);
    }

    public async Task<GapsDto> Gaps(string source, DateTime from, DateTime to)
    {
        if (source == Sample) return Insights.Gaps(Sample, SampleMonth.Facilities, SampleMonth.Checkins(), SampleMonth.Fulls(), SampleMonth.From, SampleMonth.To, SampleMonth.To, SampleMonth.From);

        var facilities = await db.Facilities.AsNoTracking().OrderBy(f => f.Km).Select(f => new InsightFacility(f.Id, f.Name)).ToListAsync();
        var history = await db.CheckinHistory.AsNoTracking().Where(h => h.Time >= from && h.Time < to).ToListAsync();
        var checkins = history.Select(h => new InsightCheckin(h.FacilityId, h.Time, new Data.Entities.Checkin { ItemsJson = h.ItemsJson }.Items)).ToList();
        // an earlier FULL can still be running when the period starts
        var fulls = await db.CapacityEvents.AsNoTracking().Where(e => e.At >= from - RoutingEngine.FullLength && e.At < to).Select(e => new InsightFull(e.FacilityId, e.IsFull, e.At)).ToListAsync();
        var firstCheckin = await db.CheckinHistory.AsNoTracking().OrderBy(h => h.Time).Select(h => (DateTime?)h.Time).FirstOrDefaultAsync();
        var firstFull = await db.CapacityEvents.AsNoTracking().OrderBy(e => e.At).Select(e => (DateTime?)e.At).FirstOrDefaultAsync();
        DateTime? tracking = firstCheckin == null ? firstFull : firstFull == null ? firstCheckin : (firstCheckin < firstFull ? firstCheckin : firstFull);
        return Insights.Gaps(Live, facilities, checkins, fulls, from, to, DateTime.UtcNow, tracking);
    }
}

// November 2026, made up for showing the report. Same hospitals as the app, no patient names.
public static class SampleMonth
{
    public static readonly DateTime From = Insights.LocalMidnight(new DateOnly(2026, 11, 1));
    public static readonly DateTime To = Insights.LocalMidnight(new DateOnly(2026, 12, 1));

    public static readonly List<InsightFacility> Facilities =
    [
        new("chc_sonpur", "CHC Sonpur"), new("dh_devgarh", "DH Devgarh"), new("sdh_kheri", "SDH Kheri"), new("gmc_rajnagar", "GMC Rajnagar"),
    ];

    static DateTime T(int day, int hour, int minute) => Insights.LocalMidnight(new DateOnly(2026, 11, day)).AddHours(hour).AddMinutes(minute);
    static InsightEvent Ask(string f, DateTime at) => new("INCOMING", f, null, at);
    static InsightEvent Reply(string f, int r, DateTime at) => new("REPLY", f, r, at);

    // five sent referrals: four confirmed after 60, 120, 180 and 600 seconds, one still with the district
    public static List<InsightCase> Cases()
    {
        DateTime a = T(3, 21, 10), b = T(9, 2, 40), c = T(14, 11, 5), d = T(21, 19, 30), e = T(28, 23, 50);
        return
        [
            new(1, "CLOSED", a, a.AddSeconds(60), false, "yes", [Ask("dh_devgarh", a), Ask("sdh_kheri", a), Reply("dh_devgarh", 1, a.AddSeconds(60))]),
            new(2, "DISCHARGED", b, b.AddSeconds(120), false, "yes", [Ask("dh_devgarh", b), Ask("sdh_kheri", b), Reply("sdh_kheri", 1, b.AddSeconds(90)), Reply("dh_devgarh", 1, b.AddSeconds(120))]),
            new(3, "CLOSED", c, c.AddSeconds(180), false, "no", [Ask("sdh_kheri", c), Reply("sdh_kheri", 1, c.AddSeconds(180))]),
            new(4, "TRANSFERRED", d, d.AddSeconds(600), true, "yes", [Ask("dh_devgarh", d), Ask("sdh_kheri", d), Reply("dh_devgarh", 3, d.AddSeconds(200)), Reply("sdh_kheri", 1, d.AddSeconds(600))]),
            new(5, "ESCALATED", e, null, true, null, [Ask("dh_devgarh", e), Ask("sdh_kheri", e), Reply("dh_devgarh", 3, e.AddSeconds(150)), new("ESCALATED", "gmc_rajnagar", null, e.AddSeconds(300)), Reply("gmc_rajnagar", 3, e.AddSeconds(420))]),
        ];
    }

    static readonly string[] ChcMissing = ["anaesthetist", "lab", "hdu", "newborn", "usg", "paed", "sncu"];

    // one check-in in most shifts; the CHC skips every third shift, so its report says "not enough data"
    public static List<InsightCheckin> Checkins()
    {
        var res = new List<InsightCheckin>();
        var shifts = Insights.Shifts(From, To, To, From);
        for (int s = 0; s < shifts.Count; s++)
        {
            foreach (var f in Facilities)
            {
                bool skip = f.Id switch { "chc_sonpur" => s % 3 == 0, "dh_devgarh" => s % 29 == 5, "sdh_kheri" => s % 31 == 11, _ => s % 41 == 20 };
                if (skip) continue;
                var items = Checklists.ItemIds.ToDictionary(id => id, _ => (bool?)true);
                if (f.Id == "chc_sonpur") foreach (var id in ChcMissing) items[id] = false;
                if (f.Id == "dh_devgarh")
                {
                    items["hdu"] = false;
                    if (s % 4 == 1) items["theatre"] = false;
                    if (s % 13 == 7) items["theatre"] = null;
                }
                if (f.Id == "sdh_kheri")
                {
                    if (s % 9 == 2) items["theatre"] = false;
                    if (s % 10 == 3) items["blood"] = null;
                }
                res.Add(new InsightCheckin(f.Id, shifts[s].Start.AddMinutes(35), items));
            }
        }
        return res;
    }

    public static List<InsightFull> Fulls() =>
    [
        new("dh_devgarh", true, T(8, 21, 0)), new("dh_devgarh", false, T(8, 22, 10)),
        new("dh_devgarh", true, T(19, 2, 0)),
        new("dh_devgarh", true, T(27, 23, 30)),
        new("sdh_kheri", true, T(12, 15, 0)), new("sdh_kheri", false, T(12, 16, 0)),
    ];
}
