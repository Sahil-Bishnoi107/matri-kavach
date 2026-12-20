using MatriKavach.Api.Data;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Services;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace MatriKavach.Api.Tests;

// The district report numbers, checked against the worked examples in the business guide
public class InsightsTests
{
    static readonly DateTime Nov1 = Insights.LocalMidnight(new DateOnly(2026, 11, 1));

    [Fact]
    public void ImpactMatchesTheGuideFixture()
    {
        var i = Insights.Impact("sample", SampleMonth.Cases(), SampleMonth.From, SampleMonth.To, SampleMonth.To, SampleMonth.From, 0, 0);
        Assert.Equal(5, i.Sent);
        Assert.Equal(4, i.Confirmed);
        Assert.Equal(0.8, i.ConfirmedRate);
        Assert.Equal(4, i.ConfirmSec.N);
        Assert.Equal(150, i.ConfirmSec.Median);
        Assert.Equal(240, i.ConfirmSec.Mean);
        Assert.Equal(474, i.ConfirmSec.P90!.Value, 6);
        Assert.Equal(1, i.Unconfirmed);
        Assert.Equal(2, i.Rerouted);
        Assert.Equal(1, i.ConfirmedAfterReroute);
        Assert.Null(i.ShiftCompliance);
    }

    [Fact]
    public void FirstReplyCountsOnceAndALateReplyIsNotANewOne()
    {
        var i = Insights.Impact("sample", SampleMonth.Cases(), SampleMonth.From, SampleMonth.To, SampleMonth.To, SampleMonth.From, 0, 0);
        // asks: 2 + 2 + 1 + 2 + 3 = 10; SDH never answered on cases 1 and 5
        Assert.Equal(10, i.Asks);
        Assert.Equal(8, i.Answered);
        Assert.Equal(2, i.Unanswered);
        Assert.Equal(3, i.Declined);
    }

    [Fact]
    public void TenShiftExampleGivesTheGuideNumbers()
    {
        var asOf = Nov1.AddHours(6 + 80);
        var shifts = Insights.Shifts(Nov1, Nov1.AddDays(10), asOf, Nov1);
        Assert.Equal(10, shifts.Count);
        var checkins = new List<InsightCheckin>();
        bool?[] theatre = [true, true, true, true, true, true, false, false, null];
        for (int s = 0; s < 9; s++) checkins.Add(new InsightCheckin("dh", shifts[s].Start.AddMinutes(10), new() { ["theatre"] = theatre[s] }));
        var g = Insights.Gaps("live", [new("dh", "DH")], checkins, [], Nov1, Nov1.AddDays(10), asOf, Nov1);
        var f = g.Facilities[0];
        Assert.Equal(10, f.Expected);
        Assert.Equal(9, f.Updated);
        var t = f.Items.First(x => x.Item == "theatre");
        Assert.Equal(8, t.Known);
        Assert.Equal(2, t.Unavailable);
        Assert.Equal(1, t.Unknown);
        Assert.Equal(1, t.Missing);
        Assert.Equal(0.25, t.Rate);
        Assert.Equal("review", t.Flag);
    }

    [Fact]
    public void MissingCheckinIsSilenceNotShortage()
    {
        var asOf = Nov1.AddHours(6 + 80);
        var g = Insights.Gaps("live", [new("dh", "DH")], [], [], Nov1, Nov1.AddDays(10), asOf, Nov1);
        var t = g.Facilities[0].Items.First(x => x.Item == "theatre");
        Assert.Equal(0, t.Unavailable);
        Assert.Equal(10, t.Missing);
        Assert.Null(t.Rate);
        Assert.Equal("insufficient", g.Facilities[0].Flag);
    }

    [Fact]
    public void NoTrackingMeansNoExpectedShifts()
    {
        var g = Insights.Gaps("live", [new("dh", "DH")], [], [], Nov1, Nov1.AddDays(10), Nov1.AddDays(10), null);
        Assert.Equal("schedule", g.Facilities[0].Flag);
        Assert.Equal(0, g.Facilities[0].Expected);
    }

