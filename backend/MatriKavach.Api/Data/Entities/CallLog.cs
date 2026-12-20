namespace MatriKavach.Api.Data.Entities;

public static class CallStatus
{
    public const string Ringing = "ringing";
    public const string Accepted = "accepted";
    public const string Declined = "declined";
    public const string Missed = "missed";
    public const string Cancelled = "cancelled";
    public const string Ended = "ended";
}

// who can call: "nurse", "driver", "labour:<facilityId>". There is no login, each phone says which one it is when it connects.
public class CallLog
{
    public int Id { get; set; }
    public string CallerParty { get; set; } = "";
    public string CallerName { get; set; } = "";
    public string CalleeParty { get; set; } = "";
    public string CalleeName { get; set; } = "";
    public string? CaseId { get; set; }
    public string Status { get; set; } = CallStatus.Ringing;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? AnsweredAt { get; set; }
    public DateTime? EndedAt { get; set; }

    public string Channel => $"call_{Id}";
}
