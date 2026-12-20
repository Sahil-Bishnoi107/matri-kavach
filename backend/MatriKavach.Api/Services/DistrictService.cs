using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

public class DistrictService(AppDbContext db, IConfiguration? config = null)
{
    public async Task<DistrictDto> Get()
    {
        var phc = await db.Phcs.AsNoTracking().FirstAsync();
        var facilities = await db.Facilities.AsNoTracking().OrderBy(f => f.Km).ToListAsync();
        var ambulances = await db.Ambulances.AsNoTracking().OrderBy(a => a.Id).ToListAsync();
        var checkins = SeedData.WithAlwaysReady(await db.Checkins.AsNoTracking().ToListAsync(), facilities, config);
        var fullAt = facilities.Where(f => f.FullAt != null).ToDictionary(f => f.Id, f => f.FullAt!.Value);
        return new DistrictDto(SeedData.DistrictName, phc.ToDto(), SeedData.Mother, facilities.Select(f => f.ToDto()).ToList(), ambulances.Select(a => a.ToDto()).ToList(),
            checkins.Select(c => c.ToDto()).ToList(), fullAt, DateTime.UtcNow, SeedData.AlwaysReadyId(config));
    }

    public async Task<DistrictDto?> SaveCheckin(SaveCheckinRequest req)
    {
        if (!await db.Facilities.AnyAsync(f => f.Id == req.FacilityId)) return null;
        var c = await db.Checkins.FirstOrDefaultAsync(x => x.FacilityId == req.FacilityId);
        if (c == null)
        {
            c = new Checkin { FacilityId = req.FacilityId };
            db.Checkins.Add(c);
        }
        c.Items = req.Items;
        c.NursesOnDuty = Math.Clamp(req.NursesOnDuty, 0, 99);
        c.BloodUnits = req.BloodUnits.Where(u => Checklists.BloodGroups.Contains(u.Key)).ToDictionary(u => u.Key, u => Math.Clamp(u.Value, 0, 999));
        c.Time = DateTime.UtcNow;
        c.By = req.By;
        c.Source = req.Source == "voice" ? "voice" : "manual";
        db.CheckinHistory.Add(new CheckinHistory { FacilityId = c.FacilityId, ItemsJson = c.ItemsJson, BloodUnitsJson = c.BloodUnitsJson, NursesOnDuty = c.NursesOnDuty, Time = c.Time, Source = c.Source });
        await db.SaveChangesAsync();
        return await Get();
    }

    public async Task<DistrictDto?> SetFull(string facilityId, bool isFull)
    {
        var f = await db.Facilities.FindAsync(facilityId);
        if (f == null) return null;
        f.FullAt = isFull ? DateTime.UtcNow : null;
        db.CapacityEvents.Add(new CapacityEvent { FacilityId = facilityId, IsFull = isFull, At = DateTime.UtcNow });
        await db.SaveChangesAsync();
        return await Get();
    }

    public async Task<DistrictDto> Reseed()
    {
        await SeedData.Reseed(db);
        return await Get();
    }
}
