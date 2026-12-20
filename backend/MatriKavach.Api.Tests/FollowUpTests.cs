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

public class FollowUpTests
{
    static async Task<AppDbContext> NewDb()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        return db;
    }

    static CreateCaseRequest Pph() => new("pph", new PatientDto("Lakshmi Devi", 24, "B+", "90000 00010", true));

    static int IdOf(CaseDto c) => Mappers.ParseCode(c.Id)!.Value;

    [Fact] public async Task FullBeforeReply(){
      var db=await NewDb();var s=new ReferralService(db);var id=IdOf((await s.Create(Pph()))!);await s.Send(id);
      await new DistrictService(db).SetFull("dh_devgarh",true);
      var c=(await s.Reply(id,new("dh_devgarh",1,null)))!;
      Assert.Null(c.ConfirmedId);
    }
    static async Task<int> StartChoice(ReferralService s){
      var id=IdOf((await s.Create(Pph()))!);await s.Send(id);
      await s.Reply(id,new("sdh_kheri",1,null));
      var c=await s.Reply(id,new("dh_devgarh",2,90));
      Assert.Equal("choose",c!.Stage);return id;
    }
    [Fact] public async Task FullBeforeBackupDeclines(){
      var db=await NewDb();var s=new ReferralService(db);var id=await StartChoice(s);
      await new DistrictService(db).SetFull("dh_devgarh",true);
      var c=(await s.Reply(id,new("sdh_kheri",3,null)))!;
      Assert.Null(c.ConfirmedId);
    }
    [Fact] public async Task BothFull(){
      var db=await NewDb();var s=new ReferralService(db);var id=await StartChoice(s);
      var d=new DistrictService(db);await d.SetFull("dh_devgarh",true);await d.SetFull("sdh_kheri",true);
      await s.Choose(id,"sdh_kheri");var c=(await s.Choose(id,"dh_devgarh"))!;
      Assert.False(c.Stage=="choose" && c.BackupId==null && c.Deadline==null);
    }
    [Fact] public async Task MissingMinutes(){
      var db=await NewDb();var s=new ReferralService(db);var id=IdOf((await s.Create(Pph()))!);await s.Send(id);
      var c=await s.Reply(id,new("dh_devgarh",2,null));Assert.Null(c?.ConfirmedId);
    }
    sealed class Gate : Microsoft.EntityFrameworkCore.Diagnostics.SaveChangesInterceptor {
      public Func<Task>? Before;
      public override async ValueTask<Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int>> SavingChangesAsync(Microsoft.EntityFrameworkCore.Diagnostics.DbContextEventData eventData,Microsoft.EntityFrameworkCore.Diagnostics.InterceptionResult<int> result,CancellationToken cancellationToken=default){
        var f=Before;Before=null;if(f!=null)await f();return result;
      }
    }
    [Fact] public async Task ConcurrentAmbulance(){
      var gate=new Gate();
      var o=new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).AddInterceptors(gate).Options;
      var a=new AppDbContext(o);var b=new AppDbContext(o);await SeedData.Apply(a);
      var s=new ReferralService(a);var t=new ReferralService(b);
      var id=IdOf((await s.Create(Pph()))!);var j=IdOf((await s.Create(Pph()))!);
      CaseDto? other=null;gate.Before=async()=>{other=await t.Send(j);};
      var c=(await s.Send(id))!;Assert.NotNull(other!.AmbulanceId);Assert.NotEqual(other.AmbulanceId,c.AmbulanceId);
    }
}
