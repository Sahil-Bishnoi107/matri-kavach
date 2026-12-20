using Microsoft.EntityFrameworkCore.Infrastructure;
using Microsoft.EntityFrameworkCore.Migrations;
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

public class Advanced
{
    static async Task<AppDbContext> NewDb()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        return db;
    }

    static CreateCaseRequest Pph() => new("pph", new PatientDto("Lakshmi Devi", 24, "B+", "90000 00010", true));

    static int IdOf(CaseDto c) => Mappers.ParseCode(c.Id)!.Value;

    sealed class Gate : Microsoft.EntityFrameworkCore.Diagnostics.SaveChangesInterceptor {
      public Func<Task>? Before;
      public override async ValueTask<Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int>> SavingChangesAsync(Microsoft.EntityFrameworkCore.Diagnostics.DbContextEventData eventData,Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int> result,CancellationToken cancellationToken=default){
        var f=Before;Before=null;if(f!=null)await f();return result;
      }
    }
    static async Task<(AppDbContext,AppDbContext,Gate)> Fixture(string name){
      var g=new Gate();
      var o=new DbContextOptionsBuilder<AppDbContext>().UseNpgsql($"Host={Environment.GetEnvironmentVariable("PGHOST")};Port={PgFactAttribute.Port};Username=mk;Database={name}").AddInterceptors(g).Options;
      var a=new AppDbContext(o);var b=new AppDbContext(o);await a.Database.MigrateAsync();await SeedData.Apply(a);return(a,b,g);
    }
    [PgFact] public async Task PgAmbulance(){
      var(a,b,g)=await Fixture("vehicles");var s=new ReferralService(a);var t=new ReferralService(b);
      var id=IdOf((await s.Create(Pph()))!);var j=IdOf((await s.Create(Pph()))!);
      CaseDto? other=null;g.Before=async()=>{other=await t.Send(j);};var c=(await s.Send(id))!;
      Assert.NotNull(other!.AmbulanceId);Assert.NotNull(c.AmbulanceId);Assert.NotEqual(other.AmbulanceId,c.AmbulanceId);
      a.ChangeTracker.Clear();Assert.Equal(2,await a.Cases.Select(x=>x.AmbulanceId).Distinct().CountAsync());
    }
    [PgFact] public async Task PgFullBetweenCheckAndCommit(){
      var(a,b,g)=await Fixture("hospital");var s=new ReferralService(a);var id=IdOf((await s.Create(Pph()))!);var sent=await s.Send(id);Assert.Equal("dh_devgarh",sent!.PrimaryId);
      g.Before=async()=>{await new DistrictService(b).SetFull("dh_devgarh",true);};
      await s.Reply(id,new("dh_devgarh",1,null));a.ChangeTracker.Clear();
      Assert.NotNull((await a.Facilities.SingleAsync(x=>x.Id=="dh_devgarh")).FullAt);
      Assert.Null((await a.Cases.SingleAsync()).ConfirmedId);
    }
    [Fact] public async Task LateFallbackYesAfterDecline(){
      var db=await NewDb();var s=new ReferralService(db);var d=new DistrictService(db);
      await d.SetFull("dh_devgarh",true);await d.SetFull("sdh_kheri",true);
      var id=IdOf((await s.Create(Pph()))!);var c=(await s.Send(id))!;Assert.Equal("ESCALATED",c.Status);
      var declined=(await s.Reply(id,new(c.PrimaryId!,3,null)))!;Assert.Equal("district",declined.Stage);
      var late=(await s.Reply(id,new(c.PrimaryId!,1,null)))!;Assert.Null(late.ConfirmedId);
    }
    [Fact] public async Task BackupChangesTime(){
      var db=await NewDb();var s=new ReferralService(db);var id=IdOf((await s.Create(Pph()))!);await s.Send(id);
      await s.Reply(id,new("sdh_kheri",1,null));var c=await s.Reply(id,new("dh_devgarh",2,90));Assert.Equal("choose",c!.Stage);
      var newer=await s.Reply(id,new("sdh_kheri",2,120));Assert.Equal(120,newer!.BackupMinutes);
    }
    [PgFact] public async Task UpgradeWithOldDuplicates(){
      var o=new DbContextOptionsBuilder<AppDbContext>().UseNpgsql($"Host={Environment.GetEnvironmentVariable("PGHOST")};Port={PgFactAttribute.Port};Username=mk;Database=upgradecheck").Options;
      using var db=new AppDbContext(o);
      await db.GetService<IMigrator>().MigrateAsync("20261220120649_Sessions");
      // Write only Sessions-era columns. The current service also writes newer event fields.
      await db.Database.ExecuteSqlRawAsync("""
          INSERT INTO "Cases" ("EmergencyId","PatientName","FamilyPhone","Status","Changed","Tried",
              "BackupHeld","Stage","Rerouted","CreatedAt","SentAt","AmbulanceId")
          SELECT 'pph','Synthetic','0000000000','SENT',ARRAY[]::text[],ARRAY[]::text[],
              false,'reply',false,t,t,'amb_1'
          FROM (VALUES (TIMESTAMPTZ '2026-11-01 12:00:00+00'),
                       (TIMESTAMPTZ '2026-11-01 11:00:00+00')) AS seed(t);
          """);
      Assert.Equal(2, await db.Database.SqlQueryRaw<int>(
          """SELECT count(*)::int AS "Value" FROM "Cases" WHERE "AmbulanceId"='amb_1'""").SingleAsync());
      await db.Database.MigrateAsync();
      var rows=await db.Cases.OrderBy(x=>x.SentAt).ToListAsync();
      Assert.Equal(2,rows.Count);
      Assert.Equal("amb_1",rows[0].AmbulanceId);
      Assert.Null(rows[1].AmbulanceId);
      var audit=await db.CaseEvents.SingleAsync(e=>e.Type=="AMBULANCE");
      Assert.Equal(rows[1].Id,audit.ReferralCaseId);
      Assert.Null(audit.FacilityId);
      Assert.Null(audit.Reply);
      rows[1].AmbulanceId="amb_2";await db.SaveChangesAsync();
      using var restart=new AppDbContext(o);await restart.Database.MigrateAsync();
      Assert.Contains("20261220150000_AmbulanceClaim",await restart.Database.GetAppliedMigrationsAsync());
      var n=await restart.Database.SqlQueryRaw<int>("SELECT count(*)::int AS \"Value\" FROM pg_indexes WHERE indexname='IX_Cases_AmbulanceId_Open'").SingleAsync();
      Assert.Equal(1,n);
      Assert.Contains("20261221090000_DistrictInsights",await restart.Database.GetAppliedMigrationsAsync());
      Assert.Equal(1,await restart.CaseEvents.CountAsync(e=>e.Type=="AMBULANCE"));
      var later=await restart.Cases.SingleAsync(x=>x.AmbulanceId=="amb_2");
      later.AmbulanceId="amb_1";
      var ex=await Assert.ThrowsAsync<DbUpdateException>(()=>restart.SaveChangesAsync());
      var pg=Assert.IsType<Npgsql.PostgresException>(ex.InnerException);
      Assert.Equal("23505",pg.SqlState);
      Assert.Equal("IX_Cases_AmbulanceId_Open",pg.ConstraintName);
    }
}

// Postgres checks need a disposable local server (see the retest README); without PGHOST they are skipped, never run against Neon
public sealed class PgFactAttribute : FactAttribute
{
    // PGPORT lets the throwaway server sit next to another local Postgres
    public static string Port => Environment.GetEnvironmentVariable("PGPORT") ?? "5432";
    public PgFactAttribute()
    {
        if (string.IsNullOrEmpty(Environment.GetEnvironmentVariable("PGHOST"))) Skip = "Set PGHOST to a disposable local Postgres to run this";
    }
}

public sealed class PgTheoryAttribute : TheoryAttribute
{
    public PgTheoryAttribute()
    {
        if (string.IsNullOrEmpty(Environment.GetEnvironmentVariable("PGHOST"))) Skip = "Set PGHOST to a disposable local Postgres to run this";
    }
}