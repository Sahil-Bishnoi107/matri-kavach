using MatriKavach.Api.Data.Entities;

namespace MatriKavach.Api.Services;

public record FacilityStatus(Facility Facility, string Status, List<string> Missing, int Eta, Checkin? Checkin)
{
    public bool IsReady => Status == RoutingEngine.Ready;

    public string Reason(string? bloodGroup)
    {
        if (Status == RoutingEngine.Full) return "pressed FULL";
        if (Status == RoutingEngine.Uncertain) return "no check-in this shift";
        var parts = new List<string>();
        foreach (var m in Missing)
        {
            if (m == "blood_stock") parts.Add($"no {bloodGroup ?? ""} blood".Replace("  ", " "));
            else parts.Add($"no {Checklists.Short[m]}");
        }
        return $"{string.Join(", ", parts)} tonight";
    }
}

public record Proposal(bool Routed, FacilityStatus? Proposed, FacilityStatus? Backup, List<FacilityStatus> Skipped, FacilityStatus? Fallback);

// Pure rules: no clock reads, no randomness, no AI. "now" is always passed in. Same rules as the app's RoutingEngine.
public static class RoutingEngine
{
    public const string Ready = "READY";
    public const string NotReady = "NOT_READY";
    public const string Uncertain = "UNCERTAIN";
    public const string Full = "FULL";
    public static readonly TimeSpan ShiftLength = TimeSpan.FromHours(8);
    public static readonly TimeSpan FullLength = TimeSpan.FromHours(2);

    public static int Eta(double km) => (int)Math.Round(km / 30 * 60 * 1.4, MidpointRounding.AwayFromZero);

    public static FacilityStatus Status(Facility f, Checkin? c, DateTime? fullAt, EmergencyDef e, string? bloodGroup, DateTime now)
    {
        var minutes = Eta(f.Km);
        if (fullAt != null && now - fullAt.Value < FullLength) return new FacilityStatus(f, Full, [], minutes, c);
        if (c == null || now - c.Time >= ShiftLength) return new FacilityStatus(f, Uncertain, [], minutes, c);
        var items = c.Items;
        var units = c.BloodUnits;
        var missing = new List<string>();
        foreach (var id in e.Requires)
        {
            if (!(items.TryGetValue(id, out var v) && v == true)) missing.Add(id);
        }
        // units not given for her group count as none: the hospital must say it has her blood
        if (e.NeedsBlood && bloodGroup != null && (units.TryGetValue(bloodGroup, out var n) ? n : 0) == 0 && !missing.Contains("blood")) missing.Add("blood_stock");
        return new FacilityStatus(f, missing.Count == 0 ? Ready : NotReady, missing, minutes, c);
    }

    public static List<FacilityStatus> Statuses(List<Facility> facilities, Dictionary<string, Checkin> checkins, Dictionary<string, DateTime> fullAt, EmergencyDef e, string? bloodGroup, DateTime now)
    {
        var list = new List<FacilityStatus>();
        foreach (var f in facilities)
        {
            if (!f.IsHospital) continue;
            checkins.TryGetValue(f.Id, out var c);
            DateTime? full = fullAt.TryGetValue(f.Id, out var fa) ? fa : null;
            list.Add(Status(f, c, full, e, bloodGroup, now));
        }
        return list.OrderBy(s => s.Eta).ThenBy(s => s.Facility.Km).ToList();
    }

    public static List<FacilityStatus> Candidates(List<Facility> facilities, Dictionary<string, Checkin> checkins, Dictionary<string, DateTime> fullAt, EmergencyDef e, string? bloodGroup, HashSet<string> tried, DateTime now)
        => Statuses(facilities, checkins, fullAt, e, bloodGroup, now).Where(s => s.IsReady && !tried.Contains(s.Facility.Id)).ToList();

    public static Proposal Propose(List<Facility> facilities, Dictionary<string, Checkin> checkins, Dictionary<string, DateTime> fullAt, EmergencyDef e, string? bloodGroup, HashSet<string> tried, DateTime now)
    {
        if (!e.Routed) return new Proposal(false, null, null, [], null);
        var all = Statuses(facilities, checkins, fullAt, e, bloodGroup, now);
        var cands = Candidates(facilities, checkins, fullAt, e, bloodGroup, tried, now);
        var skipped = all.Where(s => !s.IsReady).ToList();
        var fb = cands.Count == 0 ? Fallback(facilities, checkins, fullAt, e, bloodGroup, now) : null;
        return new Proposal(true, cands.Count > 0 ? cands[0] : null, cands.Count > 1 ? cands[1] : null, skipped, fb);
    }

    public static FacilityStatus? Next(List<Facility> facilities, Dictionary<string, Checkin> checkins, Dictionary<string, DateTime> fullAt, EmergencyDef e, string? bloodGroup, HashSet<string> tried, DateTime now)
    {
        var cands = Candidates(facilities, checkins, fullAt, e, bloodGroup, tried, now);
        return cands.Count == 0 ? null : cands[0];
    }

    public static FacilityStatus? Fallback(List<Facility> facilities, Dictionary<string, Checkin> checkins, Dictionary<string, DateTime> fullAt, EmergencyDef e, string? bloodGroup, DateTime now)
    {
        var f = facilities.FirstOrDefault(x => x.Kind == "fallback");
        if (f == null) return null;
        checkins.TryGetValue(f.Id, out var c);
        DateTime? full = fullAt.TryGetValue(f.Id, out var fa) ? fa : null;
        return Status(f, c, full, e, bloodGroup, now);
    }
}
