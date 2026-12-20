using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Services;
using Microsoft.EntityFrameworkCore;
using System.Runtime.CompilerServices;
using System.Text.Json;
using Xunit;

namespace MatriKavach.Api.Tests;

public class ReferralServiceTests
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
    public async Task A_new_case_is_proposed_with_a_readable_timeline()
    {
        var db = await NewDb();
        var c = (await new ReferralService(db).Create(Pph()))!;
        Assert.Equal("MK-1001", c.Id);
        Assert.Equal(CaseStatus.Proposed, c.Status);
        Assert.Equal("dh_devgarh", c.Proposal!.Proposed!.FacilityId);
        Assert.Equal("sdh_kheri", c.Proposal.Backup!.FacilityId);
        Assert.Contains(c.Events, e => e.Type == "PROPOSED" && e.Text.Contains("Skipped: CHC Sonpur"));
    }

    [Fact]
    public async Task Sending_asks_both_hospitals_and_dispatches_an_ambulance()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var c = (await s.Create(Pph()))!;
        c = (await s.Send(IdOf(c)))!;
        Assert.Equal(CaseStatus.Sent, c.Status);
        Assert.Equal("dh_devgarh", c.PrimaryId);
        Assert.Equal("sdh_kheri", c.BackupId);
        Assert.Equal("amb_1", c.AmbulanceId);
        Assert.NotNull(c.Deadline);
    }

    [Fact]
    public async Task Primary_says_no_so_backup_is_promoted_and_when_it_says_yes_the_case_is_confirmed()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        var c = (await s.Reply(id, new HospitalReplyRequest("dh_devgarh", 3, null)))!;
        Assert.Equal("sdh_kheri", c.PrimaryId);
        Assert.True(c.Rerouted);
        c = (await s.Reply(id, new HospitalReplyRequest("sdh_kheri", 1, null)))!;
        Assert.Equal(CaseStatus.Confirmed, c.Status);
        Assert.Equal("sdh_kheri", c.ConfirmedId);
        Assert.Contains(c.Events, e => e.Type == "BLOOD");
    }

    [Fact]
    public async Task A_held_backup_is_confirmed_at_once_when_the_primary_declines()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        var held = (await s.Reply(id, new HospitalReplyRequest("sdh_kheri", 2, 15)))!;
        Assert.True(held.BackupHeld);
        var c = (await s.Reply(id, new HospitalReplyRequest("dh_devgarh", 3, null)))!;
        Assert.Equal(CaseStatus.Confirmed, c.Status);
        Assert.Equal("sdh_kheri", c.ConfirmedId);
        Assert.Equal(15, c.ReadyInMin);
    }

    [Fact]
    public async Task Both_hospitals_decline_so_the_fallback_is_asked_and_the_district_is_alerted()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new HospitalReplyRequest("sdh_kheri", 3, null));
        var c = (await s.Reply(id, new HospitalReplyRequest("dh_devgarh", 3, null)))!;
        Assert.Equal(CaseStatus.Escalated, c.Status);
        Assert.Equal("gmc_rajnagar", c.PrimaryId);
        Assert.Contains(c.Events, e => e.Type == "DISTRICT");
    }

    [Fact]
    public async Task No_reply_in_two_minutes_rings_the_labour_room_then_moves_on()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        var row = await db.Cases.FirstAsync(c => c.Id == id);
        row.Deadline = DateTime.UtcNow.AddSeconds(-1);
        await db.SaveChangesAsync();
        await s.ProcessTimeouts();
        var c = (await s.Get(id))!;
        Assert.Equal("call", c.Stage);
        Assert.Contains(c.Events, e => e.Type == "CALL");
        row = await db.Cases.FirstAsync(x => x.Id == id);
        row.Deadline = DateTime.UtcNow.AddSeconds(-1);
        await db.SaveChangesAsync();
        await s.ProcessTimeouts();
        c = (await s.Get(id))!;
        Assert.Equal("sdh_kheri", c.PrimaryId);
        Assert.Equal("reply", c.Stage);
    }

    [Fact]
    public async Task Arrival_closes_the_loop_and_records_a_mismatch()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new HospitalReplyRequest("dh_devgarh", 1, null));
        await s.TeamReady(id);
        var c = (await s.Close(id, new CloseCaseRequest(1, false, "blood", "stable")))!;
        Assert.Equal(CaseStatus.Closed, c.Status);
        Assert.Equal("no", c.ReadyOnArrival);
        Assert.Contains(c.Events, e => e.Type == "MISMATCH");
    }

    [Fact]
    public async Task Other_emergencies_are_never_routed()
    {
        var db = await NewDb();
        var c = (await new ReferralService(db).Create(new("other", new PatientDto("Unknown", null, null, "", null))))!;
        Assert.Null(c.Proposal);
        Assert.Contains(c.Events, e => e.Type == "NOT_ROUTED");
    }

    [Fact]
    public async Task A_checkin_saved_from_the_labour_room_replaces_the_seed_one()
    {
        var db = await NewDb();
        var d = new DistrictService(db);
        var items = Checklists.ItemIds.ToDictionary(i => i, i => (bool?)true);
        var res = (await d.SaveCheckin(new SaveCheckinRequest("chc_sonpur", items, 3, new() { ["B+"] = 2 }, "Duty nurse", "voice")))!;
        var ci = res.Checkins.Single(x => x.FacilityId == "chc_sonpur");
        Assert.Equal("voice", ci.Source);
        Assert.Equal(3, ci.NursesOnDuty);
        var c = (await new ReferralService(db).Create(Pph()))!;
        Assert.Equal("chc_sonpur", c.Proposal!.Proposed!.FacilityId);
    }

    // writes the exact JSON the API sends, so the Flutter side can test that it parses it (test/ApiContract_test.dart)
    [Fact]
    public async Task Writes_the_contract_samples_for_the_app()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var id = IdOf((await s.Create(Pph()))!);
        await s.Send(id);
        await s.Reply(id, new HospitalReplyRequest("sdh_kheri", 2, 15));
        var dir = Path.Combine(Path.GetDirectoryName(ThisFile())!, "contract");
        Directory.CreateDirectory(dir);
        var web = new JsonSerializerOptions(JsonSerializerDefaults.Web);
        File.WriteAllText(Path.Combine(dir, "cases.json"), JsonSerializer.Serialize(await s.List(), web));
        File.WriteAllText(Path.Combine(dir, "district.json"), JsonSerializer.Serialize(await new DistrictService(db).Get(), web));
    }

    static string ThisFile([CallerFilePath] string path = "") => path;
}