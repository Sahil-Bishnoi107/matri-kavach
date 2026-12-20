namespace MatriKavach.Api.Data.Entities;

public static class CaseStatus
{
    public const string Draft = "DRAFT";
    public const string Proposed = "PROPOSED";
    public const string Sent = "SENT";
    public const string Confirmed = "CONFIRMED";
    public const string TeamReady = "TEAM_READY";
    public const string Arrived = "ARRIVED";
    public const string Closed = "CLOSED";
    public const string Discharged = "DISCHARGED";
    public const string Escalated = "ESCALATED";
    public const string Transferred = "TRANSFERRED";
    public const string NotArrived = "NOT_ARRIVED";
    public const string Cancelled = "CANCELLED";
}

public class ReferralCase
{
    public int Id { get; set; }
    public string EmergencyId { get; set; } = "";

    public string PatientName { get; set; } = "";
    public int? PatientAge { get; set; }
    public string? PatientBloodGroup { get; set; }
    public string FamilyPhone { get; set; } = "";
    public bool? FamilyTold { get; set; }

    public string Status { get; set; } = CaseStatus.Draft;
    public string? ProposalJson { get; set; }
    public List<string> Changed { get; set; } = [];
    public List<string> Tried { get; set; } = [];
    public string? PrimaryId { get; set; }
    public string? BackupId { get; set; }
    public bool BackupHeld { get; set; }
    public int? BackupMinutes { get; set; }
    public string? ConfirmedId { get; set; }
    public int? ReadyInMin { get; set; }
    public DateTime? Deadline { get; set; }
    public string Stage { get; set; } = ""; // reply | call | choose | district | ""
    public string? AmbulanceId { get; set; }
    public bool Rerouted { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime? SentAt { get; set; }
    public DateTime? ConfirmedAt { get; set; }
    public string? ReadyOnArrival { get; set; }
    public string? Outcome { get; set; }
    public string? Feedback { get; set; }
    public List<CaseEventLog> Events { get; set; } = [];

    public string Code => $"MK-{1000 + Id}";
    public bool IsOpen => Status != CaseStatus.Closed && Status != CaseStatus.Discharged && Status != CaseStatus.NotArrived && Status != CaseStatus.Cancelled && Status != CaseStatus.Transferred;
    // the nurse can still call it off: nothing sent yet, or sent but no hospital has said yes
    public bool CanCancel => Status == CaseStatus.Draft || Status == CaseStatus.Proposed || Status == CaseStatus.Sent || Status == CaseStatus.Escalated;
    public bool IsWaiting => Status == CaseStatus.Sent || Status == CaseStatus.Escalated;

    // facilityId and reply make asks and replies countable for the district report, without reading the text
    public void Log(DateTime time, string actor, string type, string text, string? facilityId = null, int? reply = null)
    {
        Events.Add(new CaseEventLog { Time = time, Actor = actor, Type = type, Text = text, FacilityId = facilityId, Reply = reply });
    }
}

public class CaseEventLog
{
    public int Id { get; set; }
    public int ReferralCaseId { get; set; }
    public DateTime Time { get; set; }
    public string Actor { get; set; } = "";
    public string Type { get; set; } = "";
    public string Text { get; set; } = "";
    public string? FacilityId { get; set; } // the hospital asked (INCOMING, ESCALATED) or replying (REPLY)
    public int? Reply { get; set; } // 1 ready, 2 ready in, 3 not available
}
