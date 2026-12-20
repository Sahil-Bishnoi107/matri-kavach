using MatriKavach.Api.Dtos;
using MatriKavach.Api.Services;
using Microsoft.AspNetCore.Mvc;

namespace MatriKavach.Api.Controllers;

[ApiController]
[Route("api/calls")]
public class CallsController(CallService calls, PartyDirectory parties) : ControllerBase
{
    [HttpGet("parties")]
    public async Task<IActionResult> Parties() => Ok(await parties.All());

    [HttpGet]
    public async Task<IActionResult> History([FromQuery] string party) => Ok(await calls.History(party));

    [HttpGet("{id:int}")]
    public async Task<IActionResult> Get(int id, [FromQuery] string party)
    {
        var call = await calls.Get(party, id);
        if (call == null) return NotFound();
        return Ok(call);
    }

    [HttpPost]
    public async Task<IActionResult> Start(StartCallRequest req) => ToResult(await calls.Start(req.From, req.To, req.CaseId));

    [HttpPost("{id:int}/accept")]
    public async Task<IActionResult> Accept(int id, CallPartyRequest req) => ToResult(await calls.Accept(req.Party, id));

    [HttpPost("{id:int}/decline")]
    public async Task<IActionResult> Decline(int id, CallPartyRequest req) => ToResult(await calls.Decline(req.Party, id));

    [HttpPost("{id:int}/end")]
    public async Task<IActionResult> End(int id, CallPartyRequest req) => ToResult(await calls.End(req.Party, id));

    [HttpPost("end-stale")]
    public async Task<IActionResult> EndStale(CallPartyRequest req) => Ok(new { ended = await calls.EndStale(req.Party) });

    private IActionResult ToResult<T>((T? res, CallError err) r) => r.err switch
    {
        CallError.NotFound => NotFound(),
        CallError.Busy => Conflict(new { error = "Already on another call" }),
        CallError.Offline => StatusCode(409, new { error = "Not reachable right now: their app is not open" }),
        CallError.NotSetUp => StatusCode(503, new { error = "Calling is not set up on the server (Agora:AppId is missing)" }),
        CallError.Invalid => BadRequest(new { error = "Invalid call request" }),
        _ => Ok(r.res),
    };
}
