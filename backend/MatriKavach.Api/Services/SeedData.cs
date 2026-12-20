using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

// The Devgarh district: hospitals, ambulances and tonight's first check-ins. Phone numbers are all in the 90000 series.
public static class SeedData
{
    public const string DistrictName = "Devgarh";
    public static readonly TimeSpan CheckinAge = TimeSpan.FromHours(2) + TimeSpan.FromMinutes(40);
    public static readonly PatientDto Mother = new("Lakshmi Devi", 24, "B+", "90000 00010", null);

    static readonly string[] AllItems = Checklists.ItemIds;

    static Checkin Seed(string facilityId, string[] notYes, int nurses, Dictionary<string, int> units, string by)
    {
        var items = new Dictionary<string, bool?>();
        foreach (var id in AllItems) items[id] = !notYes.Contains(id);
        return new Checkin { FacilityId = facilityId, Items = items, NursesOnDuty = nurses, BloodUnits = units, Time = DateTime.UtcNow - CheckinAge, By = by, Source = "seed" };
    }

    static List<Checkin> Checkins() =>
    [
        Seed("chc_sonpur", ["anaesthetist", "lab", "hdu", "newborn", "usg", "paed", "sncu"], 2, new() { ["O+"] = 2 }, "Duty nurse"),
        Seed("dh_devgarh", ["hdu"], 4, new() { ["A+"] = 4, ["B+"] = 6, ["O+"] = 5, ["AB+"] = 1, ["O-"] = 1 }, "Sister Anjali"),
        Seed("sdh_kheri", [], 3, new() { ["A+"] = 2, ["B+"] = 3, ["O+"] = 4, ["B-"] = 1, ["A-"] = 1 }, "Sister Rekha"),
        Seed("gmc_rajnagar", [], 8, Checklists.BloodGroups.ToDictionary(g => g, _ => 10), "Duty registrar"),
    ];

    // one hospital that is always checked in with everything, so a referral can be tested at any hour.
    // Set Testing:AlwaysReady (env Testing__AlwaysReady) to another facility id, or to "none" to turn it off.
    public static string? AlwaysReadyId(IConfiguration? config)
    {
        if (config == null) return null;
        string id = config["Testing:AlwaysReady"] ?? "sdh_kheri";
        return id == "none" || id == "" ? null : id;
    }

    // swaps in a check-in that is always 5 minutes old, with every item yes and 10 units of every blood group
    public static List<Checkin> WithAlwaysReady(List<Checkin> checkins, List<Facility> facilities, IConfiguration? config)
    {
        string? id = AlwaysReadyId(config);
        var f = facilities.FirstOrDefault(x => x.Id == id);
        if (f == null) return checkins;
        var items = new Dictionary<string, bool?>();
        foreach (var item in AllItems) items[item] = true;
        var always = new Checkin { FacilityId = f.Id, Items = items, NursesOnDuty = 4, BloodUnits = Checklists.BloodGroups.ToDictionary(g => g, _ => 10), Time = DateTime.UtcNow - TimeSpan.FromMinutes(5), By = f.InCharge, Source = "seed" };
        return [.. checkins.Where(c => c.FacilityId != f.Id), always];
    }

    public static async Task Apply(AppDbContext db, bool demoCheckins = true)
    {
        if (!await db.Facilities.AnyAsync())
        {
            db.Phcs.Add(new Phc { Id = "phc_rampur", Name = "PHC Rampur", Lat = 23.150, Lng = 85.296, Nurse = "Kavitha", Phone = "90000 00001" });
            db.Facilities.AddRange(
                new Facility { Id = "chc_sonpur", Name = "CHC Sonpur", ShortName = "CHC", Kind = "hospital", Km = 9, Lat = 23.195, Lng = 85.365, InCharge = "Duty nurse", Phone = "90000 00002" },
                new Facility { Id = "dh_devgarh", Name = "DH Devgarh", ShortName = "DH", Kind = "hospital", Km = 21, Lat = 23.087, Lng = 85.492, InCharge = "Sister Anjali", Phone = "90000 00003" },
                new Facility { Id = "sdh_kheri", Name = "SDH Kheri", ShortName = "SDH", Kind = "hospital", Km = 25, Lat = 23.357, Lng = 85.198, InCharge = "Sister Rekha", Phone = "90000 00004" },
                new Facility { Id = "gmc_rajnagar", Name = "GMC Rajnagar", ShortName = "GMC", Kind = "fallback", Km = 52, Lat = 23.294, Lng = 85.786, InCharge = "Duty registrar", Phone = "90000 00005" });
            db.Ambulances.AddRange(
                new Ambulance { Id = "amb_1", Name = "108 Ambulance 1", DriverPhone = "90000 00006", EmtPhone = "90000 00007" },
                new Ambulance { Id = "amb_2", Name = "108 Ambulance 2", DriverPhone = "90000 00008", EmtPhone = "90000 00009" });
            await db.SaveChangesAsync();
        }
        if (demoCheckins) await Reseed(db);
        else
        {
            // earlier runs may have left pre-filled check-ins behind: take them out so only real ones are shown
            db.Checkins.RemoveRange(await db.Checkins.Where(c => c.Source == "seed").ToListAsync());
            await db.SaveChangesAsync();
        }
    }

    // puts the four hospitals back on tonight's seed check-ins (a fresh time) and clears any FULL flag
    public static async Task Reseed(AppDbContext db)
    {
        var old = await db.Checkins.Where(c => c.Source == "seed").ToListAsync();
        db.Checkins.RemoveRange(old);
        await db.SaveChangesAsync();
        var existing = await db.Checkins.Select(c => c.FacilityId).ToListAsync();
        db.Checkins.AddRange(Checkins().Where(c => !existing.Contains(c.FacilityId)));
        foreach (var f in await db.Facilities.Where(f => f.FullAt != null).ToListAsync()) f.FullAt = null;
        await db.SaveChangesAsync();
    }
}
