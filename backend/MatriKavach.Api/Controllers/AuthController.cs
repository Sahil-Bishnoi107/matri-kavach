using MatriKavach.Api.Dtos;
using MatriKavach.Api.Services;
using Microsoft.AspNetCore.Mvc;

namespace MatriKavach.Api.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController(AuthService auth, IConfiguration config) : ControllerBase
{
    [HttpPost("login")]
    public async Task<IActionResult> Login(LoginRequest req)
    {
        var (res, err) = await auth.Login(req);
        return err == AuthError.None ? Ok(res) : Unauthorized(new { error = "Wrong phone number or password" });
    }

    // the app calls this on start with its saved token (Authorization: Bearer <token>)
    [HttpGet("me")]
    public async Task<IActionResult> Me()
    {
        var account = await auth.Me(BearerToken());
        return account == null ? Unauthorized(new { error = "Signed out" }) : Ok(account);
    }

    [HttpPost("logout")]
    public async Task<IActionResult> Logout()
    {
        await auth.Logout(BearerToken());
        return Ok();
    }

    // creating, listing and resetting accounts needs the X-Admin-Key header to match Auth:AdminKey; with no key set on the server they are off
    [HttpPost("register")]
    public async Task<IActionResult> Register(RegisterRequest req, [FromHeader(Name = "X-Admin-Key")] string? key)
    {
        if (!IsAdmin(key)) return StatusCode(403, new { error = "Admin key missing or wrong" });
        var (res, err) = await auth.Register(req);
        return err switch
        {
            AuthError.Exists => Conflict(new { error = "An account with this phone already exists" }),
            AuthError.Invalid => BadRequest(new { error = "Need a 10-digit phone, a name, role nurse/labour/ambulance/district (labour needs a facilityId) and a password of at least 8 characters" }),
            _ => Ok(res),
        };
    }

    [HttpPost("password")]
    public async Task<IActionResult> SetPassword(SetPasswordRequest req, [FromHeader(Name = "X-Admin-Key")] string? key)
    {
        if (!IsAdmin(key)) return StatusCode(403, new { error = "Admin key missing or wrong" });
        return await auth.ChangePassword(req) switch
        {
            AuthError.NotFound => NotFound(new { error = "No account with this phone" }),
            AuthError.Invalid => BadRequest(new { error = "Password needs at least 8 characters" }),
            _ => Ok(),
        };
    }

    [HttpGet("accounts")]
    public async Task<IActionResult> Accounts([FromHeader(Name = "X-Admin-Key")] string? key)
    {
        if (!IsAdmin(key)) return StatusCode(403, new { error = "Admin key missing or wrong" });
        return Ok(await auth.All());
    }

    private string? BearerToken()
    {
        string header = Request.Headers.Authorization.ToString();
        return header.StartsWith("Bearer ", StringComparison.OrdinalIgnoreCase) ? header[7..].Trim() : null;
    }

    private bool IsAdmin(string? key)
    {
        string? adminKey = config["Auth:AdminKey"];
        return !string.IsNullOrWhiteSpace(adminKey) && key == adminKey;
    }
}