using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Controllers;

public record RegisterDeviceRequest(string Party, string Token);

[ApiController]
[Route("api/devices")]
public class DevicesController(AppDbContext db, PartyDirectory parties) : ControllerBase
{
    // a token belongs to one phone; registering again moves it to whichever party that phone is now
    [HttpPost]
    public async Task<IActionResult> Register(RegisterDeviceRequest req)
    {
        if (string.IsNullOrWhiteSpace(req.Token) || !await parties.Exists(req.Party)) return BadRequest();
        var device = await db.DeviceTokens.FirstOrDefaultAsync(d => d.Token == req.Token);
        if (device == null) db.DeviceTokens.Add(device = new DeviceToken { Token = req.Token });
        device.Party = req.Party;
        device.UpdatedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        return Ok();
    }
}
