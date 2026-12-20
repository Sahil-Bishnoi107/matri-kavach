using System.Text.Json;

namespace MatriKavach.Api.Data.Entities;

public class Checkin
{
    public int Id { get; set; }
    public string FacilityId { get; set; } = "";
    public Facility Facility { get; set; } = null!;
    public string ItemsJson { get; set; } = "{}";
    public int NursesOnDuty { get; set; }
    public string BloodUnitsJson { get; set; } = "{}";
    public DateTime Time { get; set; } = DateTime.UtcNow;
    public string By { get; set; } = "";
    public string Source { get; set; } = "manual"; // seed | manual | voice

    // item id -> yes / no / not said (null)
    public Dictionary<string, bool?> Items
    {
        get => JsonSerializer.Deserialize<Dictionary<string, bool?>>(ItemsJson) ?? [];
        set => ItemsJson = JsonSerializer.Serialize(value);
    }

    public Dictionary<string, int> BloodUnits
    {
        get => JsonSerializer.Deserialize<Dictionary<string, int>>(BloodUnitsJson) ?? [];
        set => BloodUnitsJson = JsonSerializer.Serialize(value);
    }
}
