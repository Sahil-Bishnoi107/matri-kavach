using System.Collections.Concurrent;

namespace MatriKavach.Api.Services;

// counts live SignalR connections per party ("nurse", "driver", "labour:<facilityId>"); a party can be open on several phones
public class PresenceTracker
{
    private readonly ConcurrentDictionary<string, int> _connections = new();

    public void Connected(string party) => _connections.AddOrUpdate(party, 1, (_, n) => n + 1);

    public void Disconnected(string party)
    {
        _connections.AddOrUpdate(party, 0, (_, n) => Math.Max(0, n - 1));
        if (_connections.TryGetValue(party, out var n) && n == 0) _connections.TryRemove(party, out _);
    }

    public bool IsOnline(string party) => _connections.ContainsKey(party);
}
