using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Services;
using Xunit;

namespace MatriKavach.Api.Tests;

public class RoutingEngineTests
{
    static readonly DateTime Now = new(2026, 12, 19, 21, 0, 0, DateTimeKind.Utc);

    static List<Facility> Facilities() =>
    [
        new() { Id = "chc_sonpur", Name = "CHC Sonpur", Kind = "hospital", Km = 9 },
        new() { Id = "dh_devgarh", Name = "DH Devgarh", Kind = "hospital", Km = 21 },
        new() { Id = "sdh_kheri", Name = "SDH Kheri", Kind = "hospital", Km = 25 },
        new() { Id = "gmc_rajnagar", Name = "GMC Rajnagar", Kind = "fallback", Km = 52 },
    ];

    static Checkin Seed(string id, string[] notYes, Dictionary<string, int> units, TimeSpan? age = null)
    {
        var items = Checklists.ItemIds.ToDictionary(i => i, i => (bool?)!notYes.Contains(i));
        return new Checkin { FacilityId = id, Items = items, BloodUnits = units, Time = Now - (age ?? TimeSpan.FromHours(2)) };
    }

    static Dictionary<string, Checkin> Checkins() => new()
    {
        ["chc_sonpur"] = Seed("chc_sonpur", ["anaesthetist", "lab", "hdu", "newborn", "usg", "paed", "sncu"], new() { ["O+"] = 2 }),
        ["dh_devgarh"] = Seed("dh_devgarh", ["hdu"], new() { ["A+"] = 4, ["B+"] = 6, ["O+"] = 5, ["AB+"] = 1, ["O-"] = 1 }),
        ["sdh_kheri"] = Seed("sdh_kheri", [], new() { ["A+"] = 2, ["B+"] = 3, ["O+"] = 4, ["B-"] = 1, ["A-"] = 1 }),
        ["gmc_rajnagar"] = Seed("gmc_rajnagar", [], Checklists.BloodGroups.ToDictionary(g => g, _ => 10)),
    };

    static Proposal Propose(string emergency, string? blood, Dictionary<string, Checkin>? checkins = null, Dictionary<string, DateTime>? fullAt = null, HashSet<string>? tried = null)
        => RoutingEngine.Propose(Facilities(), checkins ?? Checkins(), fullAt ?? [], Checklists.Emergency(emergency)!, blood, tried ?? [], Now);

    [Fact]
    public void Eta_follows_the_formula()
    {
        Assert.Equal(25, RoutingEngine.Eta(9));
        Assert.Equal(59, RoutingEngine.Eta(21));
        Assert.Equal(70, RoutingEngine.Eta(25));
    }

    [Fact]
    public void Pph_with_B_positive_goes_to_DH_with_SDH_as_backup_and_CHC_skipped()
    {
        var p = Propose("pph", "B+");
        Assert.Equal("dh_devgarh", p.Proposed!.Facility.Id);
        Assert.Equal("sdh_kheri", p.Backup!.Facility.Id);
        var chc = Assert.Single(p.Skipped);
        Assert.Contains("anaesthetist", chc.Missing);
        Assert.Contains("blood_stock", chc.Missing);
    }

    [Fact]
    public void Pph_with_B_negative_goes_to_SDH_without_backup()
    {
        var p = Propose("pph", "B-");
        Assert.Equal("sdh_kheri", p.Proposed!.Facility.Id);
        Assert.Null(p.Backup);
    }

    [Fact]
    public void Eclampsia_goes_to_SDH_because_DH_has_no_HDU_bed()
    {
        Assert.Equal("sdh_kheri", Propose("eclampsia", null).Proposed!.Facility.Id);
    }

    [Fact]
    public void Newborn_goes_to_DH_with_SDH_as_backup()
    {
        var p = Propose("newborn", null);
        Assert.Equal("dh_devgarh", p.Proposed!.Facility.Id);
        Assert.Equal("sdh_kheri", p.Backup!.Facility.Id);
    }

    [Fact]
    public void Once_DH_is_tried_the_next_is_SDH_then_nobody_ready_gives_the_GMC_fallback()
    {
        var p = Propose("pph", "B+", tried: ["dh_devgarh"]);
        Assert.Equal("sdh_kheri", p.Proposed!.Facility.Id);
        var q = Propose("pph", "B+", tried: ["dh_devgarh", "sdh_kheri"]);
        Assert.Null(q.Proposed);
        Assert.Equal("gmc_rajnagar", q.Fallback!.Facility.Id);
    }

    [Fact]
    public void A_hospital_with_no_checkin_is_uncertain_and_never_proposed()
    {
        var c = Checkins();
        c.Remove("sdh_kheri");
        var p = Propose("pph", "B+", c);
        Assert.Null(p.Backup);
        Assert.Contains(p.Skipped, s => s.Facility.Id == "sdh_kheri" && s.Status == RoutingEngine.Uncertain);
    }

    [Fact]
    public void A_checkin_older_than_a_shift_counts_as_uncertain()
    {
        var c = Checkins();
        c["dh_devgarh"] = Seed("dh_devgarh", [], new() { ["B+"] = 6 }, TimeSpan.FromHours(8));
        Assert.Equal("sdh_kheri", Propose("pph", "B+", c).Proposed!.Facility.Id);
    }

    [Fact]
    public void A_hospital_that_pressed_FULL_in_the_last_two_hours_is_skipped()
    {
        var p = Propose("pph", "B+", fullAt: new() { ["dh_devgarh"] = Now - TimeSpan.FromMinutes(30) });
        Assert.Equal("sdh_kheri", p.Proposed!.Facility.Id);
        Assert.Contains(p.Skipped, s => s.Facility.Id == "dh_devgarh" && s.Status == RoutingEngine.Full);
    }

    [Fact]
    public void Other_is_never_routed()
    {
        var p = Propose("other", null);
        Assert.False(p.Routed);
        Assert.Null(p.Proposed);
    }

    [Fact]
    public void The_same_input_always_gives_the_same_answer()
    {
        var first = Propose("pph", "B+");
        for (var i = 0; i < 100; i++)
        {
            var again = Propose("pph", "B+");
            Assert.Equal(first.Proposed!.Facility.Id, again.Proposed!.Facility.Id);
            Assert.Equal(first.Backup!.Facility.Id, again.Backup!.Facility.Id);
        }
    }
}
