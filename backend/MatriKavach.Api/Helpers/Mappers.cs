using System.Text.Json;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Services;

namespace MatriKavach.Api.Helpers;

public static class Mappers
{
    static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    public static FacilityDto ToDto(this Facility f) => new(f.Id, f.Name, f.ShortName, f.Kind, f.Km, f.Lat, f.Lng, f.InCharge, f.Phone);
    public static PhcDto ToDto(this Phc p) => new(p.Id, p.Name, p.Lat, p.Lng, p.Nurse, p.Phone);
    public static AmbulanceDto ToDto(this Ambulance a) => new(a.Id, a.Name, a.DriverPhone, a.EmtPhone);
    public static CheckinDto ToDto(this Checkin c) => new(c.FacilityId, c.Items, c.NursesOnDuty, c.BloodUnits, c.Time, c.By, c.Source);

    public static FacilityStatusDto ToDto(this FacilityStatus s) => new(s.Facility.Id, s.Status, s.Missing, s.Eta, s.Checkin?.ToDto());
    public static ProposalDto ToDto(this Proposal p) => new(p.Routed, p.Proposed?.ToDto(), p.Backup?.ToDto(), p.Skipped.Select(s => s.ToDto()).ToList(), p.Fallback?.ToDto());

    public static string ToJson(this ProposalDto p) => JsonSerializer.Serialize(p, Json);

    public static CaseDto ToDto(this ReferralCase c)
    {
        var proposal = c.ProposalJson == null ? null : JsonSerializer.Deserialize<ProposalDto>(c.ProposalJson, Json);
        var events = c.Events.OrderBy(e => e.Time).ThenBy(e => e.Id).Select(e => new CaseEventDto(e.Time, e.Actor, e.Type, e.Text)).ToList();
        return new CaseDto(
            c.Code, c.EmergencyId, new PatientDto(c.PatientName, c.PatientAge, c.PatientBloodGroup, c.FamilyPhone, c.FamilyTold), c.Status, proposal, c.Changed, c.Tried,
            c.PrimaryId, c.BackupId, c.BackupHeld, c.BackupMinutes, c.ConfirmedId, c.ReadyInMin, c.Deadline, c.Stage,
            c.AmbulanceId, c.Rerouted, c.SentAt, c.ConfirmedAt, c.ReadyOnArrival, c.Outcome, c.Feedback, events);
    }

    // "MK-1001" -> 1
    public static int? ParseCode(string code)
    {
        if (!code.StartsWith("MK-") || !int.TryParse(code[3..], out var n) || n <= 1000) return null;
        return n - 1000;
    }
}
