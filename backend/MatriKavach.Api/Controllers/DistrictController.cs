using MatriKavach.Api.Dtos;
using MatriKavach.Api.Services;
using Microsoft.AspNetCore.Mvc;

namespace MatriKavach.Api.Controllers;

[ApiController]
[Route("api/district")]
public class DistrictController(DistrictService district) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> Get() => Ok(await district.Get());

    [HttpPost("checkins")]
    public async Task<IActionResult> SaveCheckin(SaveCheckinRequest req)
    {
        var res = await district.SaveCheckin(req);
        return res == null ? NotFound() : Ok(res);
    }

    [HttpPost("facilities/{id}/full")]
    public async Task<IActionResult> SetFull(string id, SetFullRequest req)
    {
        var res = await district.SetFull(id, req.IsFull);
        return res == null ? NotFound() : Ok(res);
    }

    // puts the four hospitals back on tonight's check-ins
    [HttpPost("reseed")]
    public async Task<IActionResult> Reseed() => Ok(await district.Reseed());
}
