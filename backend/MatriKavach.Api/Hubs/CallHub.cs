using MatriKavach.Api.Services;
using Microsoft.AspNetCore.SignalR;

namespace MatriKavach.Api.Hubs;

public static class HubEvents
{
    public const string IncomingCall = "IncomingCall";
    public const string CallAccepted = "CallAccepted";
    public const string CallDeclined = "CallDeclined";
    public const string CallEnded = "CallEnded";
}

// a phone connects with ?party=nurse | driver | labour:<facilityId> and joins the group of that name
public class CallHub(PresenceTracker presence, PartyDirectory parties) : Hub
{
    public override async Task OnConnectedAsync()
    {
        string? party = Context.GetHttpContext()?.Request.Query["party"];
        if (party == null || !await parties.Exists(party))
        {
            Context.Abort();
            return;
        }
        Context.Items["party"] = party;
        await Groups.AddToGroupAsync(Context.ConnectionId, party);
        presence.Connected(party);
        await base.OnConnectedAsync();
    }

    public override async Task OnDisconnectedAsync(Exception? exception)
    {
        if (Context.Items["party"] is string party) presence.Disconnected(party);
        await base.OnDisconnectedAsync(exception);
    }
}
