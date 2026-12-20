using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Services;
using Microsoft.EntityFrameworkCore;
using Xunit;

namespace MatriKavach.Api.Tests;

// a case must never sit on the home page with nothing left to press
public class StuckCaseTests
{
    static async Task<AppDbContext> NewDb()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        return db;
    }

    [Fact]
    public async Task NotRoutedCaseCanBeCancelled()
    {
        var db = await NewDb();
        var s = new ReferralService(db);
        var other = Checklists.Emergencies.First(e => !e.Routed);
        var c = (await s.Create(new(other.Id, new PatientDto("Lakshmi Devi", 24, "B+", "90000 00010", true))))!;
        var id = Mappers.ParseCode(c.Id)!.Value;
        var done = (await s.Cancel(id))!;
        Assert.Equal(CaseStatus.Cancelled, done.Status);
    }

    [Fact]
    public void TransferredIsNotOpen()
    {
        Assert.False(new ReferralCase { Status = CaseStatus.Transferred }.IsOpen);
    }
}