namespace MatriKavach.Api.Data.Entities;

// every check-in a labour room saves, kept for the district report (the Checkins table only holds the latest one)
public class CheckinHistory
{
    public int Id { get; set; }
    public string FacilityId { get; set; } = "";
    public string ItemsJson { get; set; } = "{}";
    public string BloodUnitsJson { get; set; } = "{}";
    public int NursesOnDuty { get; set; }
    public DateTime Time { get; set; }
    public string Source { get; set; } = "manual";
}

// every FULL and every "taking mothers again" press, so a month of FULL periods can be rebuilt
public class CapacityEvent
{
    public int Id { get; set; }
    public string FacilityId { get; set; } = "";
    public bool IsFull { get; set; }
    public DateTime At { get; set; }
}