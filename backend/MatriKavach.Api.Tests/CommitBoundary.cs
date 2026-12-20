using MatriKavach.Api.Data;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Services;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Diagnostics;
using System.Data.Common;
using Npgsql;
using Xunit;

namespace MatriKavach.Api.Tests;

public class CommitBoundary : DbTransactionInterceptor
{
    Func<Task>? beforeCommit;
    public override async ValueTask<InterceptionResult> TransactionCommittingAsync(
        DbTransaction transaction, TransactionEventData eventData, InterceptionResult result,
        CancellationToken cancellationToken = default)
    {
        var action = beforeCommit;
        beforeCommit = null;
        if (action != null) await action();
        return result;
    }

    [PgTheory]
    [InlineData("reply")]
    [InlineData("choose")]
    [InlineData("retry")]
    [InlineData("timeout")]
    public async Task FullCannotOvertake(string path)
    {
        Assert.Equal("127.0.0.1", Environment.GetEnvironmentVariable("PGHOST"));
        var cs = $"Host=127.0.0.1;Port={PgFactAttribute.Port};Username=mk;Database=boundary_{path};Command Timeout=8";
        var opts = new DbContextOptionsBuilder<AppDbContext>().UseNpgsql(cs, pg => {
            if (path == "retry") pg.EnableRetryOnFailure(3);
        }).AddInterceptors(this).Options;
        using var a = new AppDbContext(opts);
        using var b = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseNpgsql(cs).Options);
        await a.Database.MigrateAsync();
        await SeedData.Apply(a);
        var s = new ReferralService(a);
        var created = await s.Create(new CreateCaseRequest("pph",new PatientDto("Test",24,"B+","0000000000",true)));
        var id = Mappers.ParseCode(created!.Id)!.Value;
        Assert.Equal("dh_devgarh",(await s.Send(id))!.PrimaryId);
        var target = "dh_devgarh";
        if (path is "choose" or "timeout")
        {
            target = "sdh_kheri";
            await s.Reply(id,new(target,1,null));
            if (path == "choose")
                Assert.Equal("choose",(await s.Reply(id,new("dh_devgarh",2,90)))!.Stage);
            else {
                var row = await a.Cases.SingleAsync();
                row.Stage = "call";
                row.Deadline = DateTime.UtcNow.AddSeconds(-1);
                await a.SaveChangesAsync();
            }
        }
        bool blocked = false, attempted = false;
        await b.Database.OpenConnectionAsync();
        await b.Database.ExecuteSqlRawAsync("SET lock_timeout = '400ms'");
        beforeCommit = async () => {
            attempted = true;
            try { await new DistrictService(b).SetFull(target,true); }
            catch (Exception ex) when (ex.GetBaseException() is PostgresException {SqlState:"55P03"})
            { blocked = true; }
        };
        if (path == "choose") await s.Choose(id,target);
        else if (path == "timeout") await s.ProcessTimeouts();
        else await s.Reply(id,new(target,1,null));
        Assert.True(attempted,"Commit boundary was never reached");
        a.ChangeTracker.Clear();
        Assert.True(blocked,"FULL committed before confirmation commit");
        Assert.Equal(target,(await a.Cases.SingleAsync()).ConfirmedId);
        b.ChangeTracker.Clear();
        await new DistrictService(b).SetFull(target,true);
        Assert.NotNull((await a.Facilities.SingleAsync(x=>x.Id==target)).FullAt);
    }
}
