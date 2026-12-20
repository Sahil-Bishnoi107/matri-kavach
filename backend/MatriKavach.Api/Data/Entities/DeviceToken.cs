namespace MatriKavach.Api.Data.Entities;

// a phone's push address and which party ("nurse", "driver", "labour:<facilityId>") it is currently signed in as
public class DeviceToken
{
    public int Id { get; set; }
    public string Party { get; set; } = "";
    public string Token { get; set; } = "";
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;
}
