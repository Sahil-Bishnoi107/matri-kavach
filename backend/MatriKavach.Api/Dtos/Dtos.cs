namespace MatriKavach.Api.Dtos;

public record FacilityDto(string Id, string Name, string ShortName, string Kind, double Km, double Lat, double Lng, string InCharge, string Phone);
public record PhcDto(string Id, string Name, double Lat, double Lng, string Nurse, string Phone);
public record AmbulanceDto(string Id, string Name, string DriverPhone, string EmtPhone);
public record PatientDto(string Name, int? Age, string? BloodGroup, string FamilyPhone, bool? FamilyTold);

public record CheckinDto(string FacilityId, Dictionary<string, bool?> Items, int NursesOnDuty, Dictionary<string, int> BloodUnits, DateTime Time, string By, string Source);
public record SaveCheckinRequest(string FacilityId, Dictionary<string, bool?> Items, int NursesOnDuty, Dictionary<string, int> BloodUnits, string By, string Source);
public record SetFullRequest(bool IsFull);

public record DistrictDto(string Name, PhcDto Phc, PatientDto Mother, List<FacilityDto> Facilities, List<AmbulanceDto> Ambulances, List<CheckinDto> Checkins, Dictionary<string, DateTime> FullAt, DateTime ServerNow, string? AlwaysReady);

public record FacilityStatusDto(string FacilityId, string Status, List<string> Missing, int Eta, CheckinDto? Checkin);
public record ProposalDto(bool Routed, FacilityStatusDto? Proposed, FacilityStatusDto? Backup, List<FacilityStatusDto> Skipped, FacilityStatusDto? Fallback);
public record CaseEventDto(DateTime Time, string Actor, string Type, string Text);

public record CaseDto(
    string Id, string EmergencyId, PatientDto Patient, string Status, ProposalDto? Proposal, List<string> Changed, List<string> Tried,
    string? PrimaryId, string? BackupId, bool BackupHeld, int? BackupMinutes, string? ConfirmedId, int? ReadyInMin, DateTime? Deadline, string Stage,
    string? AmbulanceId, bool Rerouted, DateTime? SentAt, DateTime? ConfirmedAt, string? ReadyOnArrival, string? Outcome, string? Feedback, List<CaseEventDto> Events);
public record CasesDto(DateTime ServerNow, List<CaseDto> Cases);

public record CreateCaseRequest(string EmergencyId, PatientDto Patient);
public record HospitalReplyRequest(string FacilityId, int Reply, int? Minutes);
public record CloseCaseRequest(int Arrival, bool? EverythingReady, string? MissingItem, string? Outcome);
public record FeedbackRequest(string Answer);
public record ChooseRequest(string FacilityId);
