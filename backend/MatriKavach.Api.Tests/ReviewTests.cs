using MatriKavach.Api.Data;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Xunit;

namespace MatriKavach.Api.Tests;

// The six findings from the 20 Dec 2026 team review, as regression tests
public class ReviewTests
{
    static async Task<AppDbContext> NewDb()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        return db;
    }

    static CreateCaseRequest Pph() => new("pph", new PatientDto("Lakshmi Devi", 24, "B+", "90000 00010", true));

    static int IdOf(CaseDto c) => Mappers.ParseCode(c.Id)!.Value;

    [Fact]
    public async Task AmbulanceIsNeverDoubleBooked()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        List<string?> ids = [];
        for (int i = 0; i < 3; i++) ids.Add((await s.Send(IdOf((await s.Create(Pph()))!)))!.AmbulanceId);
        Assert.Equal(["amb_1", "amb_2", null], ids);
    }

    [Fact]
    public async Task AmbulanceIsFreeAgainAfterCaseCloses()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var first = IdOf((await s.Send(IdOf((await s.Create(Pph()))!)))!);
        await s.Send(IdOf((await s.Create(Pph()))!));
        await s.Cancel(first);
        Assert.Equal("amb_1", (await s.Send(IdOf((await s.Create(Pph()))!)))!.AmbulanceId);
    }

    [Fact]
    public async Task SendRechecksAHospitalThatWentFull()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await new DistrictService(db).SetFull("dh_devgarh", true);
        var c = (await s.Send(id))!;
        Assert.Equal("PROPOSED", c.Status);
        Assert.Null(c.AmbulanceId);
        Assert.NotEqual("dh_devgarh", c.Proposal!.Proposed?.FacilityId);
    }

    [Fact]
    public async Task HeldBackupThatWentFullIsNotConfirmed()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("sdh_kheri", 1, null));
        await new DistrictService(db).SetFull("sdh_kheri", true);
        Assert.NotEqual("sdh_kheri", (await s.Reply(id, new("dh_devgarh", 3, null)))!.ConfirmedId);
    }

    [Fact]
    public async Task NoBloodUnitsListedMeansNotReady()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var dh = db.Checkins.Single(x => x.FacilityId == "dh_devgarh");
        dh.BloodUnitsJson = "{}";
        await db.SaveChangesAsync();
        Assert.NotEqual("dh_devgarh", (await s.Create(Pph()))!.Proposal!.Proposed?.FacilityId);
    }

    [Fact]
    public async Task AlwaysReadyIsOffUnlessSet()
    {
        var db = await NewDb();
        db.Checkins.RemoveRange(db.Checkins);
        await db.SaveChangesAsync();
        var s = new ReferralService(db, new ConfigurationBuilder().Build());
        Assert.Null((await s.Create(Pph()))!.Proposal!.Proposed);
    }

    [Fact]
    public async Task AlwaysReadyWorksWhenSet()
    {
        var db = await NewDb();
        db.Checkins.RemoveRange(db.Checkins);
        await db.SaveChangesAsync();
        var config = new ConfigurationBuilder().AddInMemoryCollection(new Dictionary<string, string?> { ["Testing:AlwaysReady"] = "sdh_kheri" }).Build();
        Assert.Equal("sdh_kheri", (await new ReferralService(db, config).Create(Pph()))!.Proposal!.Proposed?.FacilityId);
    }

    // Devgarh: 59 min drive but ready in 90. Kheri: 70 min drive, ready now. The app never picks: both stay held and the nurse chooses.
    [Fact]
    public async Task SlowFirstChoiceWaitsForTheNurse()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("sdh_kheri", 1, null));
        var c = (await s.Reply(id, new("dh_devgarh", 2, 90)))!;
        Assert.Equal("choose", c.Stage);
        Assert.Null(c.ConfirmedId);
        Assert.Null(c.Deadline);
        Assert.Equal("sdh_kheri", c.BackupId);
        Assert.True(c.BackupHeld);
        Assert.Equal(90, c.ReadyInMin);
    }

    [Fact]
    public async Task NurseCanChooseTheBackup()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("sdh_kheri", 1, null));
        await s.Reply(id, new("dh_devgarh", 2, 90));
        var c = (await s.Choose(id, "sdh_kheri"))!;
        Assert.Equal("sdh_kheri", c.ConfirmedId);
        Assert.Contains(c.Events, e => e.Type == "CHOSEN");
    }

    [Fact]
    public async Task NurseCanChooseTheSlowFirstChoice()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("sdh_kheri", 1, null));
        await s.Reply(id, new("dh_devgarh", 2, 90));
        var c = (await s.Choose(id, "dh_devgarh"))!;
        Assert.Equal("dh_devgarh", c.ConfirmedId);
        Assert.Equal(90, c.ReadyInMin);
    }

    [Fact]
    public async Task ChoosingABackupThatWentFullIsRefused()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("sdh_kheri", 1, null));
        await s.Reply(id, new("dh_devgarh", 2, 90));
        await new DistrictService(db).SetFull("sdh_kheri", true);
        var c = (await s.Choose(id, "sdh_kheri"))!;
        Assert.Null(c.ConfirmedId);
        Assert.Null(c.BackupId);
        Assert.Contains(c.Events, e => e.Type == "NOT_CHOSEN");
    }

    [Fact]
    public async Task ArrivalWithNoAnswerIsNotCountedAsReady()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("dh_devgarh", 1, null));
        Assert.Equal("unknown", (await s.Close(id, new(1, null, null, "Mother stable")))!.ReadyOnArrival);
    }

    [Fact]
    public async Task QuickFirstChoiceStillWins()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new("sdh_kheri", 1, null));
        Assert.Equal("dh_devgarh", (await s.Reply(id, new("dh_devgarh", 2, 15)))!.ConfirmedId);
    }
}
