using MatriKavach.Api.Data;
using MatriKavach.Api.Data.Entities;
using MatriKavach.Api.Dtos;
using MatriKavach.Api.Helpers;
using Microsoft.EntityFrameworkCore;

namespace MatriKavach.Api.Services;

// Every referral rule lives here, on the server, so all phones see the same case, timer and timeline.
public class ReferralService(AppDbContext db, IConfiguration? config = null)
{
    public static readonly TimeSpan ReplyWindow = TimeSpan.FromSeconds(120);
    public static readonly TimeSpan CallWait = TimeSpan.FromSeconds(60);

    class District
    {
        public Phc Phc = null!;
        public List<Facility> Facilities = [];
        public List<Ambulance> Ambulances = [];
        public Dictionary<string, Checkin> Checkins = [];
        public Dictionary<string, DateTime> FullAt = [];

        public string Name(string? id) => id == null ? "-" : Facilities.First(f => f.Id == id).Name;
        public Facility Facility(string id) => Facilities.First(f => f.Id == id);
    }

    async Task<District> Load()
    {
        var d = new District
        {
            Phc = await db.Phcs.AsNoTracking().FirstAsync(),
            Facilities = await db.Facilities.AsNoTracking().ToListAsync(),
            Ambulances = await db.Ambulances.AsNoTracking().OrderBy(a => a.Id).ToListAsync(),
        };
        d.Checkins = SeedData.WithAlwaysReady(await db.Checkins.AsNoTracking().ToListAsync(), d.Facilities, config).ToDictionary(c => c.FacilityId);
        d.FullAt = d.Facilities.Where(f => f.FullAt != null).ToDictionary(f => f.Id, f => f.FullAt!.Value);
        return d;
    }

    static HashSet<string> Excluded(ReferralCase c) => [.. c.Tried, .. c.Changed];

    static Proposal Propose(District d, ReferralCase c, EmergencyDef em, DateTime now)
        => RoutingEngine.Propose(d.Facilities, d.Checkins, d.FullAt, em, c.PatientBloodGroup, Excluded(c), now);

    static FacilityStatus? Next(District d, ReferralCase c, DateTime now)
        => RoutingEngine.Next(d.Facilities, d.Checkins, d.FullAt, Checklists.Emergency(c.EmergencyId)!, c.PatientBloodGroup, Excluded(c), now);

    IQueryable<ReferralCase> Cases() => db.Cases.Include(c => c.Events);

    // a hospital's state right now, for re-checking a proposal or a held backup before acting on it
    static FacilityStatus StatusOf(District d, ReferralCase c, string facilityId, DateTime now)
    {
        d.Checkins.TryGetValue(facilityId, out var ck);
        DateTime? full = d.FullAt.TryGetValue(facilityId, out var fa) ? fa : null;
        return RoutingEngine.Status(d.Facility(facilityId), ck, full, Checklists.Emergency(c.EmergencyId)!, c.PatientBloodGroup, now);
    }

    // minutes until she can be treated there: the drive, or the hospital's "ready in", whichever is longer
    static int TreatIn(District d, string facilityId, int? readyIn) => Math.Max(RoutingEngine.Eta(d.Facility(facilityId).Km), readyIn ?? 0);

    static bool SameTarget(ProposalDto a, ProposalDto b)
        => a.Proposed?.FacilityId == b.Proposed?.FacilityId && a.Backup?.FacilityId == b.Backup?.FacilityId && a.Fallback?.FacilityId == b.Fallback?.FacilityId;

    public async Task<CasesDto> List()
    {
        var cases = await Cases().AsNoTracking().OrderByDescending(c => c.Id).ToListAsync();
        return new CasesDto(DateTime.UtcNow, cases.Select(c => c.ToDto()).ToList());
    }

    public async Task<CaseDto?> Get(int id)
    {
        var c = await Cases().AsNoTracking().FirstOrDefaultAsync(x => x.Id == id);
        return c?.ToDto();
    }

