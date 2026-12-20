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
    public const int MaxReadyIn = 180;

    // 1 all ready and 3 not available need no minutes; 2 "ready in" needs whole minutes from 1 to MaxReadyIn
    public static bool ValidReply(int reply, int? minutes) => reply == 1 || reply == 3 || (reply == 2 && minutes != null && minutes >= 1 && minutes <= MaxReadyIn);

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
        var busy = await BusyAmbulances(c.Id);
        var amb = d.Ambulances.FirstOrDefault(a => !busy.Contains(a.Id));
        c.SentAt = now;
        if (amb != null)
        {
            c.AmbulanceId = amb.Id;
            c.Log(now, $"Nurse {d.Phc.Nurse}", "SENT", $"SEND pressed. {amb.Name} assigned to {d.Phc.Name}.");
        }
        else
        {
            c.Log(now, $"Nurse {d.Phc.Nurse}", "SENT", "SEND pressed. No 108 ambulance is assigned: all are on other cases.");
            NoAmbulance(c, now);
        }
        if (proposal.Proposed != null)
        {
            c.Status = CaseStatus.Sent;
            c.PrimaryId = proposal.Proposed.FacilityId;
            c.BackupId = proposal.Backup?.FacilityId;
            c.Tried = [.. c.Tried, c.PrimaryId];
            c.Log(now, "System", "INCOMING", $"INCOMING sent to {d.Name(c.PrimaryId)} (first choice).", c.PrimaryId);
            if (c.BackupId != null)
            {
                c.Tried = [.. c.Tried, c.BackupId];
                c.Log(now, "System", "INCOMING", $"INCOMING sent to {d.Name(c.BackupId)} (BACKUP).", c.BackupId);
            }
        }
        else if (proposal.Fallback != null)
        {
            Escalate(c, d, now, proposal.Fallback.FacilityId);
        }
        c.Deadline = now + ReplyWindow;
        c.Stage = "reply";
        await SaveWithAmbulance(c, d, now);
        return c.ToDto();
    }

    Task<List<string?>> BusyAmbulances(int caseId)
        => db.Cases.Where(o => o.Id != caseId && o.AmbulanceId != null && o.Status != CaseStatus.Closed && o.Status != CaseStatus.Discharged && o.Status != CaseStatus.NotArrived && o.Status != CaseStatus.Cancelled && o.Status != CaseStatus.Transferred).Select(o => o.AmbulanceId).ToListAsync();

    static void NoAmbulance(ReferralCase c, DateTime now)
        => c.Log(now, "System", "DISTRICT", $"Recorded, not sent: no 108 ambulance is free for case {c.Code}. Call 108 control now.");

    // one open case per ambulance: the database refuses a second claim (Postgres index), and a claim that lost a race at the same moment is moved to the next free ambulance
    async Task SaveWithAmbulance(ReferralCase c, District d, DateTime now)
    {
        for (int i = 0; ; i++)
        {
            try { await db.SaveChangesAsync(); }
            catch (DbUpdateException ex) when (i < 3 && c.AmbulanceId != null && ex.InnerException is Npgsql.PostgresException { SqlState: "23505" })
            {
                await NextAmbulance(c, d, now);
                continue;
            }
            if (i >= 3 || c.AmbulanceId == null) return;
            var busy = await BusyAmbulances(c.Id);
            if (!busy.Contains(c.AmbulanceId)) return;
            await NextAmbulance(c, d, now);
        }
    }

    async Task NextAmbulance(ReferralCase c, District d, DateTime now)
    {
        var lost = c.AmbulanceId;
        var busy = await BusyAmbulances(c.Id);
        var amb = d.Ambulances.FirstOrDefault(a => a.Id != lost && !busy.Contains(a.Id));
        c.AmbulanceId = amb?.Id;
        if (amb != null) c.Log(now, "System", "AMBULANCE", $"{d.Ambulances.First(a => a.Id == lost).Name} was taken by another case at the same moment. {amb.Name} assigned instead.");
        else
        {
            c.Log(now, "System", "AMBULANCE", $"{d.Ambulances.First(a => a.Id == lost).Name} was taken by another case at the same moment. No other 108 ambulance is free.");
            NoAmbulance(c, now);
        }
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
        c.Log(now, "System", "ESCALATED", $"Nobody ready. {d.Name(fallbackId)} asked as fallback; it must say yes too.", fallbackId);
        c.Log(now, "System", "DISTRICT", $"Recorded, not sent: district officer to be told about case {c.Code} (no patient name).");
    }

    public Task<CaseDto?> Reply(int id, HospitalReplyRequest req) => Decide(id, () => ReplyOnce(id, req));

    // the nurse's pick when the first choice is slower than the held backup
    public Task<CaseDto?> Choose(int id, string facilityId) => Decide(id, () => ChooseOnce(id, facilityId));

    // A decision that confirms a hospital is kept only if that hospital did not press FULL while the server was deciding.
    // On Postgres the decision and the check share one transaction: if FULL came in between, it is rolled back and made again on fresh data.
    Task<CaseDto?> Decide(int id, Func<Task<ReferralCase?>> once)
    {
        // One service operation owns this scoped context. Keep side effects outside retries.
        return db.Database.CreateExecutionStrategy().ExecuteAsync(async () =>
        {
            for (int attempt = 1; ; attempt++)
            {
                if (db.Database.IsRelational()) db.ChangeTracker.Clear();
                await using var tx = db.Database.IsRelational() ? await db.Database.BeginTransactionAsync() : null;
                if (tx != null)
                {
                    await db.Database.ExecuteSqlRawAsync("SET LOCAL lock_timeout = '2s'");
                    await db.Database.ExecuteSqlInterpolatedAsync(
                        $"""SELECT "Id" FROM "Cases" WHERE "Id" = {id} FOR UPDATE""");
                }
                var c = await once();
                if (c == null) return null;
                bool confirming = db.Entry(c).Property(x => x.ConfirmedId).OriginalValue == null
                    && c.ConfirmedId != null;
                await db.SaveChangesAsync();
                if (tx != null && confirming)
                {
                    var facility = await db.Facilities
                        .FromSqlInterpolated($"""SELECT * FROM "Facilities" WHERE "Id" = {c.ConfirmedId} FOR SHARE""")
                        .AsNoTracking().SingleOrDefaultAsync();
                    if (facility == null || (facility.FullAt is DateTime full &&
                        DateTime.UtcNow - full < RoutingEngine.FullLength))
                    {
                        await tx.RollbackAsync();
                        db.ChangeTracker.Clear();
                        if (attempt >= 3) throw new DbUpdateConcurrencyException("Facility availability changed repeatedly.");
                        continue;
                    }
                }
                if (tx != null) await tx.CommitAsync();
                return c.ToDto();
            }
        });
    }

    async Task<ReferralCase?> ReplyOnce(int id, HospitalReplyRequest req)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        // once a case is with the district, a late or repeated reply reopens nothing
        var asks = c.IsWaiting && c.Stage != "district" && (c.PrimaryId == req.FacilityId || c.BackupId == req.FacilityId);
        // a "ready in" with no usable minutes changes nothing (the controller answers 400 first)
        if (!asks || !ValidReply(req.Reply, req.Minutes)) return c;
        int? minutes = req.Reply == 2 ? req.Minutes : null;
        var d = await Load();
        var now = DateTime.UtcNow;
        var txt = req.Reply == 1 ? "1 All ready" : req.Reply == 2 ? $"2 Ready in {minutes} min" : "3 Not available";
        c.Log(now, d.Name(req.FacilityId), "REPLY", $"{d.Name(req.FacilityId)} replied: {txt}.", req.FacilityId, req.Reply);
        if (c.Status == CaseStatus.Escalated)
        {
            if (req.Reply == 3) ToDistrict(c, now, $"Fallback said no. Call the district officer and doctors now (case {c.Code}).");
            else if (!TryConfirm(c, d, req.FacilityId, minutes, now)) ToDistrict(c, now, $"The fallback cannot take her now. Call the district officer and doctors now (case {c.Code}).");
        }
        else if (req.FacilityId == c.PrimaryId)
        {
            if (req.Reply == 3) PrimaryFailed(c, d, now);
            else if (c.Stage == "choose")
            {
                // a new time during the choice replaces the old one; the nurse still chooses
                c.ReadyInMin = minutes;
                LogTimes(c, d, now);
            }
            else if (c.BackupHeld && c.BackupId != null && StatusOf(d, c, c.BackupId, now).IsReady && TreatIn(d, c.BackupId, c.BackupMinutes) < TreatIn(d, req.FacilityId, minutes))
            {
                // the held backup could treat her sooner: both stay held and the nurse picks, the app never picks for her
                c.ReadyInMin = minutes;
                c.Deadline = null;
                c.Stage = "choose";
                c.Log(now, "Engine", "CHOOSE", $"{d.Name(req.FacilityId)} can treat her in about {TreatIn(d, req.FacilityId, minutes)} min, {d.Name(c.BackupId)} in about {TreatIn(d, c.BackupId, c.BackupMinutes)} min. Both are held. The nurse chooses.");
            }
            else if (!TryConfirm(c, d, req.FacilityId, minutes, now)) PrimaryFailed(c, d, now);
        }
        else if (req.FacilityId == c.BackupId)
        {
            if (c.Stage == "choose")
            {
                if (req.Reply == 3)
                {
                    DropBackup(c, d, now, $"{d.Name(c.BackupId)} withdrew.");
                    OneLeft(c, d, now);
                }
                else
                {
                    c.BackupMinutes = minutes;
                    LogTimes(c, d, now);
                }
            }
            else if (req.Reply != 3)
            {
                c.BackupHeld = true;
                c.BackupMinutes = minutes;
                c.Log(now, "System", "HELD", $"{d.Name(c.BackupId)} is ready and held. {d.Name(c.PrimaryId)} is nearer and keeps priority.");
            }
            else
            {
                c.BackupId = null;
                c.BackupHeld = false;
                AskNewBackup(c, d, now);
            }
        }
        return c;
    }

    static void LogTimes(ReferralCase c, District d, DateTime now)
        => c.Log(now, "Engine", "CHOOSE", $"Times updated: {d.Name(c.PrimaryId)} about {TreatIn(d, c.PrimaryId!, c.ReadyInMin)} min{(c.BackupId != null ? $", {d.Name(c.BackupId)} about {TreatIn(d, c.BackupId, c.BackupMinutes)} min" : "")}. The nurse chooses.");

    async Task<ReferralCase?> ChooseOnce(int id, string facilityId)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        if (c.Stage != "choose" || (facilityId != c.PrimaryId && facilityId != c.BackupId)) return c;
        var d = await Load();
        var now = DateTime.UtcNow;
        if (!StatusOf(d, c, facilityId, now).IsReady)
        {
            // the pick is gone: the other hospital is checked again, and if it cannot take her either the case moves on
            c.Log(now, "Engine", "NOT_CHOSEN", $"{d.Name(facilityId)} is {StatusOf(d, c, facilityId, now).Reason(c.PatientBloodGroup)} now, so it cannot be chosen.");
            if (facilityId == c.BackupId)
            {
                DropBackup(c, d, now, null);
                OneLeft(c, d, now);
            }
            else PrimaryFailed(c, d, now);
            return c;
        }
        c.Log(now, $"Nurse {d.Phc.Nurse}", "CHOSEN", $"Nurse chose {d.Name(facilityId)}.");
        if (facilityId == c.BackupId)
        {
            c.Log(now, "System", "CANCELLED", $"{d.Name(c.PrimaryId)} released.");
            Confirm(c, d, facilityId, c.BackupMinutes, now);
        }
        else Confirm(c, d, facilityId, c.ReadyInMin, now);
        return c;
    }
    // every "yes" goes through here: a hospital that pressed FULL, lost its check-in or ran out of her blood since it was asked is not confirmed
    static bool TryConfirm(ReferralCase c, District d, string facilityId, int? minutes, DateTime now)
    {
        var st = StatusOf(d, c, facilityId, now);
        // a fallback was never ready by the rules; only FULL stops it
        bool ok = c.Status == CaseStatus.Escalated ? st.Status != RoutingEngine.Full : st.IsReady;
        if (!ok)
        {
            c.Log(now, "Engine", "NOT_CONFIRMED", $"{d.Name(facilityId)} said yes but is {st.Reason(c.PatientBloodGroup)} now. Not confirmed.");
            return false;
        }
        Confirm(c, d, facilityId, minutes, now);
        return true;
    }

    // during a choice the backup is gone: the first choice stays for the nurse to confirm only if it can still take her
    static void OneLeft(ReferralCase c, District d, DateTime now)
    {
        var st = StatusOf(d, c, c.PrimaryId!, now);
        if (!st.IsReady)
        {
            c.Log(now, "Engine", "NOT_CONFIRMED", $"{d.Name(c.PrimaryId)} is {st.Reason(c.PatientBloodGroup)} now. No hospital is confirmed.");
            PrimaryFailed(c, d, now);
            return;
        }
        c.Log(now, "Engine", "CHOOSE", $"Only {d.Name(c.PrimaryId)} is left, about {TreatIn(d, c.PrimaryId!, c.ReadyInMin)} min. The nurse confirms it or calls the district officer.");
    }

    static void DropBackup(ReferralCase c, District d, DateTime now, string? why)
    {
        if (why != null) c.Log(now, "System", "BACKUP_DROPPED", why);
        c.BackupId = null;
        c.BackupHeld = false;
        c.BackupMinutes = null;
    }

    static void ToDistrict(ReferralCase c, DateTime now, string text)
    {
        c.Deadline = null;
        c.Stage = "district";
        c.Log(now, "System", "DISTRICT", text);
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
        c.Log(now, "System", "INCOMING", $"INCOMING sent to {nb.Facility.Name} (BACKUP).", nb.Facility.Id);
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
        if (fb != null && !c.Tried.Contains(fb.Facility.Id))
        {
            c.Rerouted = true;
            Escalate(c, d, now, fb.Facility.Id);
            return;
        }
        // nobody is left to ask: the case is never left without a next step
        ToDistrict(c, now, $"No hospital can take her now. Call the district officer and doctors now (case {c.Code}).");
    }

    // called every second by the worker: no reply in 2:00 starts one last minute, no answer after that moves the case on
    public async Task ProcessTimeouts()
    {
        var now = DateTime.UtcNow;
        var ids = await db.Cases.AsNoTracking().Where(c =>
            (c.Status == CaseStatus.Sent || c.Status == CaseStatus.Escalated)
            && c.Deadline != null && c.Deadline <= now).Select(c => c.Id).ToListAsync();
        // one stuck case must not stop the others; it is tried again on the next tick
        foreach (var id in ids)
        {
            try { await Decide(id, () => TimeoutOnce(id)); }
            catch (Exception ex) when (ex is DbUpdateConcurrencyException || ex.GetBaseException() is Npgsql.PostgresException { SqlState: "55P03" })
            {
                Console.WriteLine($"Timeout for case {id} skipped this tick: {ex.GetBaseException().Message}");
                db.ChangeTracker.Clear();
            }
        }
    }

    async Task<ReferralCase?> TimeoutOnce(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        var now = DateTime.UtcNow;
        if (c == null || !c.IsWaiting || c.Deadline == null || c.Deadline > now) return null;
        var d = await Load();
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
        return c;
    }

    // only before a hospital has said yes; the hospitals stop seeing it and the ambulance is stood down
    public async Task<CaseDto?> Cancel(int id)
    {
        var c = await Cases().FirstOrDefaultAsync(x => x.Id == id);
        if (c == null) return null;
        if (!c.CanCancel) return c.ToDto();
        var d = await Load();
        var now = DateTime.UtcNow;
        bool wasSent = c.IsWaiting;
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
