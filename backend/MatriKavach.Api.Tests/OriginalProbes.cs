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

public class OriginalProbes
{
    static async Task<AppDbContext> NewDb()
    {
        var db = new AppDbContext(new DbContextOptionsBuilder<AppDbContext>().UseInMemoryDatabase(Guid.NewGuid().ToString()).Options);
        await SeedData.Apply(db);
        return db;
    }

    static CreateCaseRequest Pph() => new("pph", new PatientDto("Lakshmi Devi", 24, "B+", "90000 00010", true));

    static int IdOf(CaseDto c) => Mappers.ParseCode(c.Id)!.Value;

    [Fact] public async Task AmbulanceOverlap(){
      var db=await NewDb(); var s=new ReferralService(db);
      List<string?> ids=[];
      for(int i=0;i<3;i++){var c=await s.Send(IdOf((await s.Create(Pph()))!)); ids.Add(c!.AmbulanceId);}
      Assert.True(ids[2]==null || !ids.Take(2).Contains(ids[2]),string.Join(",",ids));}
    [Fact] public async Task ChangedBeforeSend(){
      var db=await NewDb();var s=new ReferralService(db);var id=IdOf((await s.Create(Pph()))!);
      await new DistrictService(db).SetFull("dh_devgarh",true);
      Assert.NotEqual("dh_devgarh",(await s.Send(id))!.PrimaryId);}
    [Fact] public async Task ChangedBackup(){
      var db=await NewDb();var s=new ReferralService(db);var id=IdOf((await s.Create(Pph()))!);
      await s.Send(id);await s.Reply(id,new("sdh_kheri",1,null));await new DistrictService(db).SetFull("sdh_kheri",true);
      Assert.NotEqual("sdh_kheri",(await s.Reply(id,new("dh_devgarh",3,null)))!.ConfirmedId);}
    [Fact] public async Task UnknownStock(){
      var db=await NewDb();var s=new ReferralService(db);var dh=db.Checkins.Single(x=>x.FacilityId=="dh_devgarh");
      dh.BloodUnitsJson="{}";await db.SaveChangesAsync();
      Assert.NotEqual("dh_devgarh",(await s.Create(Pph()))!.Proposal!.Proposed?.FacilityId);}
    [Fact] public async Task NoCheckin(){
      var db=await NewDb();db.Checkins.RemoveRange(db.Checkins);await db.SaveChangesAsync();
      var s=new ReferralService(db,new Microsoft.Extensions.Configuration.ConfigurationBuilder().Build());
      Assert.Null((await s.Create(Pph()))!.Proposal!.Proposed);}
    [Fact] public async Task PrimaryDelay(){
      var db=await NewDb();var s=new ReferralService(db);var id=IdOf((await s.Create(Pph()))!);
      await s.Send(id);await s.Reply(id,new("sdh_kheri",1,null));
      Assert.Null((await s.Reply(id,new("dh_devgarh",2,90)))!.ConfirmedId);}
}