    public async Task<CaseDto?> Create(CreateCaseRequest req)
    {
        var em = Checklists.Emergency(req.EmergencyId);
        if (em == null) return null;
        var d = await Load();
        var now = DateTime.UtcNow;
        var p = req.Patient;
        var c = new ReferralCase
        {
            EmergencyId = em.Id, PatientName = p.Name, PatientAge = p.Age, PatientBloodGroup = p.BloodGroup, FamilyPhone = p.FamilyPhone, FamilyTold = p.FamilyTold, CreatedAt = now,
        };
        db.Cases.Add(c);
        await db.SaveChangesAsync(); // gives the case its number
        c.Log(now, $"Nurse {d.Phc.Nurse}", "DRAFT", $"Emergency picked: {em.Label}. Blood group {p.BloodGroup ?? "unknown"}.");
        if (em.Routed)
        {
            var proposal = Propose(d, c, em, now);
            c.ProposalJson = proposal.ToDto().ToJson();
            c.Status = CaseStatus.Proposed;
            LogProposal(c, proposal, now);
        }
        else
        {
            c.Log(now, "System", "NOT_ROUTED", "Other emergency is never routed. Call the doctor now.");
        }
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    static void LogProposal(ReferralCase c, Proposal p, DateTime now)
    {
        var skipped = p.Skipped.Select(s => $"{s.Facility.Name}: {s.Reason(c.PatientBloodGroup)}").ToList();
        if (p.Proposed != null)
        {
            c.Log(now, "Engine", "PROPOSED", $"Proposed {p.Proposed.Facility.Name} ({p.Proposed.Eta} min){(p.Backup != null ? $", backup {p.Backup.Facility.Name}" : "")}.{(skipped.Count > 0 ? $" Skipped: {string.Join("; ", skipped)}." : "")}");
        }
        else if (p.Fallback != null)
        {
            c.Log(now, "Engine", "PROPOSED", $"Nobody ready. {p.Fallback.Facility.Name} proposed as fallback; it must confirm too.");
        }
    }

    public async Task<CaseDto?> Change(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        var current = c.ToDto().Proposal;
        if (current?.Proposed == null) return c.ToDto();
        var d = await Load();
        var now = DateTime.UtcNow;
        var rejected = current.Proposed.FacilityId;
        c.Changed = [.. c.Changed, rejected];
        c.Log(now, $"Nurse {d.Phc.Nurse}", "CHANGE", $"Nurse pressed CHANGE: {d.Name(rejected)} rejected.");
        var proposal = Propose(d, c, Checklists.Emergency(c.EmergencyId)!, now);
        c.ProposalJson = proposal.ToDto().ToJson();
        LogProposal(c, proposal, now);
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    public async Task<CaseDto?> Send(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        var proposal = c.ToDto().Proposal;
        if (proposal == null || c.Status != CaseStatus.Proposed) return c.ToDto();
        var d = await Load();
        var now = DateTime.UtcNow;
        // things may have changed since the proposal (a hospital pressed FULL, a check-in ran out): check again before sending
        var fresh = Propose(d, c, Checklists.Emergency(c.EmergencyId)!, now);
        var freshDto = fresh.ToDto();
        if (!SameTarget(proposal, freshDto))
        {
            var was = proposal.Proposed?.FacilityId ?? proposal.Fallback?.FacilityId;
            c.ProposalJson = freshDto.ToJson();
            c.Log(now, "Engine", "PROPOSAL_CHANGED", $"Not sent: {(was != null ? $"{d.Name(was)} is {StatusOf(d, c, was, now).Reason(c.PatientBloodGroup)}" : "the hospitals changed")}. The proposal was updated. Check it and press SEND again.");
            LogProposal(c, fresh, now);
            await db.SaveChangesAsync();
            return c.ToDto();
        }
        proposal = freshDto;
        // an ambulance already on an open case is never sent again
        var busy = await db.Cases.Where(o => o.Id != c.Id && o.AmbulanceId != null && o.Status != CaseStatus.Closed && o.Status != CaseStatus.Discharged && o.Status != CaseStatus.NotArrived && o.Status != CaseStatus.Cancelled && o.Status != CaseStatus.Transferred).Select(o => o.AmbulanceId).ToListAsync();
        var amb = d.Ambulances.FirstOrDefault(a => !busy.Contains(a.Id));
        c.SentAt = now;
        if (amb != null)
        {
            c.AmbulanceId = amb.Id;
            c.Log(now, $"Nurse {d.Phc.Nurse}", "SENT", $"SEND pressed. {amb.Name} dispatched to {d.Phc.Name} at once.");
        }
        else
        {
            c.Log(now, $"Nurse {d.Phc.Nurse}", "SENT", "SEND pressed. No 108 ambulance is free: all are on other cases.");
            c.Log(now, "System", "DISTRICT", $"Recorded, not sent: district officer to be told there is no free ambulance for case {c.Code}. Call 108 control.");
        }
        if (proposal.Proposed != null)
        {
            c.Status = CaseStatus.Sent;
            c.PrimaryId = proposal.Proposed.FacilityId;
            c.BackupId = proposal.Backup?.FacilityId;
            c.Tried = [.. c.Tried, c.PrimaryId];
            c.Log(now, "System", "INCOMING", $"INCOMING sent to {d.Name(c.PrimaryId)} (first choice).");
            if (c.BackupId != null)
            {
                c.Tried = [.. c.Tried, c.BackupId];
                c.Log(now, "System", "INCOMING", $"INCOMING sent to {d.Name(c.BackupId)} (BACKUP).");
            }
        }
        else if (proposal.Fallback != null)
        {
            Escalate(c, d, now, proposal.Fallback.FacilityId);
        }
        c.Deadline = now + ReplyWindow;
        c.Stage = "reply";
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    static void Escalate(ReferralCase c, District d, DateTime now, string fallbackId)
    {
        c.Status = CaseStatus.Escalated;
        c.PrimaryId = fallbackId;
        c.BackupId = null;
        c.BackupHeld = false;
        c.Tried = [.. c.Tried, fallbackId];
        c.Deadline = now + ReplyWindow;
        c.Stage = "reply";
        c.Log(now, "System", "ESCALATED", $"Nobody ready. {d.Name(fallbackId)} asked as fallback; it must say yes too.");
        c.Log(now, "System", "DISTRICT", $"Recorded, not sent: district officer to be told about case {c.Code} (no patient name).");
    }

    public async Task<CaseDto?> Reply(int id, HospitalReplyRequest req)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        var asks = c.IsWaiting && (c.PrimaryId == req.FacilityId || c.BackupId == req.FacilityId);
        if (!asks) return c.ToDto();
        var d = await Load();
        var now = DateTime.UtcNow;
        var txt = req.Reply == 1 ? "1 All ready" : req.Reply == 2 ? $"2 Ready in {req.Minutes} min" : "3 Not available";
        c.Log(now, d.Name(req.FacilityId), "REPLY", $"{d.Name(req.FacilityId)} replied: {txt}.");
        if (c.Status == CaseStatus.Escalated)
        {
            if (req.Reply != 3) Confirm(c, d, req.FacilityId, req.Minutes, now);
            else
            {
                c.Deadline = null;
                c.Stage = "district";
                c.Log(now, "System", "DISTRICT", $"Fallback said no. Call the district officer and doctors now (case {c.Code}).");
            }
        }
        else if (req.FacilityId == c.PrimaryId)
        {
            if (req.Reply == 3) PrimaryFailed(c, d, now);
            else if (c.Stage == "choose") { }
            else if (c.BackupHeld && c.BackupId != null && StatusOf(d, c, c.BackupId, now).IsReady && TreatIn(d, c.BackupId, c.BackupMinutes) < TreatIn(d, req.FacilityId, req.Minutes))
            {
                // the held backup could treat her sooner: both stay held and the nurse picks, the app never picks for her
                c.ReadyInMin = req.Minutes;
                c.Deadline = null;
                c.Stage = "choose";
                c.Log(now, "Engine", "CHOOSE", $"{d.Name(req.FacilityId)} can treat her in about {TreatIn(d, req.FacilityId, req.Minutes)} min, {d.Name(c.BackupId)} in about {TreatIn(d, c.BackupId, c.BackupMinutes)} min. Both are held. The nurse chooses.");
            }
            else Confirm(c, d, req.FacilityId, req.Minutes, now);
        }
        else if (req.FacilityId == c.BackupId)
        {
            if (c.Stage == "choose")
            {
                if (req.Reply == 3) Confirm(c, d, c.PrimaryId!, c.ReadyInMin, now);
            }
            else if (req.Reply != 3)
            {
                c.BackupHeld = true;
                c.BackupMinutes = req.Minutes;
                c.Log(now, "System", "HELD", $"{d.Name(c.BackupId)} is ready and held. {d.Name(c.PrimaryId)} is nearer and keeps priority.");
            }
            else
            {
                c.BackupId = null;
                c.BackupHeld = false;
                AskNewBackup(c, d, now);
            }
        }
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    // the nurse's pick when the first choice is slower than the held backup
    public async Task<CaseDto?> Choose(int id, string facilityId)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        if (c.Stage != "choose" || (facilityId != c.PrimaryId && facilityId != c.BackupId)) return c.ToDto();
        var d = await Load();
        var now = DateTime.UtcNow;
        if (!StatusOf(d, c, facilityId, now).IsReady)
        {
            c.Log(now, "Engine", "NOT_CHOSEN", $"Not sent: {d.Name(facilityId)} is {StatusOf(d, c, facilityId, now).Reason(c.PatientBloodGroup)} now. Choose again or call the labour room.");
            if (facilityId == c.BackupId) { c.BackupId = null; c.BackupHeld = false; }
            await db.SaveChangesAsync();
            return c.ToDto();
        }
        c.Log(now, $"Nurse {d.Phc.Nurse}", "CHOSEN", $"Nurse chose {d.Name(facilityId)}.");
        if (facilityId == c.BackupId)
        {
            c.Log(now, "System", "CANCELLED", $"{d.Name(c.PrimaryId)} released.");
            Confirm(c, d, facilityId, c.BackupMinutes, now);
        }
        else Confirm(c, d, facilityId, c.ReadyInMin, now);
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    static void Confirm(ReferralCase c, District d, string facilityId, int? minutes, DateTime now)
    {
        var em = Checklists.Emergency(c.EmergencyId)!;
        if (c.BackupId != null && c.BackupId != facilityId) c.Log(now, "System", "CANCELLED", $"BACKUP alert to {d.Name(c.BackupId)} cancelled.");
        c.PrimaryId = facilityId;
        c.BackupId = null;
        c.Status = CaseStatus.Confirmed;
        c.ConfirmedId = facilityId;
        c.ReadyInMin = minutes;
        c.ConfirmedAt = now;
        c.Deadline = null;
        c.Stage = "";
        c.Log(now, "System", "CONFIRMED", $"{d.Name(facilityId)} confirmed{(minutes != null ? $", ready in {minutes} min" : ": ALL READY")}.");
        if (em.NeedsBlood && c.PatientBloodGroup != null)
            c.Log(now, "Blood bank", "BLOOD", $"Recorded, not sent: blood bank to hold one {c.PatientBloodGroup} unit for {d.Name(facilityId)} for 60 min under JSSK. Call the blood bank to confirm. Do not ask the family for blood.");
        c.Log(now, "System", "FAMILY", $"Recorded, not sent: tell the family {d.Name(facilityId)}, about {RoutingEngine.Eta(d.Facility(facilityId).Km)} minutes. Bring the MCP card and Aadhaar.");
        c.Log(now, "System", "DOCTOR", "Recorded, not sent: facts-only summary for the doctor on call.");
    }

    static void AskNewBackup(ReferralCase c, District d, DateTime now)
    {
        var nb = Next(d, c, now);
        if (nb == null) return;
        c.BackupId = nb.Facility.Id;
        c.Tried = [.. c.Tried, nb.Facility.Id];
        c.Log(now, "System", "INCOMING", $"INCOMING sent to {nb.Facility.Name} (BACKUP).");
    }

    static void PrimaryFailed(ReferralCase c, District d, DateTime now)
    {
        if (c.BackupId != null && !StatusOf(d, c, c.BackupId, now).IsReady)
        {
            c.Log(now, "Engine", "BACKUP_DROPPED", $"{d.Name(c.BackupId)} is {StatusOf(d, c, c.BackupId, now).Reason(c.PatientBloodGroup)} now, so it is not used.");
            c.BackupId = null;
            c.BackupHeld = false;
        }
        if (c.BackupId != null)
        {
            c.PrimaryId = c.BackupId;
            c.BackupId = null;
            c.Rerouted = true;
            c.Log(now, "System", "REROUTE", $"{d.Name(c.PrimaryId)} is now first choice. The new route shows on the ambulance phone.");
            if (c.BackupHeld)
            {
                Confirm(c, d, c.PrimaryId!, c.BackupMinutes, now);
                return;
            }
            c.Deadline = now + ReplyWindow;
            c.Stage = "reply";
            AskNewBackup(c, d, now);
            return;
        }
        var nb = Next(d, c, now);
        if (nb != null)
        {
            c.PrimaryId = nb.Facility.Id;
            c.Tried = [.. c.Tried, nb.Facility.Id];
            c.Rerouted = true;
            c.Deadline = now + ReplyWindow;
            c.Stage = "reply";
            c.Log(now, "System", "REROUTE", $"Moving to the next ready hospital: {nb.Facility.Name}. New 2:00 timer.");
            AskNewBackup(c, d, now);
            return;
        }
        var fb = RoutingEngine.Fallback(d.Facilities, d.Checkins, d.FullAt, Checklists.Emergency(c.EmergencyId)!, c.PatientBloodGroup, now);
        if (fb != null)
        {
            c.Rerouted = true;
            Escalate(c, d, now, fb.Facility.Id);
        }
    }

    // called every second by the worker: no reply in 2:00 starts one last minute, no answer after that moves the case on
    public async Task ProcessTimeouts()
    {
        var now = DateTime.UtcNow;
        var due = await Cases().Where(c => (c.Status == CaseStatus.Sent || c.Status == CaseStatus.Escalated) && c.Deadline != null && c.Deadline <= now).ToListAsync();
        if (due.Count == 0) return;
        var d = await Load();
        foreach (var c in due)
        {
            if (c.Stage == "reply")
            {
                c.Stage = "call";
                c.Deadline = now + CallWait;
                c.Log(now, "System", "CALL", $"No reply from {d.Name(c.PrimaryId)} in 2:00. One more minute, then the next ready hospital is asked.");
            }
            else if (c.Stage == "call")
            {
                c.Log(now, "System", "TIMEOUT", $"Still no answer from {d.Name(c.PrimaryId)}. Moving on.");
                if (c.Status == CaseStatus.Escalated)
                {
                    c.Deadline = null;
                    c.Stage = "district";
                    c.Log(now, "System", "DISTRICT", $"Still no answer from the fallback. Call the district officer now (case {c.Code}).");
                }
                else
                {
                    PrimaryFailed(c, d, now);
                }
            }
        }
        await db.SaveChangesAsync();
    }

    // only before a hospital has said yes; the hospitals stop seeing it and the ambulance is stood down
    public async Task<CaseDto?> Cancel(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        if (!c.CanCancel) return c.ToDto();
        var d = await Load();
        var now = DateTime.UtcNow;
        bool wasSent = c.Status != CaseStatus.Proposed;
        c.Status = CaseStatus.Cancelled;
        c.Deadline = null;
        c.Stage = "";
        c.Log(now, $"Nurse {d.Phc.Nurse}", "CANCELLED", wasSent ? "Referral cancelled by the nurse. Hospitals are no longer asked." : "Referral cancelled before it was sent.");
        if (wasSent && c.AmbulanceId != null) c.Log(now, "System", "AMBULANCE", $"{d.Ambulances.First(a => a.Id == c.AmbulanceId).Name} stood down.");
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    // wipes every case and its timeline, and starts the numbering again at MK-1001
    public async Task<int> ClearAll()
    {
        int count = await db.Cases.CountAsync();
        await db.Database.ExecuteSqlRawAsync("TRUNCATE TABLE \"CaseEvents\", \"Cases\" RESTART IDENTITY");
        return count;
    }

    public async Task<CaseDto?> TeamReady(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        if (c.Status != CaseStatus.Confirmed) return c.ToDto();
        var d = await Load();
        c.Status = CaseStatus.TeamReady;
        c.Log(DateTime.UtcNow, d.Name(c.ConfirmedId), "TEAM_READY", $"Team is at the door at {d.Name(c.ConfirmedId)}.");
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    public async Task<CaseDto?> Close(int id, CloseCaseRequest req)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        var d = await Load();
        var em = Checklists.Emergency(c.EmergencyId)!;
        var now = DateTime.UtcNow;
        var nurse = $"Nurse {d.Phc.Nurse}";
        if (req.Arrival == 2)
        {
            c.Status = CaseStatus.NotArrived;
            c.Log(now, nurse, "NOT_ARRIVED", "She did not arrive. Tell the blood bank to release the held unit.");
        }
        else if (req.Arrival == 3)
        {
            c.Status = CaseStatus.Transferred;
            c.Log(now, nurse, "TRANSFERRED", "She was transferred elsewhere.");
        }
        else
        {
            c.Log(now, nurse, "ARRIVED", $"Arrived at {d.Name(c.ConfirmedId)}.{(em.NeedsBlood ? " Ask the blood bank to issue the held unit." : "")}");
            if (req.EverythingReady == false)
            {
                c.ReadyOnArrival = "no";
                c.Log(now, "System", "MISMATCH", $"Not ready on arrival: {req.MissingItem ?? "item not given"}. Recorded as a mismatch for the district.");
            }
            else if (req.EverythingReady == true)
            {
                c.ReadyOnArrival = "yes";
                c.Log(now, nurse, "READY_OK", "Everything was ready on arrival.");
            }
            else
            {
                c.ReadyOnArrival = "unknown";
                c.Log(now, nurse, "READY_UNKNOWN", "Arrived, readiness not answered. Not counted as ready.");
            }
            c.Outcome = req.Outcome;
            c.Status = CaseStatus.Closed;
            c.Log(now, nurse, "CLOSED", $"Outcome: {req.Outcome ?? "not given"}. Loop closed.");
        }
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    public async Task<CaseDto?> Discharge(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        var d = await Load();
        var now = DateTime.UtcNow;
        c.Status = CaseStatus.Discharged;
        c.Log(now, d.Name(c.ConfirmedId), "DISCHARGED", $"Discharged from {d.Name(c.ConfirmedId)}.");
        c.Log(now, "System", "ASHA", "Recorded, not sent: ASHA and PHC home visits on day 3, 7 and 42. Update the MCP card.");
        await db.SaveChangesAsync();
        return c.ToDto();
    }

    public async Task<CaseDto?> Feedback(int id, string answer)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        var d = await Load();
        c.Feedback = answer;
        c.Log(DateTime.UtcNow, d.Name(c.ConfirmedId), "FEEDBACK", $"Hospital feedback: {answer}.");
        await db.SaveChangesAsync();
        return c.ToDto();
    }
}
