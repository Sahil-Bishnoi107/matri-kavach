using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Hubs;
using Microsoft.AspNetCore.SignalR;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

public enum CallError { None, NotFound, Busy, Offline, Invalid, NotSetUp }

public class CallService(AppDbContext db, PresenceTracker presence, PartyDirectory parties, IHubContext<CallHub> hub, AgoraTokenService agora, PushService push)
{
    public static readonly TimeSpan RingTimeout = TimeSpan.FromSeconds(40);

    // the Agora uid of each side is fixed: 1 = the one who called, 2 = the one who answered
    const int CallerUid = 1;
    const int CalleeUid = 2;

    public async Task<(CallJoinDto? res, CallError err)> Start(string from, string to, string? caseId)
    {
        if (from == to) return (null, CallError.Invalid);
        string? fromName = await parties.NameOf(from);
        string? toName = await parties.NameOf(to);
        if (fromName == null || toName == null) return (null, CallError.NotFound);
        if (agora.AppId.Length == 0) return (null, CallError.NotSetUp);
        // with push on, a phone whose app is closed can still be rung
        if (!presence.IsOnline(to) && !await CanBePushed(to)) return (null, CallError.Offline);
        if (await IsBusy(from) || await IsBusy(to)) return (null, CallError.Busy);

        var call = new CallLog { CallerParty = from, CallerName = fromName, CalleeParty = to, CalleeName = toName, CaseId = caseId };
        db.CallLogs.Add(call);
        await db.SaveChangesAsync();
        var dto = call.ToDto();
        await hub.Clients.Group(to).SendAsync(HubEvents.IncomingCall, dto);
        await push.SendData(to, new Dictionary<string, string> { ["type"] = "incoming_call", ["callId"] = call.Id.ToString(), ["callerName"] = fromName, ["party"] = to }, RingTimeout);
        return (Join(call, dto, CallerUid), CallError.None);
    }

    public async Task<(CallJoinDto? res, CallError err)> Accept(string party, int callId)
    {
        var call = await db.CallLogs.FindAsync(callId);
        if (call == null || call.CalleeParty != party) return (null, CallError.NotFound);
        if (call.Status != CallStatus.Ringing) return (null, CallError.Invalid);

        call.Status = CallStatus.Accepted;
        call.AnsweredAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
        var dto = call.ToDto();
        await hub.Clients.Group(call.CallerParty).SendAsync(HubEvents.CallAccepted, dto);
        return (Join(call, dto, CalleeUid), CallError.None);
    }

    public async Task<(CallDto? res, CallError err)> Decline(string party, int callId)
    {
        var call = await db.CallLogs.FindAsync(callId);
        if (call == null || call.CalleeParty != party) return (null, CallError.NotFound);
        if (call.Status != CallStatus.Ringing) return (call.ToDto(), CallError.None);

        await Finish(call, CallStatus.Declined);
        var dto = call.ToDto();
        await hub.Clients.Group(call.CallerParty).SendAsync(HubEvents.CallDeclined, dto);
        await PushCallEnded(call);
        return (dto, CallError.None);
    }

    // hang up (either side) or cancel while still ringing (caller)
    public async Task<(CallDto? res, CallError err)> End(string party, int callId)
    {
        var call = await db.CallLogs.FindAsync(callId);
        if (call == null || (call.CallerParty != party && call.CalleeParty != party)) return (null, CallError.NotFound);
        if (call.Status == CallStatus.Ringing && call.CalleeParty == party) return await Decline(party, callId);
        if (call.Status != CallStatus.Ringing && call.Status != CallStatus.Accepted) return (call.ToDto(), CallError.None);

        bool wasRinging = call.Status == CallStatus.Ringing;
        await Finish(call, wasRinging ? CallStatus.Cancelled : CallStatus.Ended);
        var dto = call.ToDto();
        string other = call.CallerParty == party ? call.CalleeParty : call.CallerParty;
        await hub.Clients.Group(other).SendAsync(HubEvents.CallEnded, dto);
        if (wasRinging) await PushCallEnded(call);
        return (dto, CallError.None);
    }

