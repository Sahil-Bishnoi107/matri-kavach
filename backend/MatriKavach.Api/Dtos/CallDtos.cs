using MatriKavach.Api.Data.Entities;

namespace MatriKavach.Api.Dtos;

public record PartyDto(string Key, string Name, bool Online);
public record CallDto(int Id, string CallerParty, string CallerName, string CalleeParty, string CalleeName, string? CaseId, string Status, DateTime CreatedAt, DateTime? AnsweredAt, DateTime? EndedAt, string Channel);
public record CallJoinDto(CallDto Call, string AppId, string? Token, int Uid);

public record StartCallRequest(string From, string To, string? CaseId);
public record CallPartyRequest(string Party);

public static class CallMapper
{
    public static CallDto ToDto(this CallLog c) =>
        new(c.Id, c.CallerParty, c.CallerName, c.CalleeParty, c.CalleeName, c.CaseId, c.Status, c.CreatedAt, c.AnsweredAt, c.EndedAt, c.Channel);
}
