namespace MatriKavach.Api.Dtos;

public record LoginRequest(string Phone, string Password);
public record RegisterRequest(string Phone, string Name, string Role, string? FacilityId, string Password);
public record SetPasswordRequest(string Phone, string Password);
public record AccountDto(string Phone, string Name, string Role, string? FacilityId, string Party);
public record LoginResponse(string Token, AccountDto Account);