    public async Task<CallDto?> Get(string party, int callId)
    {
        var call = await db.CallLogs.AsNoTracking().FirstOrDefaultAsync(c => c.Id == callId);
        if (call == null || (call.CallerParty != party && call.CalleeParty != party)) return null;
        return call.ToDto();
    }

    public async Task<List<CallDto>> History(string party)
    {
        var calls = await db.CallLogs.AsNoTracking().Where(c => c.CallerParty == party || c.CalleeParty == party)
            .OrderByDescending(c => c.Id).Take(50).ToListAsync();
        return calls.Select(c => c.ToDto()).ToList();
    }

    // called by MissedCallWorker
    public async Task MarkMissedCalls()
    {
        var cutoff = DateTime.UtcNow - RingTimeout;
        var calls = await db.CallLogs.Where(c => c.Status == CallStatus.Ringing && c.CreatedAt < cutoff).ToListAsync();
        foreach (var call in calls)
        {
            await Finish(call, CallStatus.Missed);
            await hub.Clients.Groups(call.CallerParty, call.CalleeParty).SendAsync(HubEvents.CallEnded, call.ToDto());
            await PushCallEnded(call);
        }
    }

    // app start: close calls this party left open (app crashed / was killed mid-call)
    // ringing calls *to* this party are kept, the app may have been opened to answer one
    public async Task<int> EndStale(string party)
    {
        var answeredCutoff = DateTime.UtcNow.AddSeconds(-15); // don't race a call being accepted right now
        var calls = await db.CallLogs
            .Where(c => (c.Status == CallStatus.Accepted && (c.CallerParty == party || c.CalleeParty == party) && c.AnsweredAt < answeredCutoff)
                     || (c.Status == CallStatus.Ringing && c.CallerParty == party))
            .ToListAsync();
        foreach (var call in calls)
        {
            bool wasRinging = call.Status == CallStatus.Ringing;
            await Finish(call, wasRinging ? CallStatus.Cancelled : CallStatus.Ended);
            string other = call.CallerParty == party ? call.CalleeParty : call.CallerParty;
            await hub.Clients.Group(other).SendAsync(HubEvents.CallEnded, call.ToDto());
            if (wasRinging) await PushCallEnded(call);
        }
        return calls.Count;
    }

    private async Task<bool> CanBePushed(string party) => push.Enabled && await db.DeviceTokens.AnyAsync(d => d.Party == party);

    // lets the callee's phone dismiss its ringing screen when the app is closed
    private Task PushCallEnded(CallLog call) =>
        push.SendData(call.CalleeParty, new Dictionary<string, string> { ["type"] = "call_ended", ["callId"] = call.Id.ToString(), ["status"] = call.Status }, RingTimeout);

    private CallJoinDto Join(CallLog call, CallDto dto, int uid) => new(dto, agora.AppId, agora.BuildRtcToken(call.Channel, uid), uid);

    private async Task Finish(CallLog call, string status)
    {
        call.Status = status;
        call.EndedAt = DateTime.UtcNow;
        await db.SaveChangesAsync();
    }

    private async Task<bool> IsBusy(string party)
    {
        var ringingCutoff = DateTime.UtcNow - RingTimeout;
        var acceptedCutoff = DateTime.UtcNow.AddHours(-3);
        var calls = await db.CallLogs.AsNoTracking()
            .Where(c => (c.CallerParty == party || c.CalleeParty == party) &&
                ((c.Status == CallStatus.Ringing && c.CreatedAt > ringingCutoff) || (c.Status == CallStatus.Accepted && c.CreatedAt > acceptedCutoff)))
            .ToListAsync();
        // an accepted call only counts if both apps are still connected; a crashed app leaves it "accepted" forever otherwise
        return calls.Any(c => c.Status == CallStatus.Ringing || (presence.IsOnline(c.CallerParty) && presence.IsOnline(c.CalleeParty)));
    }
}
