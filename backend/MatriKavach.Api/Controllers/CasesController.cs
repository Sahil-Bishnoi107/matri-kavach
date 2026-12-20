using Microsoft.EntityFrameworkCore;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using MatriKavach.Api.Services;
using Microsoft.AspNetCore.Mvc;

namespace MatriKavach.Api.Controllers;

[ApiController]
[Route("api/cases")]
public class CasesController(ReferralService referrals, IConfiguration config) : ControllerBase
{
    [HttpGet]
    public async Task<IActionResult> List() => Ok(await referrals.List());

    [HttpGet("{code}")]
    public async Task<IActionResult> Get(string code) => await Run(code, referrals.Get);

    [HttpPost]
    public async Task<IActionResult> Create(CreateCaseRequest req)
    {
        if (Checklists.Emergency(req.EmergencyId) == null) return BadRequest(new { error = "Unknown emergency" });
        if (req.Patient.BloodGroup != null && !Checklists.BloodGroups.Contains(req.Patient.BloodGroup)) return BadRequest(new { error = "Unknown blood group" });
        if (string.IsNullOrWhiteSpace(req.Patient.Name)) return BadRequest(new { error = "Patient name is required" });
        var res = await referrals.Create(req);
        return res == null ? BadRequest() : Ok(res);
    }

    [HttpPost("{code}/change")]
    public async Task<IActionResult> Change(string code) => await Run(code, referrals.Change);

    [HttpPost("{code}/send")]
    public async Task<IActionResult> Send(string code) => await Run(code, referrals.Send);

    [HttpPost("{code}/reply")]
    public async Task<IActionResult> Reply(string code, HospitalReplyRequest req)
    {
        if (req.Reply < 1 || req.Reply > 3) return BadRequest(new { error = "Reply must be 1, 2 or 3" });
        if (!ReferralService.ValidReply(req.Reply, req.Minutes)) return BadRequest(new { code = "INVALID_READY_MINUTES", field = "minutes", min = 1, max = ReferralService.MaxReadyIn, error = $"Ready in needs minutes from 1 to {ReferralService.MaxReadyIn}" });
        return await Run(code, id => referrals.Reply(id, req));
    }

    // the nurse picks when the first choice is slower than the held backup
    [HttpPost("{code}/choose")]
    public async Task<IActionResult> Choose(string code, ChooseRequest req) => await Run(code, id => referrals.Choose(id, req.FacilityId));

    [HttpPost("{code}/cancel")]
    public async Task<IActionResult> Cancel(string code)
    {
        var id = Mappers.ParseCode(code);
        if (id == null) return NotFound();
        var res = await referrals.Cancel(id.Value);
        if (res == null) return NotFound();
        // a refused cancel is never a silent 200: the phone must say it did not happen
        if (res.Status != MatriKavach.Api.Data.Entities.CaseStatus.Cancelled) return Conflict(new { code = "CANNOT_CANCEL", status = res.Status, error = "This referral can no longer be cancelled" });
        return Ok(res);
    }

    // deletes every case (test data). Needs the X-Admin-Key header to match Auth:AdminKey
    [HttpPost("clear")]
    public async Task<IActionResult> Clear([FromHeader(Name = "X-Admin-Key")] string? key)
    {
        string? adminKey = config["Auth:AdminKey"];
        if (string.IsNullOrWhiteSpace(adminKey) || key != adminKey) return StatusCode(403, new { error = "Admin key missing or wrong" });
        return Ok(new { deleted = await referrals.ClearAll() });
    }

    [HttpPost("{code}/team")]
    public async Task<IActionResult> Team(string code) => await Run(code, referrals.TeamReady);

    [HttpPost("{code}/close")]
    public async Task<IActionResult> Close(string code, CloseCaseRequest req)
    {
        if (req.Arrival < 1 || req.Arrival > 3) return BadRequest(new { error = "Arrival must be 1, 2 or 3" });
        return await Run(code, id => referrals.Close(id, req));
    }

    [HttpPost("{code}/discharge")]
    public async Task<IActionResult> Discharge(string code) => await Run(code, referrals.Discharge);

    [HttpPost("{code}/feedback")]
    public async Task<IActionResult> Feedback(string code, FeedbackRequest req) => await Run(code, id => referrals.Feedback(id, req.Answer));

    async Task<IActionResult> Run(string code, Func<int, Task<CaseDto?>> action)
    {
        var id = Mappers.ParseCode(code);
        if (id == null) return NotFound();
        try
        {
            var res = await action(id.Value);
            return res == null ? NotFound() : Ok(res);
        }
        // the hospital kept changing (FULL) while the server decided: nothing was saved, the phone reloads the case
        catch (DbUpdateConcurrencyException)
        {
            return Conflict(new { code = "FACILITY_CHANGED", error = "The hospital changed while this was saved. Nothing was saved; reload the case." });
        }
        // another write held the case or hospital longer than the lock budget: nothing was saved, safe to try again
        catch (Exception ex) when (ex.GetBaseException() is Npgsql.PostgresException { SqlState: "55P03" })
        {
            Response.Headers.RetryAfter = "2";
            return StatusCode(503, new { code = "BUSY_RETRY", error = "The server was busy with this case. Nothing was saved; try again." });
        }
    }
}