    [Fact]
    public void FullBeforeMidnightIsCutAtTheWindow()
    {
        var at = Nov1.AddHours(23.5);
        var (count, minutes) = Insights.FullTime([new("dh", true, at)], Nov1, Nov1.AddDays(1));
        Assert.Equal(1, count);
        Assert.Equal(30, minutes);
        // a FULL that started before the window still counts inside it
        var (c2, m2) = Insights.FullTime([new("dh", true, at)], Nov1.AddDays(1), Nov1.AddDays(2));
        Assert.Equal(1, c2);
        Assert.Equal(90, m2);
    }

    [Fact]
    public void ClearingFullEndsItAndOverlapsMerge()
    {
        var at = Nov1.AddHours(10);
        var (count, minutes) = Insights.FullTime([new("dh", true, at), new("dh", true, at.AddMinutes(60)), new("dh", false, at.AddMinutes(90))], Nov1, Nov1.AddDays(1));
        Assert.Equal(1, count);
        Assert.Equal(90, minutes);
    }

    [Fact]
    public void SampleMonthFlagsTheRightHospitals()
    {
        var g = Insights.Gaps("sample", SampleMonth.Facilities, SampleMonth.Checkins(), SampleMonth.Fulls(), SampleMonth.From, SampleMonth.To, SampleMonth.To, SampleMonth.From);
        Assert.Equal("insufficient", g.Facilities.First(f => f.FacilityId == "chc_sonpur").Flag);
        var dh = g.Facilities.First(f => f.FacilityId == "dh_devgarh");
        Assert.Equal("review", dh.Flag);
        Assert.Equal("review", dh.Items.First(i => i.Item == "theatre").Flag);
        Assert.Equal(3, dh.FullCount);
        Assert.Equal("ok", g.Facilities.First(f => f.FacilityId == "gmc_rajnagar").Flag);
    }

    [Fact]
    public void CsvHasOneRowPerHospitalAndItemAndNoFormulas()
    {
        var g = Insights.Gaps("sample", [new("x", "=HYPERLINK(1)")], [], [], SampleMonth.From, SampleMonth.To, SampleMonth.To, SampleMonth.From);
        var lines = Insights.Csv(g).Trim().Split('\n');
        Assert.Equal(2 + Checklists.ItemIds.Length, lines.Length);
        Assert.Contains("'=HYPERLINK(1)", lines[2]);
    }

    [Fact]
    public async Task SavedCheckinAndFullGoIntoHistory()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        var s = new DistrictService(db);
        await s.SaveCheckin(new SaveCheckinRequest("dh_devgarh", new() { ["theatre"] = false }, 3, new() { ["B+"] = 2 }, "Sister Anjali", "voice"));
        await s.SetFull("dh_devgarh", true);
        await s.SetFull("dh_devgarh", false);
        Assert.Single(db.CheckinHistory);
        Assert.Equal(2, db.CapacityEvents.Count());
        // seed check-ins are never history
        Assert.DoesNotContain(db.CheckinHistory, h => h.Source == "seed");
    }

    [Fact]
    public async Task RepliesAreRecordedWithTheirHospital()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        var s = new ReferralService(db);
        var id = Mappers.ParseCode((await s.Create(new CreateCaseRequest("pph", new PatientDto("Test", 24, "B+", "90000 00010", true))))!.Id)!.Value;
        var sent = await s.Send(id);
        await s.Reply(id, new(sent!.PrimaryId!, 3, null));
        var events = db.CaseEvents.ToList();
        Assert.Contains(events, e => e.Type == "INCOMING" && e.FacilityId == sent.PrimaryId);
        Assert.Contains(events, e => e.Type == "REPLY" && e.FacilityId == sent.PrimaryId && e.Reply == 3);
    }
}
