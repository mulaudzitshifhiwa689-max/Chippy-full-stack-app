using Chippy_Backend.DTOs.Auth;
using Chippy_Backend.Models;
using Chippy_Backend.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.IdentityModel.Tokens;
using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;

namespace Chippy_Backend.Controllers
{
    [ApiController]
    [Route("api/[controller]")]
    public class AuthController : ControllerBase
    {
        private readonly UserManager<ApplicationUser> _userManager;
        private readonly SignInManager<ApplicationUser> _signInManager;
        private readonly RoleManager<IdentityRole> _roleManager;
        private readonly IConfiguration _configuration;
        private readonly ISmsService _smsService;

        public AuthController(UserManager<ApplicationUser> userManager, SignInManager<ApplicationUser> signInManager, RoleManager<IdentityRole> roleManager, IConfiguration configuration, ISmsService smsService)
        {
            _userManager = userManager;
            _signInManager = signInManager;
            _roleManager = roleManager;
            _configuration = configuration;
            _smsService = smsService;
        }

        [HttpPost("register")]
        [AllowAnonymous]
        public async Task<IActionResult> Register([FromBody] RegisterRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            // Only allow Customer registration through this endpoint
            if (request.Role != Roles.Customer)
            {
                return BadRequest(new { message = "Only Customer registration is allowed through this endpoint. Delivery drivers must be created by admin." });
            }

            var existing = await _userManager.FindByEmailAsync(request.Email);
            if (existing != null)
            {
                return Conflict(new { message = "Email already in use" });
            }

            var user = new ApplicationUser
            {
                UserName = request.Email,
                Email = request.Email,
                PhoneNumber = request.PhoneNumber,
                FirstName = request.FirstName,
                LastName = request.LastName,
                BirthDate = request.BirthDate
            };

            var result = await _userManager.CreateAsync(user, request.Password);
            if (!result.Succeeded)
            {
                return BadRequest(result.Errors);
            }

            // Assign role to user
            var roleResult = await _userManager.AddToRoleAsync(user, request.Role);
            if (!roleResult.Succeeded)
            {
                // If role assignment fails, delete the user
                await _userManager.DeleteAsync(user);
                return BadRequest(new { message = "Failed to assign role", errors = roleResult.Errors });
            }

            return Ok(new { message = "Registration successful", role = request.Role });
        }

        [HttpPost("login")]
        [AllowAnonymous]
        public async Task<IActionResult> Login([FromBody] LoginRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            var user = await _userManager.FindByEmailAsync(request.Email);
            if (user == null)
            {
                return Unauthorized(new { message = "Invalid credentials" });
            }

            var passwordValid = await _userManager.CheckPasswordAsync(user, request.Password);
            if (!passwordValid)
            {
                return Unauthorized(new { message = "Invalid credentials" });
            }

            var token = await GenerateJwtToken(user);
            return Ok(new { token });
        }

        private async Task<string> GenerateJwtToken(ApplicationUser user)
        {
            var key = _configuration["Jwt:Key"]!;
            var issuer = _configuration["Jwt:Issuer"];
            var audience = _configuration["Jwt:Audience"];
            var expireMinutes = int.Parse(_configuration["Jwt:ExpireMinutes"] ?? "60");

            var securityKey = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(key));
            var creds = new SigningCredentials(securityKey, SecurityAlgorithms.HmacSha256);

            // Get user roles
            var userRoles = await _userManager.GetRolesAsync(user);

            var claims = new List<Claim>
            {
                new Claim(JwtRegisteredClaimNames.Sub, user.Id),
                new Claim(JwtRegisteredClaimNames.Email, user.Email ?? string.Empty),
                new Claim("firstName", user.FirstName),
                new Claim("lastName", user.LastName),
                new Claim("phoneNumber", user.PhoneNumber ?? string.Empty),
                new Claim("isPhoneVerified", user.IsPhoneVerified.ToString())
            };

            // Add role claims
            foreach (var role in userRoles)
            {
                claims.Add(new Claim(ClaimTypes.Role, role));
            }

            var token = new JwtSecurityToken(
                issuer: issuer,
                audience: audience,
                claims: claims,
                expires: DateTime.UtcNow.AddMinutes(expireMinutes),
                signingCredentials: creds);

            return new JwtSecurityTokenHandler().WriteToken(token);
        }

        [HttpPost("send-verification")]
        [AllowAnonymous]
        public async Task<IActionResult> SendVerificationCode([FromBody] SendVerificationCodeRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            try
            {
                // Generate 6-digit verification code
                var verificationCode = new Random().Next(100000, 999999).ToString();
                
                // Send SMS
                var smsSent = await _smsService.SendVerificationCodeAsync(request.PhoneNumber, verificationCode);
                
                if (!smsSent)
                {
                    return BadRequest(new { message = "Failed to send verification code" });
                }

                // Find user by phone number
                var user = await _userManager.Users.FirstOrDefaultAsync(u => u.PhoneNumber == request.PhoneNumber);
                if (user != null)
                {
                    // Update verification code and expiry
                    user.PhoneVerificationCode = verificationCode;
                    user.PhoneVerificationCodeExpiry = DateTime.UtcNow.AddMinutes(10);
                    await _userManager.UpdateAsync(user);
                }

                return Ok(new { message = "Verification code sent successfully" });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while sending verification code" });
            }
        }

        [HttpPost("verify-phone")]
        [AllowAnonymous]
        public async Task<IActionResult> VerifyPhone([FromBody] VerifyPhoneRequest request)
        {
            if (!ModelState.IsValid)
            {
                return BadRequest(ModelState);
            }

            try
            {
                var user = await _userManager.Users.FirstOrDefaultAsync(u => u.PhoneNumber == request.PhoneNumber);
                if (user == null)
                {
                    return BadRequest(new { message = "User not found" });
                }

                // Check if verification code matches and is not expired
                if (user.PhoneVerificationCode != request.VerificationCode || 
                    user.PhoneVerificationCodeExpiry == null || 
                    user.PhoneVerificationCodeExpiry < DateTime.UtcNow)
                {
                    return BadRequest(new { message = "Invalid or expired verification code" });
                }

                // Mark phone as verified
                user.IsPhoneVerified = true;
                user.PhoneVerificationCode = null;
                user.PhoneVerificationCodeExpiry = null;
                
                var result = await _userManager.UpdateAsync(user);
                if (!result.Succeeded)
                {
                    return BadRequest(result.Errors);
                }

                return Ok(new VerificationResponse 
                { 
                    Success = true, 
                    Message = "Phone number verified successfully",
                    IsPhoneVerified = true
                });
            }
            catch (Exception ex)
            {
                return StatusCode(500, new { message = "An error occurred while verifying phone number" });
            }
        }
    }
}


