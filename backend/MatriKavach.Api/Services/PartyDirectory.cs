using MatriKavach.Api.Data;
using MatriKavach.Api.Dtos;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

// the people a phone can be: the nurse at the PHC, the 108 driver and the labour room of each facility
public class PartyDirectory(AppDbContext db, PresenceTracker presence, PushService push)
{
    public const string Nurse = "nurse";
    public const string Driver = "driver";
    public const string LabourPrefix = "labour:";

    public async Task<string?> NameOf(string party)
    {
        if (party == Nurse)
        {
            var phc = await db.Phcs.AsNoTracking().FirstOrDefaultAsync();
            return phc == null ? null : $"Sister {phc.Nurse}, {phc.Name}";
        }
        if (party == Driver) return "108 ambulance driver";
        if (party.StartsWith(LabourPrefix))
        {
            var f = await db.Facilities.AsNoTracking().FirstOrDefaultAsync(x => x.Id == party.Substring(LabourPrefix.Length));
            return f == null ? null : $"{f.Name} labour room";
        }
        return null;
    }

    public async Task<bool> Exists(string party) => await NameOf(party) != null;

    public async Task<List<PartyDto>> All()
    {
        var list = new List<PartyDto>();
        var withPhone = (await db.DeviceTokens.AsNoTracking().Select(d => d.Party).Distinct().ToListAsync()).ToHashSet();
        foreach (var key in new[] { Nurse, Driver })
            list.Add(new PartyDto(key, (await NameOf(key))!, presence.IsOnline(key) || (push.Enabled && withPhone.Contains(key))));
        foreach (var f in await db.Facilities.AsNoTracking().OrderBy(x => x.Km).ToListAsync())
        {
            string key = LabourPrefix + f.Id;
            list.Add(new PartyDto(key, $"{f.Name} labour room", presence.IsOnline(key) || (push.Enabled && withPhone.Contains(key))));
        }
        return list;
    }
}
